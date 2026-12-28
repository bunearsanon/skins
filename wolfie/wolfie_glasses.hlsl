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
    WfTexel t = wf_texel(tid.xy);
    WfView w = wf_view(tid.xy, sceneD);
    wf_write(tid.xy, lerp(wf_glass(w, t.colour), wf_metal(w, t), t.metal));
}
