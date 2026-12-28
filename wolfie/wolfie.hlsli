// Fortnite's Character_GlamClaws ("Wolfie") as custom materials (cs_5_1, `replace_uber`). Included by wolfie_*.hlsl.
// Fuzz, hair, metal ramp and glass follow the compiled shaders of MI_GlamClaws_Body, _Head, _FaceAcc and _Glass, with the
// values of those instances; only the light on them is ours.
#ifndef WOLFIE
#define WOLFIE
#include "smooth_light.hlsli"
#include "wolfie_settings.hlsli"

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Green up to PLAIN: a colour, stored as PLAIN * srgb ^ CURVE, which leaves the dark ones enough steps.
// Green from METAL to 1: metal, and how bright it is painted. Red is the same; blue is the same on silver and GOLD_BLUE on gold.
// So a texel between metal and leather reads as grey or yellow, not as some other paint.
static const float WF_PLAIN = 0.72;
static const float WF_CURVE = 0.70;
static const float WF_METAL = 0.82;
static const float WF_GOLD_BLUE = 0.25;
// How much of the colour a full metal value takes away from fur and hair; prepare.py paints it in.
static const float WF_DULL = 0.55;

float wf_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// Read this first, before the camera is solved: fetched after it, Proton's D3DCompile can return black.
float3 wf_texel(uint2 px)
{
    return sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
}

float wf_special(float3 stored)
{
    return smoothstep(0.76, 0.80, stored.g);
}

float3 wf_colour(float3 stored)
{
    return sl_to_linear(pow(max(saturate(stored / WF_PLAIN), 1e-4), 1.0 / WF_CURVE));
}

// ---- light --------------------------------------------------------------------------------------------------------

struct WfView
{
    float3 n, v;
    float nv, key, nh, edge; // edge: how much the lights from behind draw the outline here
};

// `sl_outline` with the step it wants as a number: on the face the cheek behind the muzzle is no background.
#ifndef WF_BEHIND
#define WF_BEHIND 0.03
#endif
float wf_outline(uint2 px, float sceneD, float3 n)
{
    float z = cm_linearize_depth(sceneD);
    float2 way = float2(n.x, -n.y) / max(length(n.xy), 1e-3) * clamp(0.8 * sl_pixels_per_cm(z), 1.0, 20.0);
    int2 to = clamp(int2(round(float2(px) + way)), int2(0, 0), int2(RenderWidth - 1u, RenderHeight - 1u));
    float d = SceneDepth.Load(int3(to, 0));
    return !cm_is_geometry_depth(d) || cm_linearize_depth(d) > z + WF_BEHIND ? 1.0 : 0.0;
}

WfView wf_view(uint2 px, float sceneD)
{
    WfView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    w.nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    float outline = wf_outline(px, sceneD, w.n);
    w.edge = smoothstep(0.58, 0.76, 1.0 - w.nv) * outline * sl_back_light(w.n) * WOLFIE_LIGHT;
    return w;
}

// Soft key light from the upper left, the blue of the lobby in the shadow.
float3 wf_key(WfView w)
{
    float3 lit = lerp(float3(0.50, 0.53, 0.62), float3(1.22, 1.21, 1.20), smoothstep(-0.55, 0.75, w.key));
    return lerp(float3(1.0, 1.0, 1.0), lit, WOLFIE_LIGHT);
}

// ---- materials ----------------------------------------------------------------------------------------------------

// Fur, cloth, hair. ClothFuzz adds 10 * 1.5 * 0.71 (mean of its texture) * f^3 times the mask, which is 0.42 on fur, 0.31 on
// socks and 0.16 on denim and shirt; the hair adds 0.6 * 5 * f^3.5, half of the fur's. `fuzz` is that mask.
float3 wf_soft(WfView w, float3 colour, float fuzz)
{
    float f = 1.0 - w.nv;
    float3 lifted = saturate(colour * 0.9 * (1.0 + 10.0 * saturate(1.5 * 0.71 * wf_power(f, 3.0))));
    float3 c = lerp(colour, lifted, fuzz * WOLFIE_FUZZ);
    return c * wf_key(w);
}

// The kinds of cloth tell themselves apart by colour: denim is the only saturated blue, the fur is grey.
float wf_fuzz(float3 colour)
{
    return lerp(0.42, 0.16, smoothstep(0.25, 0.60, 1.0 - colour.r / max(colour.b, 1e-3)));
}

float3 wf_finish(WfView w, float3 c, float3 colour, float gloss)
{
    c += gloss * (0.030 * pow(w.nh, 10.0) + 0.045 * pow(w.nh, 40.0)) * WOLFIE_LIGHT;
    float top = max(colour.r, max(colour.g, colour.b));
    return c + w.edge * lerp(0.25, 0.75, smoothstep(0.02, 0.35, top)) * float3(0.93, 0.97, 1.0);
}

// FN_Character_Atlas, first row, green: the ramp over the view angle that Fortnite calls metal LUT.
float wf_ramp(WfView w)
{
    static const float RAMP[16] = { 0.05, 0.15, 0.66, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.29, 0.034, 0.004, 0.010, 0.36, 1.0, 1.0 };
    float x = w.nv * 15.0;
    uint i = min(uint(x), 14u);
    return lerp(RAMP[i], RAMP[i + 1u], x - float(i));
}

float3 wf_metal(WfView w, float3 stored)
{
    float level = lerp(0.12, 0.80, saturate((stored.g - WF_METAL) / (1.0 - WF_METAL)));
    float gold = 1.0 - smoothstep(0.40, 0.70, stored.b);
    float studio = lerp(0.7, sl_studio(reflect(-w.v, w.n)), WOLFIE_LIGHT);
    float3 tint = lerp(float3(0.97, 0.99, 1.03), float3(1.0, 0.68, 0.20), gold);
    return level * tint * lerp(0.35, 1.0, wf_ramp(w)) * (0.40 + 1.25 * studio) + 0.6 * w.edge * tint;
}

// Black leather, specular 0.72 and roughness 0.47. At half strength: the black sock and the nose are as dark and shine along.
float3 wf_leather(WfView w, float3 colour)
{
    float dark = 1.0 - smoothstep(0.010, 0.024, max(colour.r, max(colour.g, colour.b)));
    return dark * (0.015 * pow(w.nh, 8.0) + 0.045 * pow(w.nh, 36.0)) * WOLFIE_LIGHT;
}

// Everything but the lenses. `fuzz` 1, on hair 0.5.
float3 wf_all(WfView w, float3 stored, float gloss, float fuzz)
{
    float3 colour = min(1.18 * pow(max(wf_colour(stored), 1e-5), WOLFIE_CONTRAST), 0.9);
    float3 c = wf_finish(w, wf_soft(w, colour, fuzz * wf_fuzz(colour)), colour, gloss) + wf_leather(w, colour);
    return lerp(c, wf_metal(w, stored), wf_special(stored));
}

// T_ThornedEden_Body_ThinFilm_color, linear
float wf_film(WfView w)
{
    static const float FILM[17] = { 0.02, 0.08, 0.34, 0.86, 0.88, 0.30, 0.045, 0.002, 0.002, 0.055, 0.35, 0.90, 0.84, 0.33, 0.10, 0.023, 0.02 };
    float f = max(1.0 - w.nv, 1e-4);
    float x = frac(pow(f, 0.3) * 2.8) * 16.0;
    uint i = min(uint(x), 15u);
    // Its bands are narrower than the triangles at the rim, where they would zigzag: the mean of the texture there.
    return 2.0 * f * f * lerp(lerp(FILM[i], FILM[i + 1u], x - float(i)), 0.33, smoothstep(0.35, 0.55, f));
}

// MI_GlamClaws_Glass. `behind` is what lies behind the lens, painted on it by prepare.py: a custom material cannot let the
// picture through. Opacity 0.5 face on to 0.8 at the edge; the paint is 1.5 times the diffuse texture.
float3 wf_glass(WfView w, float3 behind)
{
    float f = 1.0 - w.nv;
    float opacity = 0.5 + 0.3 * saturate(2.0 * (0.96 * f * f + 0.04));
    opacity = lerp(1.0, opacity, WOLFIE_GLASS_CLEAR);
    float3 glass = saturate(1.5 * float3(0.402, 0.010, 0.434) + wf_film(w));
    float3 light = lerp(float3(1.0, 1.0, 1.0), wf_key(w), 0.5);
    float3 c = lerp(behind, glass, opacity) * light;
    return c + (0.10 * pow(w.nh, 20.0) + 0.5 * pow(w.nh, 160.0) + 0.5 * w.edge) * WOLFIE_LIGHT;
}

void wf_write(uint2 px, float3 color)
{
    HdrColorOut[px] = float4(max(color, 0.0) * (WOLFIE_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
