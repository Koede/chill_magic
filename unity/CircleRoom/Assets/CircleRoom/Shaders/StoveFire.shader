// The flames behind the stove's little window.
Shader "Wrenhaven/StoveFire"
{
    Properties { _Strength ("Strength", Range(0, 4)) = 1.6 }
    SubShader
    {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" "DisableBatching" = "True" }
        Blend One One
        ZWrite Off Cull Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert_img
            #pragma fragment frag
            #include "UnityCG.cginc"
            float _Strength;

            float hash(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
            float noise(float2 p)
            {
                float2 i = floor(p), f = frac(p);
                f = f * f * (3 - 2 * f);
                return lerp(lerp(hash(i), hash(i + float2(1, 0)), f.x), lerp(hash(i + float2(0, 1)), hash(i + 1), f.x), f.y);
            }

            float4 frag(v2f_img i) : SV_Target
            {
                float2 uv = i.uv;
                float n = noise(uv * float2(5, 4) - float2(0, _Time.y * 2.2)) * 0.65 + noise(uv * 11 - float2(0, _Time.y * 4)) * 0.35;
                float flame = saturate((n - uv.y * 0.75) * 2.2) * saturate(1 - abs(uv.x - 0.5) * 2);
                float3 c = lerp(float3(0.9, 0.18, 0.02), float3(1, 0.75, 0.3), flame);
                return float4(c * flame * _Strength, 1);
            }
            ENDCG
        }
    }
}
