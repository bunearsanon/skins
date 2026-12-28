// Face, eyes, mouth. Solves the camera: in a close-up it may be alone.
#define SL_SOLVES_CAMERA
#define WF_BEHIND 0.25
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
    wf_write(tid.xy, wf_all(w, stored, 1.0, 1.0));
}
