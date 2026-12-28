// Skirt, legs, socks and shoes.
#define SY_PIECE 3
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
    float3 corner = sy_corner(albedo, top);
    SyPaint p = sy_paint(corner);
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float3 c = lerp(p.shade, p.lit, sy_lit(n, 0.05 + 0.95 * sy_threshold(v), 0.34));
    c = lerp(c, p.outline, max(sy_drawn(v), sy_outline(tid.xy, sceneD, 0.15, 0.008)));
    sy_write(tid.xy, c);
}
