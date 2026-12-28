// Head: shaded skin with a blush; eyes, lashes, brows and mouth as painted.
#define SY_PIECE 0
#include "sayori.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 albedo = sy_albedo(tid.xy);
    float top = sy_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 c = albedo;
    if (albedo.g >= top && albedo.b < 0.06 * top && v > 0.10)
    {
        float3 n = normalize(sl_view_normal(tid.xy, sceneD));
        float3 lit = lerp(sl_to_linear(SY_SKIN_LIT / 255.0), sl_to_linear(SY_SKIN_BLUSH / 255.0), saturate(albedo.r / top));
        c = lerp(sl_to_linear(SY_SKIN_SHADE / 255.0), lit, sy_lit(n, 0.9 * sy_threshold(v), 0.25));
        c = lerp(c, sl_to_linear(SY_SKIN_LINE / 255.0), sy_drawn(v));
        c = lerp(c, sl_to_linear(SY_SKIN_EDGE / 255.0), sy_outline(tid.xy, sceneD, 0.10, 0.025));
    }
    else
    {
        // Measured on the recording: the light in the iris is a calmer blue there, and the corners of the lashes are darker.
        float cyan = smoothstep(0.25, 0.75, min(albedo.g, albedo.b) - albedo.r);
        float brown = smoothstep(2.0, 4.0, albedo.r / max(albedo.b, 1e-3)) * (1.0 - smoothstep(0.22, 0.34, albedo.r));
        c *= lerp(1.0, float3(0.60, 0.58, 0.85), cyan) * lerp(1.0, 0.45, brown);
    }
    sy_write(tid.xy, c);
}
