// The materials of the pack `fortnite_n`. Lights hang on the camera, see smooth_light.hlsli. What a surface does with the view angle
// (fur, metal, hair, lamps, liquid) follows the compiled shaders of M_FlipbookFaceParent_SandedFerry and MI_HairParent_2023.
// Texture code (prepare.py): a green cast is metal, a blue cast a lamp, a slight violet cast on black leather. On the head yellow glows.
#include "smooth_light.hlsli"
#include "fnn_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

static const float3 NN_LUMA = float3(0.2126, 0.7152, 0.0722);

struct NnView
{
    float3 n;
    float nv;
    float f;      // 1 - nv
    float nh;
    float light;  // even part and key light
    float studio; // what a mirror shows
    float edge;   // light from behind along the outline
    float3 r;
};

// The texel as it stands in the texture: the G-buffer holds it in linear light, the code of prepare.py is in stored values.
float3 nn_texel(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return sl_to_stored(saturate(cm_base_color(px)));
#else
    return sl_to_stored(saturate(SavedAlbedo.Load(int3(px, 0)).rgb));
#endif
}

void nn_view(uint2 px, float sceneD, out NnView w)
{
    w.n = normalize(sl_view_normal(px, sceneD));
    float3 v = normalize(cm_view_dir(px, sceneD));
    w.nv = saturate(dot(w.n, v));
    w.f = 1.0 - w.nv;
    float3 key = normalize(SL_KEY);
    w.nh = saturate(dot(w.n, normalize(key + v)));
    float soft = saturate(dot(w.n, key) * 0.6 + 0.4);
    w.light = lerp(1.0, 0.36 + 0.98 * soft, saturate(FNN_LIGHT));
    w.r = reflect(-v, w.n);
    w.studio = sl_studio(w.r);
    w.edge = smoothstep(0.58, 0.78, w.f) * sl_outline(px, sceneD, w.n) * sl_back_light(w.n);
}

float nn_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// FN_Character_Atlas, green: the ramp over the view angle that Fortnite calls metal LUT. Row 3 for body and tail, row 0 for the cap.
float nn_ramp(float nv, float cap)
{
    static const float BODY[16] = { 1.0, 0.98, 0.93, 0.87, 0.79, 0.72, 0.66, 0.63, 0.63, 0.68, 0.77, 0.88, 1.0, 1.0, 1.0, 1.0 };
    static const float CAP[16] = { 0.25, 0.42, 0.84, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.58, 0.20, 0.055, 0.10, 0.64, 1.0, 1.0 };
    float x = nv * 15.0;
    uint i = min(uint(x), 14u);
    float t = x - float(i);
    return lerp(lerp(BODY[i], BODY[i + 1u], t), lerp(CAP[i], CAP[i + 1u], t), cap);
}

// Compressed whites come out in blotches of pink and yellow; his are all the same cool white. Colours stand a little calmer in the
// recording than in the texture.
float3 nn_calm(float3 paint)
{
    float luma = dot(paint, NN_LUMA);
    float hue = (max(paint.r, max(paint.g, paint.b)) - min(paint.r, min(paint.g, paint.b))) / max(luma, 0.002);
    float white = smoothstep(0.18, 0.34, luma) * (1.0 - smoothstep(0.35, 0.70, hue));
    return max(lerp(lerp(luma.xxx, paint, FNN_SATURATION), luma * float3(0.985, 0.985, 1.09), white), 0.0);
}

// Out of the code: the paint in linear light and how much of each mark is on it (metal/leather from GBuffer1.r/GBuffer2.rgb).
void nn_decode(uint2 px, float3 stored, out float3 paint, out float lamp, out float metal, out float leather)
{
    lamp = saturate((stored.b - 0.5 * (stored.r + stored.g) - 0.01) / 0.79);
    float3 s = saturate((stored - float3(0.20, 0.20, 1.0) * lamp) / max(1.0 - lamp, 0.15));
    s = lerp(s, min(s.r, s.g).xxx, smoothstep(0.03, 0.10, lamp)); // lamps sit on black and white only
    lamp *= smoothstep(0.07, 0.20, lamp); // the navy band of the cap is no lamp
    s.b = min(s.b, 1.25 * max(s.r, s.g));
#ifdef CM_HAS_MATERIAL
    metal = smoothstep(0.30, 0.65, cm_metalness(px)) * (1.0 - lamp);
    float dark = 1.0 - smoothstep(0.26, 0.36, max(s.r, s.g));
    leather = smoothstep(0.60, 0.45, cm_roughness(px)) * dark * (1.0 - lamp) * (1.0 - metal);
#else
    metal = 0.0;
    float dark = 1.0 - smoothstep(0.26, 0.36, max(s.r, s.g));
    leather = 0.0;
#endif
    s = lerp(s, dot(s, NN_LUMA) * float3(0.95, 1.0, 1.12), dark * (1.0 - metal)); // blacks stand cool in the lobby
    paint = nn_calm(sl_to_linear(saturate(s)));
}

float3 nn_metal(float3 paint, NnView w, float cap)
{
    return paint * nn_ramp(w.nv, cap) * (0.38 + 1.35 * w.studio) * float3(0.96, 0.99, 1.06);
}

// Clear coat over white paint: a sharp mirror that grows towards the edge.
float3 nn_lacquer(NnView w, float amount)
{
    return (FNN_SHINE * amount * (0.060 + 0.40 * nn_power(w.f, 4.0)) * w.studio).xxx;
}

// ClothFuzz (exponent 1, blend 0.5, mean of its texture 0.5) and Silk (exponent 1.2, SilkEdgeTint) on the collar
float3 nn_fur(float3 paint, NnView w)
{
    paint = max(lerp(dot(paint, NN_LUMA).xxx, paint, 1.12), 0.0);
    float3 c = saturate(paint * (1.0 + 10.0 * saturate(0.25 * w.f)) * 0.50);
    return lerp(c, float3(0.411, 0.340, 0.170), 0.3 * nn_power(w.f, 1.2));
}

// Marks and lamps: brightest at a slant, as the inverted fresnel of the materials says
float3 nn_lamp(float amount, float f, float power)
{
    float e = sl_to_linear(amount.xxx).r;
    return e * lerp(float3(1.0, 0.66, 0.06), float3(0.93, 0.76, 0.115), smoothstep(0.2, 0.7, e)) * (0.72 + 0.45 * nn_power(f, power)) * FNN_LAMPS;
}

// Brightness, the lift of dark paints, and the inverse of the tone curve, so that the screen shows about these colours.
// `keep` = 1 leaves blacks black.
float3 nn_expose(float3 c, float3 glow, float keep)
{
    c = max(c, 0.0) * FNN_BRIGHTNESS;
    float now = max(dot(c, NN_LUMA), 0.0005);
    c *= lerp(pow(now, FNN_LIFT - 1.0), 1.0, keep);
    return -log(1.0 - min((c + glow) * 0.92, 0.97)) / 0.8;
}

void nn_out(uint2 px, float3 c)
{
    HdrColorOut[px] = float4(c * cm_scene_white(), cm_hdr_in(px).a);
}

// Coat, collar, arms, hands, legs and the hose of the tail
void nn_body(uint2 px, float sceneD, float3 stored)
{
    float3 paint;
    float lamp;
    float metal;
    float leather;
    nn_decode(px, stored, paint, lamp, metal, leather);
    NnView w;
    nn_view(px, sceneD, w);
    float luma = dot(paint, NN_LUMA);
    float top = max(paint.r, 0.001);
    float grey = 1.0 - smoothstep(0.12, 0.30, (paint.r - paint.b) / top);
    float shell = smoothstep(0.20, 0.42, luma) * grey * (1.0 - metal);
    float shown = max(stored.r, 0.001);
    float fur = smoothstep(0.10, 0.20, stored.r - stored.b) * (1.0 - smoothstep(0.62, 0.74, (stored.r - stored.b) / shown)) * (1.0 - metal);

    float3 c = lerp(paint, nn_fur(paint, w), fur) * w.light;
    c = lerp(c, nn_metal(paint, w, 0.0), metal);
    c += nn_lacquer(w, shell);
    c += FNN_SHINE * leather * (0.035 + 0.12 * nn_power(w.f, 3.0)) * w.studio;
    c += FNN_RIM * w.edge * (paint * 0.9 + 0.045);
    float3 light = nn_lamp(lamp, w.f, 0.41);
    cm_mark_added_glow(px, light, max(c, 0.0) + light);
    nn_out(px, nn_expose(c, light, 0.0));
}
