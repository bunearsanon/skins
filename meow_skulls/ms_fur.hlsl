// Head, eyelids, brows, mouths and the tail: fur in every style. Solves the camera, a close-up may show nothing else.
#define SL_SOLVES_CAMERA
#include "meow_skulls.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    uint style = ms_style();
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    // One step at a time: with such calls nested in one expression D3DCompile (as run by Proton) wrote black.
    float3 stored = ms_stored(tid.xy);
    MsView w = ms_view(tid.xy, sceneD);
    float3 colour = sl_to_linear(stored);
    float3 c = ms_fur(w, colour);
    ms_write(tid.xy, c);
}
