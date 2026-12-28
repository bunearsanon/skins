// Jacket, clothes, hands, shoes, and shirt to leg warmers without the squares. Always worn, so they solve the camera.
#define SL_SOLVES_CAMERA
#include "catrin.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    float3 stored = cg_texel(tid.xy);
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    CgView w = cg_view(tid.xy, sceneD);
    float3 c = cg_all(w, stored, 0.6, 0.5, 0.0);
    cg_write(tid.xy, c);
}
