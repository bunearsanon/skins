// Hood up or down, with the hair. Solves the camera like the suit: in a close-up it may be alone.
#define SL_SOLVES_CAMERA
#include "hwh.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    // Before the camera: read after it, D3DCompile (as run by Proton) lost the texel and wrote black. One step at a time, too.
    float3 stored = hw_stored(tid.xy);
    float2 pbr = hw_pbr(tid.xy);
    uint style = hw_style();
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    HwView w = hw_view(tid.xy, sceneD);
    float3 c = 0.0;
    if (style == 1u || style == 5u)
    {
        c = hw_clothes(w, stored, style == 5u, pbr);
    }
    else
    {
        c = hw_levels(tid.xy, sceneD, w, stored, style, 2.0);
    }
    hw_write(tid.xy, c);
}
