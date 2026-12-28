// The tail. Too thin to solve the camera from; reads what the others found.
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
    wf_write(tid.xy, wf_all(w, stored, 0.6, 1.0));
}
