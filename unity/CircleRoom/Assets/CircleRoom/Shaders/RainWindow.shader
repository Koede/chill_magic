// What is outside the windows: an overcast evening sky and sea, with rain falling past and running down the pane.
// A simpler stand-in for the web room's window shader (no 3D headland yet).
Shader "Wrenhaven/RainWindow"
{
    Properties
    {
        _SkyTop ("Sky, high", Color) = (0.10, 0.15, 0.24, 1)
        _SkyLow ("Sky, at the horizon", Color) = (0.36, 0.42, 0.50, 1)
        _Sea ("Sea", Color) = (0.05, 0.08, 0.11, 1)
        _Rain ("Rain", Range(0, 1)) = 0.6
    }
    SubShader
    {
        Tags { "Queue" = "Geometry" "RenderType" = "Opaque" "DisableBatching" = "True" }
        Cull Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"
            float4 _SkyTop, _SkyLow, _Sea;
            float _Rain;
            struct v2f { float4 pos : SV_POSITION; float3 world : TEXCOORD0; };

            v2f vert(appdata_base v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.world = mul(unity_ObjectToWorld, v.vertex).xyz;
                return o;
            }

            float hash(float2 p) { p = frac(p * float2(123.34, 456.21)); p += dot(p, p + 45.32); return frac(p.x * p.y); }

            float streaks(float2 uv, float scale, float speed)
            {
                float2 g = float2(uv.x * scale, uv.y * scale * 0.18 + _Time.y * speed);
                float col = floor(g.x);
                g.y += hash(float2(col, scale)) * 7;
                float here = step(1 - 0.35 * _Rain, hash(float2(col, floor(g.y))));
                float thin = smoothstep(0.12, 0, abs(frac(g.x) - 0.5));
                float tail = frac(g.y) * (1 - frac(g.y)) * 4;
                return here * thin * tail;
            }

            float4 frag(v2f i) : SV_Target
            {
                float3 dir = normalize(i.world - _WorldSpaceCameraPos);
                float3 sky = lerp(_SkyLow.rgb, _SkyTop.rgb, saturate(dir.y * 2.5));
                float3 c = dir.y > -0.02 ? sky : lerp(_Sea.rgb, _SkyLow.rgb * 0.5, saturate(1 + dir.y * 12));
                float2 uv = float2(atan2(dir.x, dir.z) * 3, dir.y * 3);
                c += (streaks(uv, 22, 3.2) * 0.12 + streaks(uv + 3.1, 41, 4.5) * 0.07);
                float2 pane = float2(i.world.x + i.world.z, i.world.y);
                c += streaks(pane, 38, 0.55) * 0.1;
                return float4(c, 1);
            }
            ENDCG
        }
    }
}
