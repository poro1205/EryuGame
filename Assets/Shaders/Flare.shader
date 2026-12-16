Shader "Hollow/Flare" {
 Properties {
   [PerRendererData] _MainTex("Cells",2D)="white"{}
   _Gain("Light",Float)=1.8
   _IsParticle("Particle stream",Float)=0
 }
 SubShader {
  Tags {"Queue"="Transparent" "RenderPipeline"="UniversalPipeline" "RenderType"="Transparent"}
  Pass {
   Cull Off ZWrite Off Blend SrcAlpha OneMinusSrcAlpha
   HLSLPROGRAM
   #pragma vertex Vert
   #pragma fragment Frag
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   TEXTURE2D(_MainTex);SAMPLER(sampler_MainTex);
   CBUFFER_START(UnityPerMaterial)
    float _Gain, _IsParticle;
   CBUFFER_END
   struct In {float4 p:POSITION;float2 uv:TEXCOORD0;half4 col:COLOR;};
   struct Out {float4 p:SV_POSITION;float2 uv:TEXCOORD0;half4 col:COLOR;};
   Out Vert(In v) {
    Out o;o.p=TransformObjectToHClip(v.p.xyz);o.col=v.col;o.uv=v.uv;
    if(_IsParticle<.5)o.col*=unity_SpriteColor;
    return o;
   }
   half4 Frag(Out i):SV_Target {
    half4 c=SAMPLE_TEXTURE2D(_MainTex,sampler_MainTex,i.uv)*i.col;
    c.rgb*=_Gain;
    return c;
   }
   ENDHLSL
  }
 }
}
