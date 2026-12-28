// Thighs, stockings and shoes. The stockings fade from brown to plum, and their bronze sheen fades with them.
#define MK_HAS_PAINTS
static const float3 MK_PAINTS[24] = {
    float3( 66,  46,  57), float3( 54,  38,  46), float3( 35,   6,  10),
    float3(108,  61,  65), float3( 90,  53,  54), float3( 35,   6,  10), // top: of the stocking, with sheen
    float3( 66,  46,  57), float3( 54,  38,  46), float3( 35,   6,  10), // low: from the knee down
    float3( 90,  54,  60), float3( 74,  46,  51), float3( 35,   6,  10), // mid: where the sheen has ended
    float3(255, 158, 164), float3(222, 117, 137), float3( 35,   6,  10), // toe
    float3(252, 235, 211), float3(216, 129, 117), float3(109,  79,  90), // skin
    float3(255, 253, 255), float3(170, 186, 214), float3( 35,   6,  10), // shoe
    float3(255, 253, 255), float3(170, 186, 214), float3( 35,   6,  10), // (free)
};
#include "monika.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 albedo = mk_albedo(tid.xy);
    float top = mk_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 corner = mk_corner(albedo, top);
    MkPaint p = mk_paint(corner);
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float lit = mk_lit(n, 0.05 + 0.95 * mk_threshold(v), 0.34);
    float amount = 0.20 * corner.r * (1.0 - corner.g) * (1.0 - corner.b) + 0.32 * corner.b * (1.0 - corner.r);
    float3 c = lerp(p.shade, p.lit, lit) + mk_body_shine(n, cm_view_dir(tid.xy, sceneD), amount, lit);
    c = lerp(c, p.outline, max(mk_drawn(v), mk_outline(tid.xy, sceneD, 0.15, 0.008)));
    mk_write(tid.xy, c);
}
