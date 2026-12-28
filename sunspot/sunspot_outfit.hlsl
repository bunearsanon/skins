// Jacket and grenade belt.
#define SL_SOLVES_CAMERA // seen from the side the jacket hides nearly all of the body, which solves it too
#include "sunspot.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    sp_outfit(tid.xy, sceneD, 1.0);
}
