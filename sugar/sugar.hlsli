// Fortnite's Character_SugarBrain ("Sugar") as custom materials (cs_5_1, `replace_uber`). Included by sugar_*.hlsl.
// Glitter, thin film, cloth fuzz, brightness ramp and candle light follow the compiled shaders of MI_SugarBrain_Body,
// _Sparkle_Body, _FaceAcc and _FaceAccCandy, with the values of those instances; only the light on them is ours.
#ifndef SUGAR
#define SUGAR
#include "smooth_light.hlsli"
#include "sugar_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Clothes. Green: brightness as srgb ^ CURVE, which leaves the black ones enough steps; suit and coat have no hue.
//   On white, red is how much of the place a flake covers and blue / red the moment at which it lights up, both linear.
//   On black, red is gloss. Blue without red is metal.
// Heads. Up to PLAIN the painted colour. Largest channel from SWEET to SWEET + SWEET_RANGE: a sweet, full brightness, shiny.
//   Red 1: the glow of eyes and mouth. Green is its place in the noise that flickers, blue the blue of the emissive texture.
static const float SG_CURVE = 0.60;
static const float SG_PLAIN = 0.60;
static const float SG_SWEET = 0.70;
static const float SG_SWEET_RANGE = 0.12;

float sg_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

float sg_top(float3 c)
{
    return max(max(c.r, c.g), max(c.b, 1e-4));
}

// Read this before `sg_view`: fetched after it, Proton's D3DCompile returned black (VERIFIED by drawing it).
float3 sg_texel(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return cm_base_color(px);
#else
    return SavedAlbedo.Load(int3(px, 0)).rgb;
#endif
}

// ---- light --------------------------------------------------------------------------------------------------------

struct SgView
{
    float3 n, v;
    float nv, key, nh, edge; // edge: how much the lights from behind draw the outline here
};

SgView sg_view(uint2 px, float sceneD)
{
    SgView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    w.nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    float outline = sl_outline(px, sceneD, w.n);
    w.edge = smoothstep(0.58, 0.76, 1.0 - w.nv) * outline * sl_back_light(w.n) * SUGAR_LIGHT;
    return w;
}

// Soft key light from the upper left, the blue of the lobby in the shadow.
float3 sg_key(SgView w, float3 shadow, float3 lit)
{
    return lerp(float3(1.0, 1.0, 1.0), lerp(shadow, lit, smoothstep(-0.55, 0.75, w.key)), SUGAR_LIGHT);
}

// ---- materials ----------------------------------------------------------------------------------------------------

// Glitter: sin(2 pi (0.4 t + moment)) opens and closes each flake; power 2.5, times 100, limited to 1, times 200 of a
// warm white. At that strength a flake is plainly on or off, so what is left to see is how far it is open. Where a pixel covers many
// flakes their moments mean nothing and all of them together shine evenly.
float sg_glitter(SgView w, float cover, float moment)
{
    float turn = frac(0.4 * SUGAR_GLITTER_SPEED * CameraPosAndTime.w + moment);
    float open = saturate(3.0 * sg_power(0.5 * sin(6.2831853 * turn) + 0.5, 2.5));
    return cover * lerp(0.55, open, smoothstep(0.30, 0.65, cover)) * sqrt(w.nv);
}

// CasinoReaper_Gradient, read at sqrt(1 - nv) + 0.9586: two grey bumps, one of them across the seam.
float sg_film(SgView w)
{
    float f = 1.0 - w.nv;
    float u = frac(sqrt(max(f, 1e-4)) + 0.958617);
    float a = saturate(1.0 - abs(u - 0.5) / 0.23), b = saturate(1.0 - min(u, 1.0 - u) / 0.12);
    return f * f * (0.74 * a * a * (3.0 - 2.0 * a) + 0.32 * b * b);
}

// FN_Character_Atlas, first row, green: the ramp over the view angle that Fortnite calls metal LUT.
float sg_ramp(SgView w)
{
    static const float RAMP[16] = { 0.25, 0.42, 0.84, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.58, 0.20, 0.055, 0.10, 0.64, 1.0, 1.0 };
    float x = w.nv * 15.0;
    uint i = min(uint(x), 14u);
    return lerp(RAMP[i], RAMP[i + 1u], x - float(i));
}

float3 sg_clothes(uint2 px, float3 lin, SgView w)
{
    float g = sl_to_stored(lin).g;
    float level = sl_to_linear(pow(max(g, 1e-3), 1.0 / SG_CURVE).xxx).g;
#ifdef CM_HAS_MATERIAL
    float metal = smoothstep(0.25, 0.65, cm_metalness(px));
    float rough = cm_roughness(px);
#else
    float metal = smoothstep(0.25, 0.65, lin.b - lin.r);
    float rough = 0.5;
#endif
    float white = smoothstep(0.46, 0.55, g) * (1.0 - metal);
    float cover = lin.r * white;
    float moment = saturate(lin.b / max(lin.r, 0.03));
#ifdef CM_HAS_MATERIAL
    float gloss = saturate((0.95 - rough) / 0.75) * 0.6 * (1.0 - white) * (1.0 - metal);
#else
    float gloss = lin.r * (1.0 - white) * (1.0 - metal);
#endif

    // White suit: ClothFuzz (exponent 4, blend 0.25; 0.62 is the mean of its texture), ramp with intensity 0.35, flakes.
    float3 suit = level * float3(1.0, 0.975, 0.945);
    suit *= 0.9 * (1.0 + 10.0 * saturate(0.25 * 0.62 * sg_power(1.0 - w.nv, 4.0)));
    suit *= 1.0 + 0.35 * (sg_ramp(w) - 1.0);
    suit *= sg_key(w, float3(1.30, 1.48, 2.00), float3(2.18, 2.27, 2.50));
    suit += 0.55 * w.edge * float3(0.94, 0.97, 1.0);
    suit = lerp(suit, float3(1.0, 0.977, 0.88) * (4.2 * SUGAR_GLITTER), sg_glitter(w, cover, moment));

    // Black satin: film (intensity 0.65) and a wide highlight; shoes have more gloss.
    float3 satin = level * float3(0.97, 1.0, 1.03) + 0.45 * sg_film(w) * float3(0.93, 0.98, 1.0) * SUGAR_LIGHT;
    satin *= sg_key(w, float3(0.48, 0.55, 0.85), float3(1.08, 1.11, 1.38));
    float back = smoothstep(0.1, 0.9, dot(w.n, normalize(SL_BACK_RIGHT))) + 0.8 * smoothstep(0.1, 0.9, dot(w.n, normalize(SL_BACK_LEFT)));
    satin += (0.020 * pow(w.nh, 10.0) + gloss * (0.10 * pow(w.nh, 24.0) + 0.9 * pow(w.nh, 120.0)) + 0.024 * back) * float3(0.92, 0.96, 1.0) * SUGAR_LIGHT;
    satin += 0.16 * w.edge * float3(0.90, 0.95, 1.0);

    // Foil of the ribs, silver of the lapels, bow tie. Rough metal shows the dark lobby, the darker the more.
    float3 r = reflect(-w.v, w.n);
    float3 foil = 0.95 * pow(level, 1.6) * lerp(1.0, 0.75 + 0.9 * sl_studio(r), SUGAR_LIGHT) * lerp(float3(0.70, 0.85, 1.25), float3(0.98, 1.02, 1.10), smoothstep(-0.2, 0.8, w.key));
    foil += 0.4 * w.edge;
    return lerp(lerp(satin, suit, white), foil, metal);
}

float3 sg_tone(float3 x)
{
    x *= 0.6;
    return saturate((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14));
}

// What leaves this pass runs through a tone curve once more, which would turn the orange yellow. This undoes it.
float3 sg_undo_tone(float3 c)
{
    return -log(1.0 - min(c, 0.95)) / 0.8 / SUGAR_BRIGHTNESS;
}

// Eyes and mouth: emissive texture times 2 nv^0.25, plus ten times (1, 0.46, 0) through a mask, nv^2 and noise that moves by
// 0.35 of its size per second. The mask follows the blue of the emissive texture (correlation 0.87), so blue stands for both.
float3 sg_candle(SgView w, float place, float blue)
{
    float3 e = sl_to_linear(float3(saturate(0.93 + 0.06 * blue), 0.46 + 0.50 * blue, 0.72 * blue));
    float mask = 1.4 * sg_power(saturate(blue - 0.28), 1.35) * step(0.281, blue);
    float turn = 6.2831853 * (place * 1.6 + 0.35 * CameraPosAndTime.w);
    float fire = lerp(0.8, saturate(0.72 + 0.38 * sin(turn) + 0.16 * sin(2.0 * turn + 1.7)), SUGAR_FLICKER);
    float3 c = e * (2.0 * sg_power(w.nv, 0.25)) + float3(1.0, 0.459, 0.0) * (10.0 * fire * mask * w.nv * w.nv);
    return sg_tone(c * (2.4 * SUGAR_CANDLE));
}

float3 sg_head(float3 lin, SgView w, out float glow)
{
    float3 stored = sl_to_stored(lin);
    float top = sg_top(stored);
    glow = smoothstep(0.86, 0.96, stored.r);
    float sweet = smoothstep(0.5 * (SG_PLAIN + SG_SWEET), SG_SWEET, top) * (1.0 - glow);
    float3 plain = sl_to_linear(saturate(stored / SG_PLAIN));
    float3 candy = sl_to_linear(saturate(stored / top * lerp(0.50, 0.90, saturate((top - SG_SWEET) / SG_SWEET_RANGE)))) * 0.72;
    float3 c = lerp(plain, candy, sweet) * sg_key(w, float3(0.62, 0.66, 0.80), float3(1.35, 1.29, 1.35));
    // Pumpkin: specular 0.31, roughness 0.64. Sweets: roughness 0.15.
    c += (0.012 + lerp(0.030, 0.05, sweet) * pow(w.nh, 10.0) + lerp(0.05, 0.10, sweet) * pow(w.nh, 40.0) + sweet * 0.7 * pow(w.nh, 160.0)) * SUGAR_LIGHT;
    c += 0.55 * w.edge * lerp(1.0, saturate(c * 2.0), 0.4);
    return sg_undo_tone(lerp(c, sg_candle(w, saturate((stored.g - 0.15) / 0.55), stored.b), glow));
}

void sg_write(uint2 px, float3 color)
{
    HdrColorOut[px] = float4(max(color, 0.0) * (SUGAR_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
