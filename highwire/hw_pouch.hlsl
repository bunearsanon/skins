// The pouch on the belt, the part every style has in common. Its style is the one the body wrote down.
#include "highwire.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    uint style = clamp(EnvState[19], 1u, 4u);
    float3 stored = hw_stored(tid.xy);
    HwView w = hw_view(tid.xy, sceneD);
    float3 c = 0.0;
    if (style == 1u)
    {
        HwTexel t = hw_texel(stored);
        float3 leather = float3(0.020, 0.020, 0.021) * (0.35 + 0.9 * t.level);
        float3 colour = lerp(leather, 0.55 * (0.4 + 0.7 * t.level), saturate(t.accent + t.second));
        c = hw_clothes(tid.xy, w, colour, 1.0);
    }
    else
    {
        c = hw_levels(tid.xy, sceneD, w, stored, style, 0.0);
    }
    hw_write(tid.xy, c);
}
