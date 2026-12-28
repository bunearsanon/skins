// Body and clothes. Always worn, so they solve the camera.
#define SL_SOLVES_CAMERA
#include "wolfie.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    float3 stored = wf_texel(tid.xy);
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    WfView w = wf_view(tid.xy, sceneD);
    wf_write(tid.xy, wf_all(w, stored, 0.6, 1.0));
}
