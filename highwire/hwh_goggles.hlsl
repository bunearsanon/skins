// The goggles: glossy, with signs in the lenses that glow.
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
    if (style == 1u || style == 5u)
    {
        float special = smoothstep(HW_PLAIN + 0.01, HW_METAL - 0.01, hw_top(stored));
        float3 colour = sl_to_linear(saturate(stored / HW_PLAIN));
        float3 plastic = hw_matte(w, colour) + 0.035 * w.studio + 0.25 * w.shine + w.edge * 0.3;
        float3 hue = sl_to_linear(stored);
        float3 signs = hw_bright(hue * (1.2 * HIGHWIRE_GLOW));
        c = lerp(plastic, signs, special);
        cm_mark_glow(tid.xy, special);
    }
    else
    {
        c = hw_levels(tid.xy, sceneD, w, stored, style, 1.0);
    }
    hw_write(tid.xy, c);
}
