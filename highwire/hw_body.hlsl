// Suit, straps, ice pads, armour, gloves, shoes. Always worn; tells the pouch which style it is.
#define SL_SOLVES_CAMERA
#include "highwire.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    uint style = hw_style();
    sl_solve_camera(group.xy, thread, style);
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
        float3 cloth = hw_clothes(tid.xy, w, colour, 1.0);
        float3 ice = hw_ice(w, sl_to_linear(stored));
        c = lerp(cloth, ice, special);
    }
    else
    {
        c = hw_levels(tid.xy, sceneD, w, stored, style, 0.0);
    }
    hw_write(tid.xy, c);
}
