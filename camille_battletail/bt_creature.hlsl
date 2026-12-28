// Head, body and legs: fur, pink skin, paws, whiskers, eyes. Always worn, so it solves the camera.
#define SL_SOLVES_CAMERA
#include "battletail.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    float3 stored = bt_stored(tid.xy);
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    BtView w = bt_view(tid.xy, sceneD);
    float3 c = bt_creature(stored, w);
    bt_write(tid.xy, c);
}
