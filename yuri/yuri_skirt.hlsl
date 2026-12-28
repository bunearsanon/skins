// Skirt and what is under it.
#define YR_HAS_PAINTS
static const float3 YR_PAINTS[24] = {
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41),
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // skirt
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
    float3( 27,  42,  68), float3( 27,  42,  68), float3( 16,  26,  41), // pleat: the depth between two pleats
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // (free)
};
#include "yuri.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 albedo = yr_albedo(tid.xy);
    float top = yr_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    YrPaint p = yr_paint(yr_corner(albedo, top));
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float3 c = lerp(p.shade, p.lit, yr_lit(n, 0.05 + 0.95 * yr_threshold(v), 0.34));
    c = lerp(c, p.outline, max(yr_drawn(v), yr_outline(tid.xy, sceneD, 0.15, 0.008)));
    yr_write(tid.xy, c);
}
