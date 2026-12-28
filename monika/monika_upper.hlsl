// Blazer, sweater, shirt, ribbon and hands. Always worn and the largest piece, so it solves the camera for all.
#define MK_HAS_PAINTS
static const float3 MK_PAINTS[24] = {
    float3(181, 164, 167), float3(109,  79,  90), float3( 66,  46,  54),
    float3(200, 114,  76), float3(137,  71,  60), float3( 35,  49,  74), // sweater
    float3(252, 235, 211), float3(216, 129, 117), float3(109,  79,  90), // skin
    float3(189,  14,  38), float3( 93,   9,  21), float3( 93,   9,  21), // ribbon
    float3(181, 164, 167), float3(109,  79,  90), float3( 66,  46,  54), // blazer
    float3(173, 130,  79), float3(123,  78,  43), float3(109,  79,  90), // gold
    float3(160, 130, 137), float3(118,  85,  97), float3( 66,  46,  54), // hem: the blazer darkens towards it
    float3(255, 255, 255), float3(218, 223, 243), float3( 37,  50,  74), // white
};
#define SL_SOLVES_CAMERA
#include "monika.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    float3 albedo = mk_albedo(tid.xy);
    sl_solve_camera(gid.xy, gi, 0u);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float top = mk_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 corner = mk_corner(albedo, top);
    MkPaint p = mk_paint(corner);
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float lit = mk_lit(n, 0.05 + 0.95 * mk_threshold(v), 0.34);
    float gold = corner.r * corner.b * (1.0 - corner.g);
    float3 c = lerp(p.shade, p.lit, lit) + mk_body_shine(n, cm_view_dir(tid.xy, sceneD), 0.81 * gold, lit);
    c = lerp(c, p.outline, max(mk_drawn(v), mk_outline(tid.xy, sceneD, 0.15, 0.008)));
    mk_write(tid.xy, c);
}
