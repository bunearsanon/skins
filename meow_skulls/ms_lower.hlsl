// Jeans and feet. Solves the camera too: with the legs alone in the picture the shirt cannot.
#define SL_SOLVES_CAMERA
#include "meow_skulls.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    uint style = ms_style();
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    // One step at a time: with such calls nested in one expression D3DCompile (as run by Proton) wrote black.
    float3 stored = ms_stored(tid.xy);
    MsView w = ms_view(tid.xy, sceneD);
    float3 c = 0.0;
    if (style < 3u)
    {
        c = ms_cloth(tid.xy, w, stored, 0.5);
    }
    else
    {
        c = ms_levels(tid.xy, w, stored, style);
    }
    ms_write(tid.xy, c);
}
