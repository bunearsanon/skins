// Eyes, lower lashes and the earring, the same mesh in every style; the style is the one the shirt wrote down.
#include "meow_skulls.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    uint style = clamp(EnvState[19], 1u, 5u);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    // One step at a time: with such calls nested in one expression D3DCompile (as run by Proton) wrote black.
    float3 stored = ms_stored(tid.xy);
    MsView w = ms_view(tid.xy, sceneD);
#ifdef CM_HAS_MATERIAL
    float ring = smoothstep(0.35, 0.65, cm_metalness(tid.xy));
#else
    float ring = 0.0;
#endif
    float3 colour = sl_to_linear(stored);
    // The eyes glow with their own picture (0.5 by day) on top of the light on them.
    float3 shine = colour * (0.45 * MEOW_EYES);
    float3 lit = ms_matte(w, colour * 0.75) + shine + w.shine * 0.15;
    float3 eyes = ms_bright(lit * MS_EXPOSURE);
    float cavity = saturate((cm_luminance(colour) / 0.55 - 0.55) / 0.45);
    float3 steel = 0.0;
    float3 light = 0.0, sum = 1.0; // of the ring: what glows, and all of it
    if (style < 3u)
    {
        steel = ms_bright(ms_metal(w, 0.55 * (0.4 + 0.6 * cavity), 0.65) * 1.25 * MS_EXPOSURE);
    }
    else if (style == 3u)
    {
        float3 amber = float3(1.0, 0.426, 0.058); // the beanie's material has a colour of its own for this layer
        light = 5.0 * amber * ((1.0 - ms_power(w.f, 0.25)) * cavity * MEOW_PRINT);
        sum = ms_matte(w, amber) + light;
        steel = ms_bright(sum);
    }
    else if (style == 4u)
    {
        steel = ms_bright(ms_metal(w, 1.0, 0.6)); // the glow of this layer is black on the beanie's material
    }
    else
    {
        sum = ms_third(w, cavity, style, light);
        steel = ms_bright(sum);
    }
    float3 c = lerp(eyes, steel, ring);
    cm_mark_added_glow(tid.xy, lerp(shine, light, ring), lerp(lit, sum, ring));
    ms_write(tid.xy, c);
}
