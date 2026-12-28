// Fortnite's Character_SunbeamQuest ("Kimiko Five-Tails") as custom materials (cs_5_1, `replace_uber`). Included by
// kimiko_*.hlsl. Fuzz, ramp and films follow the compiled shaders of MI_F_MED_SunbeamQuest_Body, _Head and _FaceAcc, with the
// values of those instances; only the light on them is ours.
#ifndef KIMIKO
#define KIMIKO
#include "smooth_light.hlsli"
#include "kimiko_settings.hlsli"

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Green up to PLAIN: a colour, stored as PLAIN * srgb ^ CURVE, which leaves the dark ones enough steps.
// Green from METAL to 1: gold, and how bright it is painted. Red is the same, blue is GOLD_BLUE.
// Dark with SUIT more blue than its colour has: the black suit, which has the ramp over the view angle. Twice SUIT: the black
// parts of the boots, which have the ramp and a film.
static const float KM_PLAIN = 0.72;
static const float KM_CURVE = 0.70;
static const float KM_METAL = 0.82;
static const float KM_GOLD_BLUE = 0.25;
static const float KM_SUIT = 0.18;
// Hair: red = srgb ^ CURVE of the red, green = HAIR_HUE * how pink it is, blue = strength of the film. Gold: green 0.9, red =
// how bright.
static const float KM_HAIR_HUE = 0.25;

float km_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// Read this first, before the camera is solved: fetched after it, Proton's D3DCompile can return black.
float3 km_texel(uint2 px)
{
    return sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
}

// ---- light --------------------------------------------------------------------------------------------------------

struct KmView
{
    float3 n, v;
    float nv, key, nh, edge; // edge: how much the lights from behind draw the outline here
};

// `sl_outline` with the step it wants as a number: on the face the cheek behind the muzzle is no background.
#ifndef KM_BEHIND
#define KM_BEHIND 0.03
#endif
float km_outline(uint2 px, float sceneD, float3 n)
{
    float z = cm_linearize_depth(sceneD);
    float2 way = float2(n.x, -n.y) / max(length(n.xy), 1e-3) * clamp(0.8 * sl_pixels_per_cm(z), 1.0, 20.0);
    int2 to = clamp(int2(round(float2(px) + way)), int2(0, 0), int2(RenderWidth - 1u, RenderHeight - 1u));
    float d = SceneDepth.Load(int3(to, 0));
    return !cm_is_geometry_depth(d) || cm_linearize_depth(d) > z + KM_BEHIND ? 1.0 : 0.0;
}

KmView km_view(uint2 px, float sceneD)
{
    KmView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    w.nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    float outline = km_outline(px, sceneD, w.n);
    w.edge = smoothstep(0.58, 0.76, 1.0 - w.nv) * outline * sl_back_light(w.n) * KIMIKO_LIGHT;
    return w;
}

// Soft key light from the upper left, the blue of the lobby in the shadow.
float3 km_key(KmView w)
{
    float3 lit = lerp(float3(0.50, 0.53, 0.62), float3(1.22, 1.21, 1.20), smoothstep(-0.55, 0.75, w.key));
    return lerp(float3(1.0, 1.0, 1.0), lit, KIMIKO_LIGHT);
}

float3 km_finish(KmView w, float3 c, float3 colour, float gloss)
{
    c += gloss * (0.030 * pow(w.nh, 10.0) + 0.045 * pow(w.nh, 40.0)) * KIMIKO_LIGHT;
    float top = max(colour.r, max(colour.g, colour.b));
    return c + w.edge * lerp(0.25, 0.75, smoothstep(0.02, 0.35, top)) * float3(0.93, 0.97, 1.0);
}

// `more` 1 for the hair, which goes from deep red to pink in the recording.
float3 km_deep(float3 colour, float more)
{
    colour = 1.18 * pow(max(colour, 1e-5), KIMIKO_CONTRAST + 0.35 * more);
    return clamp(lerp(dot(colour, float3(0.2126, 0.7152, 0.0722)), colour, lerp(KIMIKO_SATURATION, 1.0, more)), 0.0, 0.9);
}

// ---- materials ----------------------------------------------------------------------------------------------------

// Row 189 of AthenaCurveAtlas01, red: the ramp over the view angle that Fortnite calls metal LUT. Bright at the edge, a dark
// band at 0.75, bright again face on.
float km_ramp(KmView w)
{
    static const float RAMP[17] = { 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.988, 0.973, 0.945, 0.816, 0.60, 0.396, 0.306, 0.408, 0.627, 0.847, 0.949 };
    float x = w.nv * 16.0;
    uint i = min(uint(x), 15u);
    return lerp(RAMP[i], RAMP[i + 1u], x - float(i));
}

float3 km_gold(KmView w, float level)
{
    float studio = lerp(0.7, sl_studio(reflect(-w.v, w.n)), KIMIKO_LIGHT);
    float3 tint = float3(1.0, 0.54, 0.11);
    return lerp(0.10, 0.66, level) * tint * (0.28 + 0.95 * studio) + 0.6 * w.edge * tint;
}

// Fuzz of the cloth layer: 1 + 10 * 0.2 * its texture (0.5 on average) * (1 - nv) ^ `power`.
float3 km_fuzz(KmView w, float3 colour, float amount, float power)
{
    return saturate(colour * (1.0 + 10.0 * 0.2 * 0.5 * km_power(1.0 - w.nv, power) * amount * KIMIKO_FUZZ));
}

// Everything but the hair. `fuzz` 1 on fur; `boots` 1 where the light parts have a third of the ramp.
float3 km_all(KmView w, float3 stored, float gloss, float fuzz, float boots)
{
    // Texels between gold and dark cloth would read as bright yellow paint: as much red as green, much less blue. They are gold.
    float between = smoothstep(0.07, 0.14, stored.g - stored.b) * (1.0 - smoothstep(0.03, 0.06, abs(stored.r - stored.g)));
    float metal = max(smoothstep(0.76, 0.80, stored.g), between * smoothstep(0.40, 0.50, stored.g));
    float bluer = stored.b - max(stored.r, stored.g);
    float dark = smoothstep(0.07, 0.14, bluer);
    float film = smoothstep(0.24, 0.31, bluer);
    stored.b = lerp(stored.b, max(stored.r, stored.g), dark);
    float3 colour = km_deep(sl_to_linear(pow(max(saturate(stored / KM_PLAIN), 1e-4), 1.0 / KM_CURVE)), 0.0);

    colour *= lerp(float3(1.0, 1.0, 1.0), float3(0.92, 0.82, 1.15), dark); // as measured in the recording
    float light = smoothstep(0.30, 0.50, colour.g) * boots;
    float ramp = lerp(1.0, km_ramp(w), max(dark, 0.35 * light));
    float3 c = km_fuzz(w, colour * ramp, fuzz * (1.0 - dark), 1.5) * km_key(w);
    c = km_finish(w, c, colour, lerp(gloss, 1.0, light) * (1.0 - 0.6 * dark));
    // Black leather, roughness 0.3 to 0.4: a soft light above and the lobby along the sides
    float f = 1.0 - w.nv;
    c += dark * float3(0.75, 0.80, 1.25) * (0.006 * pow(w.nh, 6.0) + 0.05 * pow(w.nh, 48.0)) * KIMIKO_LIGHT;
    // Rays_Gradient on the boots: steel blue, strongest at the edge
    c += film * KIMIKO_FILM * 0.6 * 0.69 * float3(0.11, 0.14, 0.26) * km_power(f, 0.8);
    return lerp(c, km_gold(w, saturate((stored.g - KM_METAL) / (1.0 - KM_METAL))), metal);
}

// Dark_Witch_Gradient_Purple, linear red and blue (it has no green)
float3 km_violet(float x)
{
    static const float2 FILM[17] = { float2(0.0, 0.0), float2(0.0, 0.0), float2(0.007, 0.019), float2(0.065, 0.162), float2(0.242, 0.610),
        float2(0.381, 1.0), float2(0.356, 1.0), float2(0.305, 1.0), float2(0.209, 0.847), float2(0.141, 0.679), float2(0.100, 0.571),
        float2(0.065, 0.451), float2(0.045, 0.392), float2(0.034, 0.356), float2(0.032, 0.347), float2(0.032, 0.347), float2(0.032, 0.347) };
    x = saturate(x) * 16.0; // no ring where it would start again: the recording has none
    uint i = min(uint(x), 15u);
    float2 c = lerp(FILM[i], FILM[i + 1u], x - float(i));
    return float3(c.x, 0.0, c.y);
}

float3 km_hair(KmView w, float3 stored)
{
    float metal = smoothstep(0.40, 0.60, stored.g);
    float red = pow(max(stored.r, 1e-4), 1.0 / KM_CURVE);
    float green = red * (0.20 + 0.25 * saturate(stored.g / KM_HAIR_HUE));
    float3 colour = km_deep(sl_to_linear(float3(red, green, 1.121 * green + 0.039 * red)), 1.0);
    // MI_F_MED_SunbeamQuest_FaceAcc: film * (1 - roughness) * 4 * f ^ 1.2 * gradient(2 * f ^ 0.5). The first
    // factor is matched to the recording: the lights behind her brighten it there.
    float f = 1.0 - w.nv;
    float3 film = float3(1.6, 0.0, 1.10) * stored.b * 0.62 * 4.0 * km_power(f, 1.2) * km_violet(2.0 * km_power(f, 0.5)) * KIMIKO_FILM;
    colour = saturate(colour + film);
    float3 key = km_key(w);
    float3 c = colour * key * lerp(1.0, 0.80 + 0.25 * key.g, KIMIKO_LIGHT);
    // Broad shine of the strands, in their own colour
    c += KIMIKO_LIGHT * pow(w.nh, 9.0) * (0.35 * colour * red + 0.05 * float3(1.0, 0.75, 0.85) * red);
    c = km_finish(w, c, colour, 0.8);
    return lerp(c, km_gold(w, stored.r), metal);
}

void km_write(uint2 px, float3 color)
{
    HdrColorOut[px] = float4(max(color, 0.0) * (KIMIKO_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
