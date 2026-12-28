// Blazer, sweater, shirt, ribbon and hands. Always worn and the largest piece, so it solves the camera for all.
#define SY_PIECE 2
#define SL_SOLVES_CAMERA
#include "sayori.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    sl_solve_camera(gid.xy, gi, 0u);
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
    float lit = sy_lit(n, 0.05 + 0.95 * sy_threshold(v), 0.34);
    float3 c = lerp(p.shade, p.lit, lit);
    float gold = corner.r * corner.b * (1.0 - corner.g);
    c += gold * lit * sy_shine(n, view, 0.28, 0.2, 0.71, 0.46) * float3(1.0, 0.76, 0.41);
    c = lerp(c, p.outline, max(sy_drawn(v), sy_outline(tid.xy, sceneD, 0.15, 0.008)));
    sy_write(tid.xy, c);
}
