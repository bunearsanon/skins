// The materials of the pack `fortnite_uzi`. Lights hang on the camera, see smooth_light.hlsli.
// Texture code (prepare.py): a green cast is metal. On the head a violet cast glows.
#include "smooth_light.hlsli"
#include "fnuzi_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// The colour as the texture stores it. SavedAlbedo is linear light already; the codes and thresholds below are in stored values.
float3 fu_texel(uint2 px)
{
    return sl_to_stored(saturate(SavedAlbedo.Load(int3(px, 0)).rgb));
}

float fu_highlight(float nh, float size)
{
    return 0.07 * pow(nh, 12.0) + 0.30 * smoothstep(0.25, 0.95, pow(nh, size));
}

void fu_draw(uint2 px, float sceneD, float3 stored, float hair, float head)
{
    float3 n = normalize(sl_view_normal(px, sceneD));
    float3 v = normalize(cm_view_dir(px, sceneD));
    float nv = saturate(dot(n, v));
    float3 key = normalize(SL_KEY);
    float nh = saturate(dot(n, normalize(key + v)));
    float soft = saturate(dot(n, key) * 0.6 + 0.4);

    float glow = head * smoothstep(0.05, 0.13, stored.b - stored.g);
    float metal = (1.0 - head) * smoothstep(0.035, 0.09, stored.g - max(stored.r, stored.b));
    metal = max(metal, head * smoothstep(0.035, 0.09, stored.g - max(stored.r, stored.b)));
    // Nothing of hers is green, so whatever is came from the code, also half way to a dark seam.
    float3 paint = sl_to_linear(float3(stored.r, min(stored.g, max(stored.r, stored.b)), stored.b));
    float luma = dot(paint, float3(0.2126, 0.7152, 0.0722));
    paint = max(lerp(luma.xxx, paint, FNUZI_SATURATION * (1.0 - metal)), 0.0);

    // Hair has contrast and brightness of its own in the material; measured on the recording. Violet cloth is stronger there too.
    paint = lerp(paint, FNUZI_HAIR * pow(max(paint, 1e-4), FNUZI_HAIR_CONTRAST), hair);
    float violet = (1.0 - head) * (1.0 - hair) * (1.0 - metal) * smoothstep(0.03, 0.09, min(stored.r, stored.b) - stored.g);
    paint = lerp(paint, 1.35 * max(lerp(luma.xxx, paint, FNUZI_CLOTH_VIOLET), 0.0), violet);

    // White shell and black visor are lacquered, cloth is not.
    float shell = smoothstep(0.38, 0.60, luma) * (1.0 - metal);
    float visor = head * (1.0 - smoothstep(0.02, 0.10, luma)) * (1.0 - glow);
    float gloss = saturate(shell * 0.45 + visor);

    float edge = smoothstep(0.58, 0.78, 1.0 - nv) * sl_outline(px, sceneD, n) * sl_back_light(n);
    float light = lerp(1.0, 0.72 + 0.50 * soft, saturate(FNUZI_LIGHT));
    float3 r = reflect(-v, n);
    float studio = sl_studio(r);

    float3 c = paint * light;
    c = lerp(c, paint * float3(0.90, 1.0, 1.14) * (0.22 + 0.80 * studio), metal);
    c += FNUZI_SHINE * gloss * (0.012 + 0.20 * pow(1.0 - nv, 4.0)) * studio;
    c += FNUZI_SHINE * hair * (paint * 1.3 + 0.02) * fu_highlight(nh, 26.0);
    c += FNUZI_RIM * edge * (paint * 0.9 + 0.045) * (1.0 - glow);
    c *= FNUZI_BRIGHTNESS;
    // White is right as it is, the visor stays black.
    float now = max(dot(c, float3(0.2126, 0.7152, 0.0722)), 0.0005);
    c *= lerp(pow(now, FNUZI_LIFT - 1.0), 0.8, visor);

    // The code took some green out of the white; the brighter the frame, the more of it comes back.
    float3 lamp = sl_to_linear(stored + float3(0.0, 0.16, 0.0) * smoothstep(0.80, 0.98, stored.r));
    c = lerp(c, lamp * FNUZI_GLOW, glow);
    // Through the inverse of the tone curve, so that the screen shows about these colours.
    c = -log(1.0 - min(max(c, 0.0) * 0.92, 0.97)) / 0.8;
    cm_mark_glow(px, glow);
    HdrColorOut[px] = float4(c * cm_scene_white(), cm_hdr_in(px).a);
}
