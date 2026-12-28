// The fur collar. Solves the camera like the body: from above it hides most of it.
#define SL_SOLVES_CAMERA
#include "highwire.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    uint style = hw_style();
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    // One step at a time: with such calls nested in one expression D3DCompile (as run by Proton) wrote black.
    float3 stored = hw_stored(tid.xy);
    HwView w = hw_view(tid.xy, sceneD);
    float3 c = 0.0;
    if (style == 1u)
    {
        float special = smoothstep(HW_PLAIN + 0.01, HW_PLAIN + 0.05, hw_top(stored));
        float3 colour = sl_to_linear(saturate(stored / HW_PLAIN));
        float3 fur = colour * (1.0 + 3.0 * saturate(0.355 * hw_power(1.0 - w.nv, 2.0)));
        c = hw_matte(w, fur) * 1.15 + 0.05 * w.studio + w.edge * 0.4;
    }
    else
    {
        c = hw_levels(tid.xy, sceneD, w, stored, style, 0.0);
    }
    hw_write(tid.xy, c);
}
