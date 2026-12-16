Shader "Hollow/Stream" {
 SubShader {
  Tags { "RenderPipeline"="UniversalPipeline" "Queue"="Geometry" }
  Pass {
   HLSLPROGRAM
   #pragma vertex Vert
   #pragma fragment Frag
   #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
   struct Vars {float4 p:SV_POSITION;float3 ws:TEXCOORD0;};
   Vars Vert(float4 p:POSITION){Vars o;o.ws=TransformObjectToWorld(p.xyz);o.p=TransformWorldToHClip(o.ws);return o;}
   half4 Frag(Vars i):SV_Target {
    float2 q=i.ws.xz;
    float t=_Time.y;
    float ripple=sin(18*q.y+1.7*sin(q.x*4+t)+t*1.5)+sin(23*q.y-1.2*sin(q.x*6+t)-1.6*t);
    half3 col=lerp(half3(.009,.043,.121),half3(.048,.272,.315),saturate(.28+abs(q.y-5.2)*.4+.12*ripple));
    col+=half3(.22,.6,.7)*smoothstep(1.83,2.,ripple);
    return half4(col*(.64+.36*GetMainLight(TransformWorldToShadowCoord(i.ws)).shadowAttenuation),1);
   }
   ENDHLSL
  }
 }
}
