// Fortnite's Character_ChillCat (Meow Skulls) for VODKA's custom materials (cs_5_1, `replace_uber`). Included by ms_*.hlsl.
// The style is the profile's `rim_power` in shader.toml: 1 Meow Skulls, 2 Cloud Nine, 3 Celestial, 4 Spectral, 5 Aurelian.
// Colours and formulas of 3 to 5 follow the compiled shaders of M_ChillCat_SL; the light on them is ours.
#ifndef MEOW_SKULLS
#define MEOW_SKULLS
#include "smooth_light.hlsli"
#include "meow_skulls_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Meow Skulls and Cloud Nine use clean sRGB diffuse textures plus real linear UNORM material maps (`*_mat_dtex.txt`:
// R=metalness, G=roughness, B=cavity), read via `cm_metalness(px)` / `cm_roughness(px)` from GBuffer1.r + GBuffer2.rgb.
// Super Levels, by layer of the material:
//   first     red FIRST..1: triangle wires; green 0.1..0.7: mean of the drifting colours over FIELD; blue 0.1..0.7: relief / 1.4
//   second    blue 0.55..1: brightness of the plain texture; green 0..0.3 wires; red 0..0.3 drifting colours
//   third     only green, 0.55..1: cavities
//   fur       a colour, FUR times as bright
static const float MS_FIRST = 0.60;
static const float MS_FIELD = 0.30;
static const float MS_FUR = 0.50;

uint ms_style()
{
    return clamp(uint(cm_profile().rim_power + 0.5), 1u, 5u);
}

float3 ms_stored(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return sl_to_stored(cm_base_color(px));
#else
    return sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
#endif
}

float ms_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// ---- light --------------------------------------------------------------------------------------------------------

struct MsView
{
    float3 n, v;
    float nv, f, key, edge, studio, shine; // f: 1 - N.V; edge: the line of the lobby; shine: highlight of the key light
};

MsView ms_view(uint2 px, float sceneD)
{
    MsView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.f = max(1.0 - w.nv, 1e-4);
    w.key = dot(w.n, normalize(SL_KEY));
    float outline = sl_outline(px, sceneD, w.n);
    w.edge = smoothstep(0.55, 0.80, w.f) * outline * sl_back_light(w.n) * MEOW_LIGHT;
    w.studio = sl_studio(reflect(-w.v, w.n));
    float nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    w.shine = pow(max(nh, 1e-4), 30.0) * MEOW_LIGHT;
    return w;
}

// Soft key light from the upper left with bluish shadow.
float3 ms_matte(MsView w, float3 colour)
{
    float light = smoothstep(-0.60, 0.80, w.key);
    return colour * lerp(1.0, lerp(float3(0.34, 0.40, 0.56), 1.12, light), MEOW_LIGHT);
}

// The fuzz of Fortnite's cloth: colour * intensity * (10 * saturate(mask * F^exponent * blend) + 1)
float3 ms_fuzz(MsView w, float3 colour, float exponent, float blend, float intensity)
{
    float fuzz = 10.0 * saturate(0.45 * blend * ms_power(w.f, exponent)) + 1.0;
    return colour * (fuzz * intensity);
}

float3 ms_metal(MsView w, float3 colour, float mirror)
{
    float soft = 0.30 + 0.70 * smoothstep(-0.5, 0.9, w.key);
    float3 c = colour * lerp(soft, 0.22 * soft + 0.95 * w.studio, mirror);
    return lerp(colour, c + 0.35 * w.shine * mirror * lerp(colour, 1.0, 0.3), MEOW_LIGHT);
}

float3 ms_tone(float3 x)
{
    x *= 0.6;
    return saturate((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14));
}

// For light brighter than white: Fortnite's tone curve, then the way back through the one that follows this pass.
float3 ms_bright(float3 c)
{
    float3 shown = ms_tone(max(c, 0.0));
    return -log(1.0 - min(shown, 0.95)) / 0.8 / MEOW_BRIGHTNESS;
}

void ms_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, MEOW_SATURATION), 0.0);
    HdrColorOut[px] = float4(color * (MEOW_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

// White cloth in full light before the tone curve
static const float MS_EXPOSURE = 1.55;

// ---- Meow Skulls, Cloud Nine, and the fur of all styles --------------------------------------------------------------

float3 ms_fur(MsView w, float3 colour)
{
    float3 c = ms_matte(w, ms_fuzz(w, colour, 3.0, 0.4, 0.95));
    return ms_bright((c + w.edge * 0.30 * lerp(1.0, colour, 0.4)) * MS_EXPOSURE);
}

float3 ms_cloth(uint2 px, MsView w, float3 stored, float fuzz)
{
    float3 colour = sl_to_linear(stored);
#ifdef CM_HAS_MATERIAL
    float metal = smoothstep(0.30, 0.65, cm_metalness(px));
    float mirror = lerp(0.45, 0.85, 1.0 - cm_roughness(px));
#else
    float metal = 0.0;
    float mirror = 0.65;
#endif
    float3 soft = ms_fuzz(w, colour, 3.0, 0.4 * fuzz, 0.95);
    float3 cloth = ms_matte(w, soft) + float3(0.012, 0.013, 0.020) * ((0.3 + w.studio) * MEOW_LIGHT) + w.edge * 0.18;
    float3 steel = ms_metal(w, colour, mirror) * 1.25 + w.edge * 0.45;
    return ms_bright(lerp(cloth, steel, metal) * MS_EXPOSURE);
}

// ---- Super Levels ---------------------------------------------------------------------------------------------------

struct MsTexel
{
    float first, second, third, fur; // shares, sum 1
    float wire, field, shade, light;
    float3 colour; // of the fur
};

MsTexel ms_texel(float3 s)
{
    MsTexel t;
    // No fur is violet: that is a texel halfway between cloth and fur.
    t.first = max(smoothstep(0.48, 0.56, s.r), smoothstep(0.03, 0.10, min(s.r, s.b) - s.g) * step(s.b - s.r, 0.10));
    float rest = 1.0 - t.first;
    t.second = smoothstep(0.10, 0.22, s.b - max(s.r, s.g)) * rest;
    t.third = smoothstep(0.10, 0.25, s.g - max(s.r, s.b)) * rest;
    t.fur = saturate(rest - t.second - t.third);
    float one = step(0.5, t.first);
    t.wire = lerp(saturate(s.g / 0.30), saturate((s.r - MS_FIRST) / (1.0 - MS_FIRST)), one);
    t.field = lerp(saturate(s.r / 0.30), saturate((s.g - 0.10) / 0.60), one) * MS_FIELD;
    t.shade = lerp(1.0, saturate((s.b - 0.10) / 0.60) * 1.4, one);
    float level = lerp(saturate((s.b - 0.55) / 0.45), saturate((s.g - 0.55) / 0.45), step(t.second, t.third));
    t.light = level;
    t.colour = sl_to_linear(saturate(s / MS_FUR));
    return t;
}

// UE's HueShift: turn a colour about the grey axis.
float3 ms_hue(float3 c, float turn)
{
    float3 k = 0.57735;
    float s = sin(turn), o = cos(turn);
    return c * o + cross(k, c) * s + k * (dot(k, c) * (1.0 - o));
}

// 1 - (1 - mean of T_Lackluster_Phased)^10. Fortnite moves that picture over the body; without UVs only its value is known here, so
// it swells and fades in place at about the same pace.
float ms_drift(float field)
{
    float when = CameraPosAndTime.w * MEOW_SPEED;
    float wave = 1.0 + 0.9 * sin(0.7 * when + 21.0 * field + 4.0);
    return 1.0 - ms_power(1.0 - saturate(field * wave), 10.0);
}

// The black, blue or golden cloth
float3 ms_first(MsView w, MsTexel t, uint style, out float3 shine)
{
    shine = 0.0;
    float hue = ms_drift(t.field * (style == 4u ? 1.6 : 1.0));
    float3 haze = t.field * 0.12 * lerp(float3(0.9, 0.3, 0.5), float3(0.2, 0.4, 1.2), hue);
    float3 c = 0.0;
    if (style == 3u)
    {
        float glow = 2.0 * t.wire * MEOW_WIRES * ms_power(w.f, 1.5) + 1.5 * MEOW_EDGES * w.f * w.f;
        c = ms_metal(w, 0.04 * t.shade, 0.7) * 1.3 + 0.03 * w.studio * w.studio * MEOW_LIGHT;
        shine = ms_hue(float3(0.2047, 0.0513, 0.5469), -1.885 * hue) * glow + haze;
        c += shine;
    }
    else if (style == 4u)
    {
        float glow = 3.0 * t.wire * MEOW_WIRES * max(w.f, 0.30) + MEOW_EDGES * w.f; // the swirls of its normal map tilt it everywhere
        float3 blue = float3(0.0141, 0.1023, 0.2344) * t.shade;
        c = ms_metal(w, blue, 0.85) * 1.3 + blue * (2.2 * w.studio * w.studio * MEOW_LIGHT);
        shine = ms_hue(float3(0.0, 0.228, 0.703), 0.754 * hue) * glow + haze;
        c += shine;
        c += 0.2 * w.f * float3(0.45, 0.6, 0.9);
    }
    else
    {
        float glow = 2.0 * t.wire * MEOW_WIRES * w.f + MEOW_EDGES * w.f * w.f * w.f;
        float3 gold = float3(1.0, 0.6748, 0.2081) * (t.shade * t.shade);
        c = ms_metal(w, gold, 0.65) * float3(1.35, 1.18, 1.25) + float3(1.0, 0.72, 0.45) * (0.75 * t.shade * w.studio * w.studio * MEOW_LIGHT);
        shine = ms_hue(float3(0.399, 0.0665, 0.8125) * 0.3, 1.885 * hue) * glow + haze;
        c += shine;
    }
    return c;
}

// Straps, cans, fish bones, stripes of the sleeves
float3 ms_second(MsView w, MsTexel t, uint style, out float3 shine)
{
    shine = 0.0;
    float level = sl_to_linear(t.light.xxx).x;
    float3 c = 0.0;
    if (style == 3u)
    {
        c = ms_metal(w, lerp(0.18, saturate(0.5 * level), 0.5), 0.7) * 1.2;
        shine = float3(0.2047, 0.0513, 0.5469) * ms_power(w.f, 5.0) * MEOW_EDGES;
        c += shine;
    }
    else if (style == 4u)
    {
        c = ms_metal(w, lerp(0.9, level, 0.5), 0.6);
    }
    else
    {
        float hue = ms_drift(t.field);
        float glow = 2.0 * t.wire * MEOW_WIRES * w.f + MEOW_EDGES * w.f * w.f * w.f;
        c = ms_metal(w, 0.04 * (0.4 + level), 0.6) * 1.2;
        shine = ms_hue(float3(0.4017, 0.0752, 0.6563), 1.885 * hue) * glow + t.field * 0.05;
        c += shine;
    }
    return c;
}

// The print on the shirt, the tag on the belt, in Aurelian the earring
float3 ms_third(MsView w, float cavity, uint style, out float3 shine)
{
    shine = 0.0;
    float3 c = 0.0;
    if (style == 3u)
    {
        float3 light = 5.0 * float3(0.1499, 0.2972, 0.7604);
        shine = light * (1.0 - ms_power(w.f, 0.25)) * cavity * MEOW_PRINT;
        c = ms_matte(w, float3(0.1499, 0.2972, 0.7604)) + shine;
    }
    else if (style == 4u)
    {
        shine = 3.0 * float3(0.934, 0.0, 1.0) * MEOW_PRINT;
        c = ms_metal(w, 1.0, 0.5) * 0.4 + shine;
    }
    else
    {
        float3 light = lerp(float3(0.548, 0.236, 1.0), float3(0.464, 0.0156, 1.0), cavity);
        shine = (5.0 * light + 1.2) * ((1.0 - ms_power(w.f, 0.5)) * MEOW_PRINT);
        c = ms_matte(w, light) + shine;
    }
    return c;
}

float3 ms_levels(uint2 px, MsView w, float3 stored, uint style)
{
    MsTexel t = ms_texel(stored);
    float3 shine[3];
    float3 first = ms_first(w, t, style, shine[0]);
    float3 second = ms_second(w, t, style, shine[1]);
    float3 third = ms_third(w, t.light, style, shine[2]);
    float3 sum = t.first * first + t.second * second + t.third * third + w.edge * 0.10 * (1.0 - t.fur);
    float3 glow = ms_bright(sum);
    float3 fur = ms_fur(w, t.colour);
    cm_mark_added_glow(px, t.first * shine[0] + t.second * shine[1] + t.third * shine[2], sum + t.fur * fur);
    return glow + t.fur * fur;
}

#endif
