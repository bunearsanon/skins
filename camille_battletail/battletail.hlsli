// Fortnite's Character_Mouse, style "Battletail", as custom materials (cs_5_1, `replace_uber`). Included by bt_*.hlsl.
// Skin, cloth fuzz, silk and rim follow the compiled shaders of MI_F_MED_Mouse_Squeak_Body, _Head, _Fur and MI_eyes with the
// values of those instances. The light on them is ours, matched to the lobby recording.
#ifndef BATTLETAIL
#define BATTLETAIL
#include "smooth_light.hlsli"
#include "battletail_settings.hlsli"

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Fur, skin, paws, whiskers and eyes share a texture. Which one a texel is shows in the channel that is stored too low:
//   fur       srgb * FUR, nearly black otherwise    none
//   skin      green  * LOW                          green
//   paws      srgb * FUR, blue * LOW                blue
//   whiskers  red and green * LOW                   red and green
//   eyes      red and green swapped, then red * LOW red
static const float BT_FUR = 2.5;
static const float BT_LOW = 0.4;

struct BtTexel
{
    float3 fur, skin, paw, pale, eye; // linear colour, if it is this material
    float isSkin, isPaw, isPale, isEye;
};

// Read this first, before the camera is solved: fetched after it, Proton's D3DCompile returned black (seen on Sugar).
float3 bt_stored(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return sl_to_stored(cm_base_color(px));
#else
    return sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
#endif
}

BtTexel bt_decode(float3 s)
{
    BtTexel t;
    float most = max(max(s.r, max(s.g, s.b)), 0.08);
    t.isSkin = smoothstep(0.20, 0.36, (min(s.r, s.b) - s.g) / most);
    t.isPaw = smoothstep(0.28, 0.44, (min(s.r, s.g) - s.b) / most);
    t.isPale = smoothstep(0.28, 0.44, (s.b - max(s.r, s.g)) / most);
    t.isEye = smoothstep(0.28, 0.44, (s.g - s.r) / most) * (1.0 - t.isPale);
    t.fur = sl_to_linear(s / BT_FUR);
    // Where filtering mixes two materials the low channel comes out too high. In none of them it is above the others.
    t.skin = sl_to_linear(float3(s.r, min(s.g / BT_LOW, 0.9 * min(s.r, s.b)), s.b));
    t.paw = sl_to_linear(float3(s.r, s.g, min(s.b / BT_LOW, 1.05 * min(s.r, s.g))) / BT_FUR);
    t.pale = sl_to_linear(saturate(s * float3(1.0 / BT_LOW, 1.0 / BT_LOW, 1.0)));
    t.eye = sl_to_linear(saturate(float3(s.g, s.r / BT_LOW, s.b)));
    return t;
}

float bt_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// ---- light --------------------------------------------------------------------------------------------------------

struct BtView
{
    float3 n, v;
    float nv, key, nh, rim;
};

BtView bt_view(uint2 px, float sceneD)
{
    BtView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    w.nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    float outline = sl_outline(px, sceneD, w.n);
    w.rim = smoothstep(0.66, 0.88, 1.0 - w.nv) * outline * sl_back_light(w.n) * BATTLETAIL_LIGHT;
    return w;
}

// Soft key light from the upper left, the blue of the lobby in the shadow.
float3 bt_key(BtView w, float3 shadow, float3 lit)
{
    return lerp(float3(1.0, 1.0, 1.0), lerp(shadow, lit, smoothstep(-0.55, 0.75, w.key)), BATTLETAIL_LIGHT);
}

// Epic's tone curve makes colours richer than the texture.
float3 bt_rich(float3 c, float amount)
{
    return max(lerp(dot(c, float3(0.2126, 0.7152, 0.0722)).xxx, c, amount), 0.0);
}

// ---- materials ----------------------------------------------------------------------------------------------------

float3 bt_fur(float3 base, BtView w)
{
    float3 c = base * bt_key(w, float3(0.46, 0.40, 0.78), float3(1.38, 1.22, 1.62));
    float edge = bt_power(1.0 - w.nv, 3.0) * BATTLETAIL_FUZZ;
    c += edge * float3(0.010, 0.010, 0.020);
    return c + 0.60 * w.rim * float3(0.95, 0.97, 1.0);
}

// `ClothFuzz`: base * 0.45 * (1 + 10 * saturate(texture * (1 - nv)^2 * 0.3)); 0.62 is the mean of its texture.
float3 bt_paw(float3 base, BtView w)
{
    float turned = (1.0 - w.nv) * (1.0 - w.nv);
    float f = 1.0 + 10.0 * saturate(0.62 * 0.3 * turned) * BATTLETAIL_FUZZ;
    float3 c = 0.97 * base * f * bt_key(w, float3(0.55, 0.54, 0.80), float3(1.35, 1.27, 1.40));
    return c + 0.45 * w.rim * float3(0.95, 0.97, 1.0);
}

// `Skin`: base * (0.8, 0.76, 0.765) * 0.75 * (1 + 0.96 * (1 - (1 - nv)^2)), lifted by the light under the surface
float3 bt_skin(float3 base, BtView w)
{
    float turned = (1.0 - w.nv) * (1.0 - w.nv);
    float3 c = base * float3(0.80, 0.76, 0.765) * 0.75 * (1.0 + 0.96 * (1.0 - turned));
    c *= bt_key(w, float3(0.62, 0.56, 0.72), float3(1.62, 1.50, 1.70));
    c += 0.02 * pow(w.nh, 20.0) * BATTLETAIL_LIGHT;
    return c + 0.35 * w.rim * float3(0.95, 0.97, 1.0);
}

float3 bt_pale(float3 base, BtView w)
{
    float3 c = base * bt_key(w, float3(0.75, 0.74, 0.88), float3(1.45, 1.38, 1.36));
    return c + 0.35 * w.rim * float3(0.95, 0.97, 1.0);
}

// MI_eyes: painted, glossy, with a light in it that shines by itself (that one is in the texture)
float3 bt_eye(float3 base, BtView w)
{
    float3 c = base * bt_key(w, float3(0.66, 0.64, 0.82), float3(0.93, 0.87, 1.06)) * BATTLETAIL_EYES;
    return c + (0.02 * pow(w.nh, 12.0) + 0.10 * pow(w.nh, 220.0)) * BATTLETAIL_LIGHT;
}

// `Silk`: black where it turns away; its shine goes from 0.6 to nothing
float3 bt_silk(float3 base, BtView w)
{
    float turned = (1.0 - w.nv) * (1.0 - w.nv);
    float3 c = lerp(base, float3(0.0, 0.0, 0.0), 0.7 * turned) * bt_key(w, float3(0.42, 0.28, 0.52), float3(1.05, 0.72, 1.05));
    c += (0.012 * pow(w.nh, 8.0) + 0.03 * pow(w.nh, 40.0)) * BATTLETAIL_LIGHT;
    return c + 0.60 * w.rim * float3(1.0, 0.95, 0.97);
}

float3 bt_metal(float3 base, BtView w)
{
    float s = lerp(0.7, 0.22 + 0.95 * sl_studio(reflect(-w.v, w.n)), BATTLETAIL_LIGHT);
    return saturate(base) * s * float3(0.94, 1.0, 1.02) + 0.3 * w.rim;
}

// Everything that shares a texture, step by step: D3DCompile is unreliable with calls inside calls.
float3 bt_creature(float3 stored, BtView w)
{
    BtTexel t = bt_decode(stored);
    float3 c = bt_fur(t.fur, w);
    float3 skin = bt_skin(t.skin, w);
    c = lerp(c, skin, t.isSkin);
    float3 paw = bt_paw(t.paw, w);
    c = lerp(c, paw, t.isPaw);
    float3 pale = bt_pale(t.pale, w);
    c = lerp(c, pale, t.isPale);
    float3 eye = bt_eye(t.eye, w);
    return lerp(c, eye, t.isEye);
}

// ---- output -------------------------------------------------------------------------------------------------------

// What leaves this pass runs through a tone curve once more. This undoes it, so the colours above are those on the screen.
void bt_write(uint2 px, float3 color)
{
    float3 c = -log(1.0 - clamp(color, 0.0, 0.95)) / 0.8;
    HdrColorOut[px] = float4(c * (BATTLETAIL_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
