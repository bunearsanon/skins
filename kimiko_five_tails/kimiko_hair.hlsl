// Hair and its gold. Always worn, so they solve the camera.
#define SL_SOLVES_CAMERA
#define KM_BEHIND 0.10 // locks in front of locks are no outline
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
    km_write(tid.xy, km_hair(w, stored));
}
