// The wolf mask. Solves the camera like the body: in a close-up it may be alone.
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
        // Silk: a dark blue edge; thin film: IceQueenBlueGradient where the surface turns away.
        float away = 1.0 - w.nv;
        float3 paint = hw_clothes(tid.xy, w, colour, 0.8);
        paint += float3(0.024, 0.05, 0.0625) * (0.15 * hw_power(away, 0.5)) + float3(0.10, 0.30, 0.80) * (0.035 * away * away);
        float3 teeth = sl_to_linear(stored / hw_top(stored)) * float3(0.55, 1.25, 1.9) * (0.8 + 0.6 * w.nv);
        c = lerp(paint, hw_bright(teeth * HIGHWIRE_GLOW), special);
        cm_mark_glow(tid.xy, special);
    }
    else
    {
        c = hw_levels(tid.xy, sceneD, w, stored, style, 1.0);
    }
    hw_write(tid.xy, c);
}
