// Head: skin, eyes, lashes, mouth.
#define IM_TABLE IM_HEAD
#define IM_ROWS IM_HEAD_ROWS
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
    float3 c = lerp(p.shade, p.lit, im_lit(n, 0.0));
    c = lerp(c, p.edge, im_outline(tid.xy, sceneD, 0.15, 0.025));
    im_write(tid.xy, c);
}
