// Head: shaded skin with a blush; eyes, lashes, brows and mouth as painted.
#include "natsuki.hlsli"

static const float3 NK_SKIN_LIT = float3(255, 223, 206);
static const float3 NK_SKIN_BLUSH = float3(249, 203, 187);
static const float3 NK_SKIN_SHADE = float3(239, 142, 126);
static const float3 NK_SKIN_LINE = float3(47, 3, 18);
static const float3 NK_SKIN_EDGE = float3(78, 20, 32); // Fortnite: (47, 3, 18), but softened over a pixel or two

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 albedo = nk_albedo(tid.xy);
    float top = nk_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 c = albedo;
    if (albedo.g >= top && albedo.b < 0.06 * top && v > 0.10)
    {
        float3 n = normalize(sl_view_normal(tid.xy, sceneD));
        float3 lit = lerp(sl_to_linear(NK_SKIN_LIT / 255.0), sl_to_linear(NK_SKIN_BLUSH / 255.0), saturate(albedo.r / top / 0.85));
        c = lerp(sl_to_linear(NK_SKIN_SHADE / 255.0), lit, nk_lit(n, 0.9 * nk_threshold(v), 0.25));
        c = lerp(c, sl_to_linear(NK_SKIN_LINE / 255.0), nk_drawn(v));
        c = lerp(c, sl_to_linear(NK_SKIN_EDGE / 255.0), nk_outline(tid.xy, sceneD, 0.15, 0.025));
    }
    nk_write(tid.xy, c);
}
