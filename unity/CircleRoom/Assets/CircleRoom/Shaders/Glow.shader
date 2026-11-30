// A soft additive blob for halos and candle flames; no texture needed.
Shader "Wrenhaven/Glow"
{
    Properties
    {
        [HDR] _Color ("Colour", Color) = (1, 0.6, 0.25, 0.5)
        _Sharpness ("Sharpness", Range(1, 6)) = 2
    }
    SubShader
    {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" "IgnoreProjector" = "True" "DisableBatching" = "True" }
        Blend SrcAlpha One
        ZWrite Off Cull Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"
            float4 _Color;
            float _Sharpness;
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; };

            v2f vert(appdata_base v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.texcoord.xy * 2 - 1;
                return o;
            }

            float4 frag(v2f i) : SV_Target
            {
                float a = pow(saturate(1 - length(i.uv)), _Sharpness);
                return float4(_Color.rgb, _Color.a * a);
            }
            ENDCG
        }
    }
}
