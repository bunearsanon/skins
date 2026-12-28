// Fur and shirt. Always worn, so it solves the camera.
#define SL_SOLVES_CAMERA
#include "metalhead.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 texel = mt_texel(tid.xy);
    MtView w = mt_view(tid.xy, sceneD);
    mt_write(tid.xy, mt_cloth(texel, w) + mt_ink(texel, w));
}
