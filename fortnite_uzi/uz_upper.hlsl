// Jacket, collar and hands. Always worn and the largest piece, so it solves the camera for all.
#define SL_SOLVES_CAMERA
#include "fnuzi.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    float3 stored = fu_texel(tid.xy); // read before the camera is solved: D3DCompile can draw black otherwise
    sl_solve_camera(gid.xy, gi, 0u);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    fu_draw(tid.xy, sceneD, stored, 0.0, 0.0);
}
