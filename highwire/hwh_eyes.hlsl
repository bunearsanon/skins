// Eyes, lashes, teeth and tongue: her base mesh, the same in every style. Too small to solve the camera; the face does it.
#include "hwh.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 stored = hw_stored(tid.xy);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    HwView w = hw_view(tid.xy, sceneD);
    float3 colour = sl_to_linear(saturate(stored / HW_PLAIN));
    float light = 0.62 + 0.38 * smoothstep(-0.5, 0.7, w.key);
    float3 c = colour * lerp(1.0, light, HIGHWIRE_LIGHT) + 0.03 * w.shine;
    hw_write(tid.xy, c);
}
