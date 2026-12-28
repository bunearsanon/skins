// Face, eyes, mouth and the tails, which wear the same texture. Solves the camera: in a close-up it may be alone.
#define SL_SOLVES_CAMERA
#define KM_BEHIND 0.25
#include "kimiko.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    float3 stored = km_texel(tid.xy);
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    KmView w = km_view(tid.xy, sceneD);
    km_write(tid.xy, km_all(w, stored, 0.8, 1.0, 0.0));
}
