// Hair, cap and the lamps under its peak.
#include "fnn.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 stored = nn_texel(tid.xy); // read first: D3DCompile can draw black otherwise
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 paint;
    float lamp;
    float metal;
    float leather;
    nn_decode(tid.xy, stored, paint, lamp, metal, leather);
    NnView w;
    nn_view(tid.xy, sceneD, w);
    float luma = dot(paint, NN_LUMA);
    float hair = smoothstep(0.10, 0.22, luma) * (1.0 - metal) * (1.0 - smoothstep(0.02, 0.10, lamp));
    float cap = (1.0 - smoothstep(0.06, 0.12, luma)) * (1.0 - metal);

    paint *= lerp(1.0, clamp(nn_power(luma / 0.55, 0.9), 0.55, 1.25), hair); // strands stand out more in the lobby's light
    // BaseColor_Fresnel_Brightness 0.6, exponent 3.5, Fresnel_Brightness_Multiple 0.5
    float3 c = lerp(paint, saturate(paint * (1.0 + 0.3 * nn_power(w.f, 3.5))), hair) * w.light;
    c = lerp(c, lerp(0.55, 1.2, smoothstep(0.03, 0.10, paint.r - paint.b)) * nn_metal(paint, w, 1.0), metal);
    c *= (1.0 - lamp) * (1.0 - lamp);
    float band = 0.10 * nn_power(w.nh, 12.0) + 0.42 * smoothstep(0.25, 0.95, nn_power(w.nh, 26.0));
    c += FNN_SHINE * hair * (paint * 1.1 + 0.02) * band;
    c += FNN_SHINE * cap * (0.022 + 0.10 * nn_power(w.f, 3.0)) * w.studio;
    c += FNN_RIM * w.edge * (paint * 0.9 + 0.045);
    float3 light = nn_lamp(lamp, w.f, 1.0);
    cm_mark_added_glow(tid.xy, light, max(c, 0.0) + light);
    nn_out(tid.xy, nn_expose(c, light, 0.0));
}
