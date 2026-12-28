// Skin of head and neck; the same in the Super Levels.
#define SL_SOLVES_CAMERA
#include "hwh.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    // Before the camera: read after it, D3DCompile (as run by Proton) lost the texel and wrote black. One step at a time, too.
    float3 stored = hw_stored(tid.xy);
    uint style = hw_style();
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    HwView w = hw_view(tid.xy, sceneD);
    float3 c = 0.0;
    float3 colour = sl_to_linear(saturate(stored / HW_PLAIN));
    c = hw_skin(w, colour);
    // The lips shine. They are the only place with more blue than green.
    float lips = smoothstep(0.02, 0.12, (colour.b - colour.g) / hw_top(colour));
    c += lips * (0.05 * w.studio + 0.22 * w.shine);
    hw_write(tid.xy, c);
}
