// Head: shaded skin and neck; eyes, mouth and brows as painted.
#define AL_PIECE AL_HEAD
#include "alastor.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 albedo = al_albedo(tid.xy);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float top = al_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float3 c = albedo;
    if (max(albedo.g, albedo.b) > 1.6 * albedo.r && v > 0.08)
    {
        float2 share = saturate((albedo.gb / top - 0.04) / 0.86);
        float nose = min(share.x, share.y);
        uint row = al_demon() ? 4u : 0u;
        float neck = saturate(share.y - share.x);
        float3 lit = lerp(sl_to_linear(AL_SKIN[row] / 255.0), sl_to_linear(AL_SKIN[row + 2u] / 255.0), neck);
        float3 shade = lerp(sl_to_linear(AL_SKIN[row + 1u] / 255.0), sl_to_linear(AL_SKIN[row + 3u] / 255.0), neck);
        float threshold = lerp(al_threshold(v), 0.40, nose);
        c = lerp(shade, lit, al_lit(n, threshold));
        c = lerp(c, sl_to_linear(AL_INK / 255.0), al_drawn(v));
        // One side of the nose is drawn: the one that lies away from the viewer.
        float side = v > 0.5 * (AL_NOSE_A + AL_NOSE_B) ? -n.x : n.x;
        c = lerp(c, sl_to_linear(AL_INK / 255.0), nose * smoothstep(-0.06, 0.02, side));
    }
    c = lerp(c, sl_to_linear(AL_INK / 255.0), al_outline(tid.xy, sceneD, 0.30, 0.025));
    al_write(tid.xy, c);
}
