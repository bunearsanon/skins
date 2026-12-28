// Hair, horns and clips.
#define IM_TABLE IM_HAIR
#define IM_ROWS IM_HAIR_ROWS
#include "ironmouse.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 stored = max(SavedAlbedo.Load(int3(tid.xy, 0)).rgb, 0.0);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    ImPaint p = im_paint(stored);
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float3 view = cm_view_dir(tid.xy, sceneD);
    float lit = im_lit(n, 0.0);
    float3 c = lerp(p.shade, p.lit, lit);
    float shine = im_shine(n, view, 0.386, 0.3, 0.5, 0.0);
    c = saturate(c + p.lit * saturate(p.sheen * shine * 2.0 * lerp(0.2, 1.0, lit)));
    c = lerp(c, p.edge, im_outline(tid.xy, sceneD, 0.18, 0.008));
    im_write(tid.xy, c);
}
