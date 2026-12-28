// Face with its mouths, hood, fur and spikes. Tells the eyes which face they are in.
#define SL_SOLVES_CAMERA // like body and jacket: in a close-up it may be alone
#include "sunspot.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    sl_solve_camera(group.xy, thread, sp_cold() ? 2u : 1u); // the eyes ask for the style of the face
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    sp_outfit(tid.xy, sceneD, 0.0);
}
