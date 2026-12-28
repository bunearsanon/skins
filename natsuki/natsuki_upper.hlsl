// Blazer, sweater, shirt, ribbon and hands. Always worn and the largest piece, so it solves the camera for all.
#define NK_HAS_PAINTS
static const float3 NK_PAINTS[24] = {
    float3(181, 164, 167), float3(109,  79,  90), float3( 66,  46,  54),
    float3(200, 114,  76), float3(137,  71,  60), float3(112,  38,  35), // sweater
    float3(251, 223, 210), float3(239, 142, 126), float3(109,  79,  90), // skin
    float3(200,  20,  38), float3( 98,   9,  30), float3( 35,   6,  10), // ribbon
    float3(181, 164, 167), float3(109,  79,  90), float3( 66,  46,  54), // blazer
    float3(173, 130,  79), float3(123,  78,  43), float3(109,  79,  90), // gold
    float3(164, 136, 142), float3(115,  83,  94), float3( 66,  46,  54), // hem: the blazer darkens towards it
    float3(255, 255, 255), float3(218, 223, 243), float3( 38,  52,  76), // white
};
#define SL_SOLVES_CAMERA
#include "natsuki.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    float3 albedo = nk_albedo(tid.xy);
    sl_solve_camera(gid.xy, gi, 0u);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float top = nk_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 corner = nk_corner(albedo, top);
    NkPaint p = nk_paint(corner);
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float lit = nk_lit(n, 0.05 + 0.95 * nk_threshold(v), 0.34);
    float gold = corner.r * corner.b * (1.0 - corner.g);
    float3 c = lerp(p.shade, p.lit, lit) + nk_gold_shine(n, cm_view_dir(tid.xy, sceneD), 0.81 * gold, lit);
    c = lerp(c, p.outline, max(nk_drawn(v), nk_outline(tid.xy, sceneD, 0.15, 0.008)));
    nk_write(tid.xy, c);
}
