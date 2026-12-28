// Frame and lenses. Too small to solve the camera from; read what the others found.
#include "wolfie.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 stored = wf_texel(tid.xy);
    WfView w = wf_view(tid.xy, sceneD);
    wf_write(tid.xy, lerp(wf_glass(w, wf_colour(stored)), wf_metal(w, stored), wf_special(stored)));
}
