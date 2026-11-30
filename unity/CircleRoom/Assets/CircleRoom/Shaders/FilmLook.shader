Shader "Hidden/Wrenhaven/FilmLook"
{
    Properties { _MainTex ("Source", 2D) = "black" {} }
    SubShader
    {
        Cull Off ZWrite Off ZTest Always
        Pass
        {
            CGPROGRAM
            #pragma vertex vert_img
            #pragma fragment frag
            #include "UnityCG.cginc"
            sampler2D _MainTex;
            float _Exposure, _Vignette;

            fixed4 frag(v2f_img i) : SV_Target
            {
                float3 c = tex2D(_MainTex, i.uv).rgb * _Exposure;
                c = saturate((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14));
                float2 d = i.uv - 0.5;
                c *= 1.0 - _Vignette * smoothstep(0.15, 0.55, dot(d, d));
                return fixed4(c, 1);
            }
            ENDCG
        }
    }
}
