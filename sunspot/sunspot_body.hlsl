// Sweater, shorts, legs, gloves, shoes. Always worn, so it solves the camera. The head keeps the word: its style.
#define SL_SOLVES_CAMERA
#define SP_GLOW_FALLOFF 1.2 // fingers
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
    sp_outfit(tid.xy, sceneD, 0.0);
}
