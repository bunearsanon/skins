// Fortnite's Character_SunShine (Sunspot) as custom materials (cs_5_1, `replace_uber`). Included by sunspot_*.hlsl.
// The style is the profile's `rim_power` in shader.toml: 1 Sunspot, 2 Cold Fusion.
// Glow, ice, cloth, silk and film follow the compiled shaders of his materials; only the light on them is ours.
#ifndef SUNSPOT
#define SUNSPOT
#include "smooth_light.hlsli"
#include "sunspot_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// How fast the glow falls off with N.V away from the face: 1.6 on the spikes. The body sets its own for the fingers.
#ifndef SP_GLOW_FALLOFF
#define SP_GLOW_FALLOFF 1.6
#endif

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Blue up to PLAIN: a plain colour, stored as PLAIN * srgb ^ CURVE, which leaves the dark ones enough steps.
// Blue from FACE on: red and green are numbers of their own. Sunspot: red and green of the glow, FACE marks face and neck,
// 1 spikes and fingers. Cold Fusion: red and green of the ice.
static const float SP_PLAIN = 0.72;
static const float SP_CURVE = 0.70;
static const float SP_FACE = 0.87;

struct SpTexel
{
    float3 colour; // linear
    float2 numbers; // linear
    float special, face;
    float metal, rough;
};

SpTexel sp_texel(uint2 px)
{
    SpTexel t;
#ifdef CM_HAS_MATERIAL
    float3 stored = sl_to_stored(cm_base_color(px));
    t.metal = smoothstep(0.35, 0.65, cm_metalness(px));
    t.rough = cm_roughness(px);
#else
    float3 stored = sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
    t.metal = 0.0;
    t.rough = 0.7;
#endif
    t.special = smoothstep(0.76, 0.84, stored.b);
    t.face = 1.0 - step(0.935, stored.b);
    t.colour = sl_to_linear(pow(max(saturate(stored / SP_PLAIN), 1e-4), 1.0 / SP_CURVE));
    t.numbers = sl_to_linear(stored).rg;
    return t;
}

bool sp_cold()
{
    return cm_profile().rim_power > 1.5;
}

float sp_top(float3 c)
{
    return max(max(c.r, c.g), max(c.b, 1e-4));
}

float sp_vivid(float3 c)
{
    float most = sp_top(c);
    return saturate((most - min(c.r, min(c.g, c.b))) / most);
}

// ---- light --------------------------------------------------------------------------------------------------------

struct SpView
{
    float3 n, v;
    float nv, key, edge; // edge: how much the lights from behind draw the outline here
};

SpView sp_view(uint2 px, float sceneD)
{
    SpView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    float outline = sl_outline(px, sceneD, w.n);
    w.edge = smoothstep(0.58, 0.76, 1.0 - w.nv) * outline * sl_back_light(w.n) * SUNSPOT_LIGHT;
    return w;
}

float sp_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// A soft key light from the upper left with bluish shadow, and a highlight of the given strength.
float3 sp_matte(SpView w, float3 colour, float gloss)
{
    float light = smoothstep(-0.55, 0.75, w.key);
    float3 c = colour * lerp(float3(0.42, 0.45, 0.56), 1.18, light);
    float nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    c += gloss * (0.05 * pow(nh, 12.0) + 0.16 * pow(nh, 60.0));
    return lerp(colour, c, SUNSPOT_LIGHT);
}

// ClothFuzz: exponent 3, Cloth_BaseColorIntensity 0.9; 0.62 is the mean of the fuzz texture.
float3 sp_fuzz(SpView w, float3 colour)
{
    return saturate(colour * 0.9 * (10.0 * saturate(0.62 * sp_power(1.0 - w.nv, 3.0)) + 1.0));
}

// Silk: three times as bright face on, nearly black red (SilkEdgeTint) where it turns away.
float3 sp_silk(SpView w, float3 colour)
{
    return saturate(lerp(colour * 3.0, float3(0.0573, 0.0011, 0.0029), sp_power(1.0 - w.nv, 3.0)));
}

// Thin film: its texture is one grey bump over the view angle, brightest at 55 degrees.
float sp_film(SpView w)
{
    float f = 1.0 - w.nv;
    float d = (f - 0.58) / (f < 0.58 ? 0.30 : 0.42);
    return f * saturate(1.0 - d * d);
}

float3 sp_saturate(float3 c, bool cold)
{
    return max(lerp(dot(c, float3(0.2126, 0.7152, 0.0722)), c, cold ? SUNSPOT_SATURATION_COLD : SUNSPOT_SATURATION_SUN), 0.0);
}

float3 sp_tone(float3 x)
{
    x *= 0.6;
    return saturate((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14));
}

// What leaves this pass runs through a tone curve once more. This undoes it, so that bright colours keep their hue.
float3 sp_undo_tone(float3 c)
{
    return -log(1.0 - min(c, 0.95)) / 0.8 / SUNSPOT_BRIGHTNESS;
}

// Sunspot's emissive: ten times the texture, falling off with N.V (exponent 1 for the face, SP_GLOW_FALLOFF elsewhere). The tone curve
// makes the middle yellow and leaves the edges orange and red.
float3 sp_glow(SpView w, SpTexel t)
{
    float3 e = float3(t.numbers.r, 1.25 * t.numbers.g, 0.2 * t.numbers.g);
    float3 c = e * (10.0 * SUNSPOT_GLOW * sp_power(w.nv, t.face > 0.5 ? 1.0 : SP_GLOW_FALLOFF));
    return sp_undo_tone(sp_tone(c + e * 0.35));
}

// Cold Fusion's ice, the material's gem: light scattered inside (GemGlow) over the painted cracks, more of it towards the
// edges. In the lobby it is bright enough for the tone curve to turn GemGlow's blue into cyan.
float3 sp_ice(SpView w, SpTexel t, float deepness, float3 tint)
{
    float g = sl_to_stored(t.numbers.ggg).g;
    float3 colour = float3(t.numbers, sl_to_linear((g + 0.35 * (1.0 - g)).xxx).b);
    float held = clamp(saturate(sp_power(1.0 - w.nv, 0.6)), 0.2, 0.8);
    float inside = (sp_power(saturate(w.key), 3.0) + 2.8) * held * held;
    float3 c = colour * (1.0 - deepness) * 1.6 + tint * ((0.55 + 1.3 * g + 1.1 * inside) * SUNSPOT_ICE);
    float nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    c += (0.25 * pow(nh, 8.0) + 1.5 * pow(nh, 40.0) + 1.2 * w.edge) * SUNSPOT_LIGHT;
    return sp_undo_tone(sp_tone(c));
}

// Clothes: jacket, sweater, gloves and shoes tell themselves apart by colour.
// `sheen` is how much of the jacket's silk and film they have.
float3 sp_clothes(SpView w, float3 colour, bool cold, float sheen, float metal, float rough)
{
    float most = sp_top(colour), vivid = sp_vivid(colour);
    float dark = 1.0 - smoothstep(0.07, 0.17, most);
    float dyed = smoothstep(0.45, 0.75, vivid) * (1.0 - dark);
    float wool = (1.0 - dyed) * (1.0 - dark);
    float3 c = lerp(colour, sp_fuzz(w, colour), 0.6 * wool);
    if (cold)
    {
        c = lerp(c, sp_silk(w, colour), 0.30 * dyed * sheen);
    }
    c *= lerp(1.0, 1.55, wool) * lerp(1.0, cold ? float3(1.35, 1.35, 1.35) : float3(1.5, 1.22, 1.8), dyed) * lerp(1.0, 0.8, dark); // the lobby's light, read off the videos
    float gloss = lerp(0.25 + 0.55 * dyed + 0.45 * dark, saturate(1.15 - rough), 0.45);
    c = sp_matte(w, c, gloss);
    float studio = lerp(0.7, sl_studio(reflect(-w.v, w.n)), SUNSPOT_LIGHT);
    float3 metalCol = colour * (0.35 + 1.05 * studio * lerp(0.65, 1.05, 1.0 - rough));
    c = lerp(c, metalCol, metal);
    c += dyed * sheen * 0.30 * sp_film(w) * sp_top(colour) * SUNSPOT_LIGHT;
    c += w.edge * lerp(0.55, 0.12, dark) * float3(0.92, 0.96, 1.0);
    return sp_saturate(c, cold);
}

void sp_write(uint2 px, float3 color)
{
    HdrColorOut[px] = float4(max(color, 0.0) * (SUNSPOT_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

// Everything that is worn, and the head.
void sp_outfit(uint2 px, float sceneD, float sheen)
{
    bool cold = sp_cold();
    SpTexel t = sp_texel(px);
    SpView w = sp_view(px, sceneD);
    float3 c = sp_clothes(w, t.colour, cold, sheen, t.metal, t.rough);
    if (cold)
    {
        c = lerp(c, sp_ice(w, t, 0.3, float3(0.09, 0.58, 1.0)), t.special);
    }
    else if (t.special > 0.5)
    {
        c = sp_glow(w, t);
        cm_mark_glow(px, 1.0);
    }
    sp_write(px, c);
}

#endif
