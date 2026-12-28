// Hair with its painted highlight, and the bow.
#define SY_PIECE 1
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
    float3 view = cm_view_dir(tid.xy, sceneD);
    float lit = sy_lit(n, sy_threshold(v), 0.5);
    float3 c = lerp(p.shade, p.lit, lit);
    float band = corner.r * corner.b * (1.0 - corner.g);
    float shine = sy_shine(n, view, 1.0, 0.4, 0.21, 0.72);
    c += band * 0.36 * shine * lerp(0.2, 1.0, lit) * float3(1.0, 0.899, 0.514);
    c = lerp(c, p.outline, max(sy_drawn(v), sy_outline(tid.xy, sceneD, 0.10, 0.008)));
    sy_write(tid.xy, c);
}
