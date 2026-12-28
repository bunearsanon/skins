// Skirt and what is under it.
#define MK_HAS_PAINTS
static const float3 MK_PAINTS[24] = {
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41),
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // skirt
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
    float3( 30,  45,  72), float3( 35,  45,  79), float3( 16,  26,  41), // pleat: the depth between two pleats
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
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
    MkPaint p = mk_paint(mk_corner(albedo, top));
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float3 c = lerp(p.shade, p.lit, mk_lit(n, 0.05 + 0.95 * mk_threshold(v), 0.34));
    c = lerp(c, p.outline, max(mk_drawn(v), mk_outline(tid.xy, sceneD, 0.15, 0.008)));
    mk_write(tid.xy, c);
}
