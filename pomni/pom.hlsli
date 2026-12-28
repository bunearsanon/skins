// The materials of the pack `pomni`. Lights hang on the camera, see smooth_light.hlsli. What the surfaces are follows the compiled shaders
// of M_CharacterParent_2023, M_FlipbookFace_AgarBelly and MI_HairParent_2023: plain lit paint, specular 0.3 and roughness 0.58 on cloth
// and skin, soft light on skin, 0.75 and 0.25 on eyes and lids, half metal with a stretched highlight on the hair.
#include "smooth_light.hlsli"
#include "pom_settings.hlsli"

static const float3 POM_LUMA = float3(0.2126, 0.7152, 0.0722);

struct PomView
{
    float3 n;
    float3 v;
    float nv;
    float f;    // 1 - nv
    float nh;
    float key;  // wrapped key light, 0 to 1
    float edge; // light from behind
};

// The G-buffer holds the paint in linear light already.
float3 pom_paint(uint2 px)
{
    return saturate(SavedAlbedo.Load(int3(px, 0)).rgb);
}

void pom_view(uint2 px, float sceneD, out PomView w)
{
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = normalize(cm_view_dir(px, sceneD));
    w.nv = saturate(dot(w.n, w.v));
    w.f = 1.0 - w.nv;
    float3 key = normalize(SL_KEY);
    w.nh = saturate(dot(w.n, normalize(key + w.v)));
    w.key = saturate(dot(w.n, key) * 0.6 + 0.4);
    // The lobby's light from behind on the left: broad and soft, over the whole turn of the surface and not as a line
    float left = smoothstep(0.42, 0.98, dot(w.n, normalize(float3(-0.93, 0.30, -0.05))));
    float right = smoothstep(0.62, 1.0, dot(w.n, normalize(float3(0.95, 0.20, -0.22))));
    w.edge = left * smoothstep(0.36, 0.98, w.f) + 0.5 * right * smoothstep(0.55, 0.95, w.f);
}

float pom_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// 1 on skin: pale and hardly coloured. Suit and hat have no such paint.
float pom_skin(float3 paint)
{
    float top = max(paint.r, max(paint.g, paint.b));
    float low = min(paint.r, min(paint.g, paint.b));
    return smoothstep(0.20, 0.35, low) * smoothstep(0.45, 0.60, low / max(top, 0.001));
}

float3 pom_lit(float3 paint, PomView w, float skin)
{
    paint = max(lerp(dot(paint, POM_LUMA).xxx, paint, POM_SATURATION), 0.0);
    float light = lerp(1.0, lerp(0.30 + 0.92 * w.key, 0.62 + 0.66 * w.key, skin), saturate(POM_LIGHT));
    float3 c = paint * light * lerp(1.0, float3(1.02, 1.07, 1.09), skin);
    c += POM_SHINE * (0.020 * pom_power(w.nh, 8.0) + 0.040 * pom_power(w.f, 4.0)) * w.key;
    c += POM_RIM * w.edge * (paint * 0.5 + 0.55);
    return c;
}

// The inverse of the tone curve, so that the screen shows about these colours
void pom_out(uint2 px, float3 c)
{
    c = max(c, 0.0) * POM_BRIGHTNESS;
    c = -log(1.0 - min(c * 0.92, 0.97)) / 0.8;
    HdrColorOut[px] = float4(c * cm_scene_white(), cm_hdr_in(px).a);
}
