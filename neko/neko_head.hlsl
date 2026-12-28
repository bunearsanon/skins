// The human head. Lips and irises are coded; their colour belongs to the style.
#include "neko.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    uint style = EnvState[19];
    float3 c = SavedAlbedo.Load(int3(tid.xy, 0)).rgb;
    float3 stored = fn_to_stored(c);
    float lips = smoothstep(0.10, 0.35, stored.b - stored.g), iris = smoothstep(0.05, 0.25, stored.g - max(stored.r, stored.b));
    float light = max(stored.r, max(stored.g, stored.b));
    float3 lip = float3(0.642, 0.093, 0.045), eye = float3(0.022, 0.339, 0.310);
    if (style == ROAR)        { eye = float3(0.440, 0.200, 0.050); }
    else if (style == GOLD)   { lip = float3(0.738, 0.280, 0.032); eye = float3(0.303, 0.171, 0.037); }
    else if (style == HOLO)   { lip = float3(0.640, 0.278, 0.438); eye = float3(0.019, 0.131, 0.182); }
    else if (style == ICE)    { lip = float3(0.405, 0.489, 0.573); eye = float3(0.019, 0.131, 0.182); }
    else if (style == GALAXY) { lip = float3(0.591, 0.099, 0.409); }
    float3 skin = c * float3(0.78, 0.72, 0.72); // the material's `SkinTint`
    skin = lerp(skin, lip * light, lips);
    skin = lerp(skin, eye * light * 1.3, iris);
    NkView w = nk_view(tid.xy, sceneD);
    nk_write(tid.xy, nk_matte(w, skin, 0.12, lerp(0.35, 1.0, max(lips, iris)), float3(0.50, 0.36, 0.40)) + 0.6 * nk_rim(w));
}
