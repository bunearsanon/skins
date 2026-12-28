// Fortnite's Character_ScareyBeary (Raven Team Leader) for VODKA's custom materials (cs_5_1, `replace_uber`).
// Included by rtl_{face,body,armour,hood}.hlsl. The style is the profile's `rim_power` in shader.toml: 1 Raven, 2 Cuddly.
// Cloth, silk and metal follow the compiled shaders of her materials; only the light on them is ours.
#ifndef RAVEN_TEAM_LEADER
#define RAVEN_TEAM_LEADER
#include "smooth_light.hlsli"
#include "raven_team_leader_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Values are sRGB-coded, v is the largest channel.
// v <= PLAIN: a plain colour, stored GAIN_<piece>_<style> times as bright as it is. Above: the colour at full brightness,
// glowing the more the higher v is.
// The hood never glows. There v <= CLOTH is hood and scarf, and from FUR on it is the ears.
static const float RL_PLAIN = 0.78;
static const float RL_CLOTH = 0.60;
static const float RL_FUR = 0.68;
static const float RL_GAIN_BODY_RAVEN = 1.45;
static const float RL_GAIN_BODY_CUDDLY = 1.0;
static const float RL_GAIN_ARMOUR_RAVEN = 1.15;
static const float RL_GAIN_ARMOUR_CUDDLY = 1.0;
static const float RL_GAIN_HOOD_RAVEN = 1.5;
static const float RL_GAIN_HOOD_CUDDLY = 1.0;

bool rl_cuddly()
{
    return cm_profile().rim_power > 1.5;
}

float3 rl_stored(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return sl_to_stored(cm_base_color(px));
#else
    return sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
#endif
}

float rl_top(float3 c)
{
    return max(max(c.r, c.g), max(c.b, 1e-4));
}

// Linear colour of a texel whose plain range ends at `plain`; full brightness above it.
float3 rl_colour(float3 stored, float plain, float gain)
{
    float v = rl_top(stored);
    float level = lerp(saturate(v / plain) / gain, 1.0, smoothstep(plain + 0.01, plain + 0.05, v));
    return sl_to_linear(stored / v * level);
}

float rl_glow(float3 stored)
{
    return smoothstep(RL_PLAIN + 0.03, 0.97, rl_top(stored));
}

float rl_vivid(float3 c)
{
    float most = rl_top(c);
    return saturate((most - min(c.r, min(c.g, c.b))) / most);
}

// ---- light --------------------------------------------------------------------------------------------------------

struct RlView
{
    float3 n, v;
    float nv, key, outline, back; // back: how much the lights from behind reach this side of the outline
};

RlView rl_view(uint2 px, float sceneD)
{
    RlView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    w.outline = sl_outline(px, sceneD, w.n);
    w.back = sl_back_light(w.n);
    return w;
}

// The hard white line of the lobby.
float3 rl_rim(RlView w)
{
    return smoothstep(0.58, 0.76, 1.0 - w.nv) * w.outline * w.back * RTL_LIGHT * float3(0.92, 0.96, 1.0);
}

// A soft key light from the upper left with bluish shadow, and a highlight of the given strength.
float3 rl_matte(RlView w, float3 colour, float gloss)
{
    float light = smoothstep(-0.55, 0.75, w.key);
    float3 c = colour * lerp(float3(0.42, 0.46, 0.60), 1.18, light);
    float nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    c += gloss * (0.05 * pow(nh, 12.0) + 0.16 * pow(nh, 60.0));
    return lerp(colour, c, RTL_LIGHT);
}

// ClothFuzz: the cloth is dark where it faces the viewer and lights up where it turns away.
// `tint` is ClothFuzzTint * Cloth_BaseColorIntensity, 0.355 the mean of the fuzz texture.
float3 rl_fuzz(RlView w, float3 colour, float tint, float exponent, float blend)
{
    float f = max(1.0 - w.nv, 1e-4);
    return saturate(colour * tint * (10.0 * saturate(0.355 * blend * pow(f, exponent)) + 1.0));
}

// Silk: a colour of its own along the edges.
float3 rl_silk(RlView w, float3 colour, float brightness, float3 edge, float exponent)
{
    return saturate(lerp(colour * brightness, edge, pow(max(1.0 - w.nv, 1e-4), exponent)));
}

// Fortnite's metal ramp over N.V, fitted (0.04 off at most): dark where it faces the viewer, brightest at 55 degrees.
float rl_metal_ramp(float nv)
{
    float past = max(nv - 0.58, 0.0);
    return 1.0 + 1.767 * (0.34 * smoothstep(0.0, 0.58, nv) - 4.76 * past * past);
}

float3 rl_metal(RlView w, float3 colour, float mirror)
{
    float ramp = max(rl_metal_ramp(w.nv), 0.0);
    float studio = sl_studio(reflect(-w.v, w.n));
    float soft = 0.28 + 0.62 * smoothstep(-0.5, 0.9, w.key);
    float3 c = colour * lerp(soft * lerp(1.0, ramp, 0.45), (0.14 * soft + 0.72 * studio) * lerp(1.0, ramp, 0.7), mirror);
    c += lerp(colour, 1.0, 0.5) * 0.55 * mirror * pow(saturate(studio - 0.62), 1.4);
    return lerp(colour, c, RTL_LIGHT);
}

// Emissive of the body: strongest where it faces the viewer (exponent 1.678, strength 1.784).
float3 rl_lit(RlView w, float3 lit, float3 colour, float glow)
{
    float3 light = (colour + 0.10) * (0.60 + 0.80 * pow(max(w.nv, 1e-4), 1.678)) * RTL_GLOW;
    return lerp(lit, light, smoothstep(0.0, 0.3, glow));
}

void rl_write(uint2 px, float3 color, bool cuddly)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, cuddly ? RTL_SATURATION_CUDDLY : RTL_SATURATION_RAVEN), 0.0);
    HdrColorOut[px] = float4(color * (RTL_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
