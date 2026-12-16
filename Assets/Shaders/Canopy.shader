Shader "Hollow/Canopy" {
 Properties {
  _MainTex("Surface",2D)="white"{}
  _Wind("Wind",Float)=0
  _Pixel("Pixel sampling",Float)=0
  _Glow("Ambient lift",Float)=0.18
 }
 SubShader {
  Tags { "RenderPipeline"="UniversalPipeline" "Queue"="AlphaTest" "RenderType"="TransparentCutout" "DisableBatching"="True" }
  Cull Off ZWrite On
  HLSLINCLUDE
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
  #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
  TEXTURE2D(_MainTex); SAMPLER(sampler_MainTex);
  CBUFFER_START(UnityPerMaterial)
   float _Wind, _Pixel, _Glow;
  CBUFFER_END
  struct Input {float4 p:POSITION; float2 uv:TEXCOORD0; half4 col:COLOR;};
  struct Inter {float4 p:SV_POSITION; float2 uv:TEXCOORD0; float3 ws:TEXCOORD1; half4 col:COLOR;half fog:TEXCOORD2;};
  Inter Bend(Input v){
   Inter o;
   o.ws=TransformObjectToWorld(v.p.xyz);
   o.ws.x+=_Wind*sin(_Time.y*1.9+o.ws.x*1.3+o.ws.z*.6)*(.35+.65*frac(v.uv.y*3));
   o.p=TransformWorldToHClip(o.ws);
   o.fog=ComputeFogFactor(o.p.z);
   o.uv=v.uv;
   o.col=v.col;
   if(_Pixel>0)o.col*=unity_SpriteColor;
   return o;
  }
  half4 sampleLeaf(Inter i){
   float2 uv=i.uv;
   if(_Pixel>0) uv=(floor(uv*_Pixel)+.5)/_Pixel;
   half4 c=SAMPLE_TEXTURE2D(_MainTex,sampler_MainTex,uv)*i.col;
   clip(c.a-.4);
   return c;
  }
  ENDHLSL
  Pass {
   Tags { "LightMode"="UniversalForward" }
   HLSLPROGRAM
   #pragma vertex Bend
   #pragma fragment Shade
   #pragma multi_compile_fog
   #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
   #pragma multi_compile_fragment _ _SHADOWS_SOFT
   #pragma multi_compile _ _ADDITIONAL_LIGHTS
   half4 Shade(Inter i):SV_Target {
    half4 c=sampleLeaf(i);
    Light sun=GetMainLight(TransformWorldToShadowCoord(i.ws));
    half3 light=half3(.22,.25,.39)+sun.color*(.49*sun.shadowAttenuation)+_Glow;
    #ifdef _ADDITIONAL_LIGHTS
    for(uint j=0;j<GetAdditionalLightsCount();++j){
     Light local=GetAdditionalLight(j,i.ws);
     light+=local.color*min(1.2,local.distanceAttenuation)*.64;
    }
    #endif
    return half4(MixFog(c.rgb*light,i.fog),1);
   }
   ENDHLSL
  }
  Pass {
   Tags { "LightMode"="ShadowCaster" }
   ColorMask 0
   Offset 1,1
   HLSLPROGRAM
   #pragma vertex Bend
   #pragma fragment Depth
   half4 Depth(Inter i):SV_Target {return sampleLeaf(i);}
   ENDHLSL
  }
  Pass {
   Tags { "LightMode"="DepthOnly" }
   ColorMask R
   HLSLPROGRAM
   #pragma vertex Bend
   #pragma fragment Depth
   half Depth(Inter i):SV_Target {sampleLeaf(i);return i.p.z;}
   ENDHLSL
  }
 }
}
