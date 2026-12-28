// Fortnite's Character_AcidWhale (Alastor) for VODKA's custom materials (cs_5_1, `replace_uber`).
// Included by al_*.hlsl, which say which piece they are with AL_PIECE.
//
// The look is a painted one: every place has a lit colour, a shaded colour and a threshold that says how easily it falls into
// shade. The formulas follow the compiled shaders of MI_AcidWhale_{Body,Head,Guava_Body}, the numbers are those of the instances.
// Only the direction of the light is ours, as a custom material does not know the lobby's. The style (1 Alastor, 2 Demon Form)
// comes in as `rim_power` of shader.toml.
#ifndef ALASTOR
#define ALASTOR
#include "smooth_light.hlsli"
#include "alastor_settings.hlsli"

#define AL_HEAD 0
#define AL_HAIR 1
#define AL_UPPER 2
#define AL_LOWER 3

// ---- texture code, shared with prepare.py, which reads numbers and tables from here --------------------------------
// The texture holds no colours but which paint a place has and its threshold. v is the largest channel, sRGB-coded:
//   v >= FLOOR   threshold = (v - FLOOR) / (1 - FLOOR) * SPAN
//   below        a drawn line, solid at LINE
// The channels divided by the largest, in linear light, are a point on the surface of the colour cube. Its corners are seven
// paints, and places between are mixtures, so filtering at the edge of two paints mixes just these two as long as the bits of one
// corner are contained in the other's. Paints that touch are chosen that way. `glow` is where Demon Form turns green.
// The head is different: skin is (0, 1, 0) * v, the neck (0, 0, 1) * v, the two lines of the nose, of which one is seen at a
// time, (0, 1, 1) with v at NOSE_A or NOSE_B. Eyes, mouths, brows are plain colours; none of them has less red than green.
static const float AL_FLOOR = 0.42;
static const float AL_LINE = 0.16;
static const float AL_SPAN = 0.60;
static const float AL_NOSE_A = 1.00;
static const float AL_NOSE_B = 0.62;

// Rows: lit and shaded colour in sRGB 0..255. Row = red + 2 green + 4 blue of the corner; row 0 is not used.
static const float3 AL_PAINTS_UPPER_1[16] = {
    float3( 43,  37,  38), float3( 28,  12,  12),
    float3(247,  60,  79), float3(153,  14,  27), // cuff: cuffs, shirt, fingertips
    float3(195,  22,  60), float3(145,   1,  24), // coat
    float3(132,  30,  43), float3( 76,   6,  10), // sleeve: sleeves, waistcoat, lining
    float3( 43,  37,  38), float3( 28,  12,  12), // glow
    float3( 43,  37,  38), float3( 28,  12,  12), // black: gloves, bow tie, buttons
    float3(249,  63,  82), float3(185,  20,  37), // stripe
    float3(249, 240, 239), float3(167, 110, 109), // white
};
static const float3 AL_PAINTS_UPPER_2[16] = {
    float3( 27,  24,  24), float3( 21,  13,  10),
    float3( 90,  22,  35), float3( 66,   8,  13), // (between)
    float3(129,   9,  49), float3( 90,   5,  16), // coat
    float3(148, 125, 145), float3(115,  67,  76), // white
    float3( 38,  88,  16), float3( 30,  74,  12), // glow
    float3( 27,  24,  24), float3( 21,  13,  10), // black
    float3(159,  42,  57), float3(112,  10,  16), // cuff: also the stripes, which have the same colours here
    float3( 84,  13,  18), float3( 46,   1,   5), // sleeve
};
static const float3 AL_PAINTS_LOWER_1[16] = {
    float3( 43,  37,  38), float3( 28,  12,  12),
    float3( 43,  37,  38), float3( 28,  12,  12), // (free)
    float3( 43,  37,  38), float3( 28,  12,  12), // (free)
    float3( 43,  37,  38), float3( 28,  12,  12), // (free)
    float3( 43,  37,  38), float3( 28,  12,  12), // glow
    float3(247,  60,  79), float3(153,  14,  27), // cuff: hems and toecaps
    float3( 43,  37,  38), float3( 28,  12,  12), // black
    float3(145,  48,  58), float3( 90,  13,  20), // (between)
};
static const float3 AL_PAINTS_LOWER_2[16] = {
    float3( 27,  24,  24), float3( 21,  13,  10),
    float3( 27,  24,  24), float3( 21,  13,  10), // (free)
    float3( 27,  24,  24), float3( 21,  13,  10), // (free)
    float3( 27,  24,  24), float3( 21,  13,  10), // (free)
    float3( 38,  88,  16), float3( 30,  74,  12), // glow
    float3(159,  42,  57), float3(112,  10,  16), // cuff
    float3( 27,  24,  24), float3( 21,  13,  10), // black
    float3( 93,  33,  40), float3( 66,  11,  13), // (between)
};
static const float3 AL_PAINTS_HAIR_1[16] = {
    float3( 41,  33,  35), float3( 28,  12,  12),
    float3( 41,  33,  35), float3( 28,  12,  12), // glow
    float3(228,  54,  84), float3(153,  14,  33), // coral
    float3( 41,  33,  35), float3( 28,  12,  12), // dark
    float3(226,  52,  88), float3(172,  20,  50), // glass
    float3(  6,   2,   3), float3(  6,   2,   3), // ink: antlers, the frame of the monocle
    float3(206,   8,  57), float3(145,   1,  24), // (free)
    float3( 41,  33,  35), float3( 28,  12,  12), // (free)
};
static const float3 AL_PAINTS_HAIR_2[16] = {
    float3( 33,  26,  28), float3( 18,   9,   8),
    float3( 40,  62,  20), float3( 28,  48,  12), // glow
    float3(178,  26,  65), float3(134,  18,  41), // coral
    float3( 33,  26,  28), float3( 18,   9,   8), // dark
    float3(226,  52,  88), float3(172,  20,  50), // glass
    float3(  6,   2,   3), float3(  6,   2,   3), // ink
    float3(206,   8,  57), float3(145,   1,  24), // (free)
    float3( 33,  26,  28), float3( 18,   9,   8), // (free)
};
static const float3 AL_SKIN[8] = {
    float3(183, 144, 120), float3(140,  94,  68), float3(129,  22,  32), float3( 76,   6,  10), // skin, neck
    float3(148, 107, 115), float3(129,  77,  79), float3( 84,  13,  18), float3( 46,   1,   5),
};
static const float3 AL_INK = float3(10, 3, 5);

bool al_demon()
{
    return cm_profile().rim_power > 1.5;
}

// Lit colour in the first row, shaded in the second.
float2x3 al_paint(float3 corner)
{
    float2x3 p = 0.0;
#if AL_PIECE != AL_HEAD
    bool demon = al_demon();
    [loop]
    for (uint k = 1u; k < 8u; ++k)
    {
        float3 bit = float3(k & 1u, (k >> 1u) & 1u, k >> 2u);
        float3 near = lerp(1.0 - corner, corner, bit);
        float w = near.x * near.y * near.z;
#if AL_PIECE == AL_HAIR
        float3 lit = demon ? AL_PAINTS_HAIR_2[k * 2u] : AL_PAINTS_HAIR_1[k * 2u];
        float3 shade = demon ? AL_PAINTS_HAIR_2[k * 2u + 1u] : AL_PAINTS_HAIR_1[k * 2u + 1u];
#elif AL_PIECE == AL_UPPER
        float3 lit = demon ? AL_PAINTS_UPPER_2[k * 2u] : AL_PAINTS_UPPER_1[k * 2u];
        float3 shade = demon ? AL_PAINTS_UPPER_2[k * 2u + 1u] : AL_PAINTS_UPPER_1[k * 2u + 1u];
#else
        float3 lit = demon ? AL_PAINTS_LOWER_2[k * 2u] : AL_PAINTS_LOWER_1[k * 2u];
        float3 shade = demon ? AL_PAINTS_LOWER_2[k * 2u + 1u] : AL_PAINTS_LOWER_1[k * 2u + 1u];
#endif
        p[0] += w * sl_to_linear(lit / 255.0);
        p[1] += w * sl_to_linear(shade / 255.0);
    }
#endif
    return p;
}

// ---- light --------------------------------------------------------------------------------------------------------

// The lobby lights him from the upper left.
static const float3 AL_KEY = float3(-0.42, 0.44, 0.80);

// 0 in shade, 1 lit. `threshold` 0.5 puts the edge where the surface is side-on to the light, more lets it go further.
float al_lit(float3 n, float threshold)
{
    float half_light = 0.5 * dot(n, normalize(AL_KEY));
    float x = lerp(1.0 - (1.0 - threshold) * 2.0 * (0.5 - half_light), 2.0 * threshold * (half_light + 0.5), step(threshold, 0.5));
    return lerp(1.0, smoothstep(0.485, 0.515, x), ALASTOR_SHADE);
}

// Demon Form's `StyleRimLight`: how much of the green replaces the paint.
float al_rim(float3 n, float3 view, float exponent)
{
    float nl = saturate(dot(n, normalize(AL_KEY)));
    float edge = pow(saturate(1.0 - dot(n, view)), exponent);
    return al_demon() ? saturate((edge - 0.1) * 0.5) * (0.5 * (1.0 - nl) + nl) * ALASTOR_RIM : 0.0;
}

static const float3 AL_GREEN = float3(0.012, 0.32, 0.006);

// ---- outline -----------------------------------------------------------------------------------------------------

// Fortnite draws a second, slightly larger body behind him. This pass can only repaint his own pixels, so the line lies inside
// the silhouette: 1 where a circle of the line's width reaches something at least `gap` metres further back than the surface
// itself would be there.
float al_outline(uint2 px, float sceneD, float thin, float gap)
{
    float z = cm_linearize_depth(sceneD);
    float cm = sl_pixels_per_cm(z);
    // InvHullOutline: 0.25 cm near (0.3 on the head), 1 cm from 10 m on
    float radius = 0.9 * lerp(thin, 1.0, saturate((z - 0.5) / 10.0)) * cm * ALASTOR_OUTLINE;
    if (ALASTOR_OUTLINE <= 0.0)
    {
        return 0.0;
    }
    // From far away a whole pixel would be a black figure.
    float strength = smoothstep(0.35, 1.0, radius);
    radius = clamp(radius, 1.0, 14.0);
    float3 n = sl_depth_normal(px, sceneD);
    float2 slope = n.xy / max(n.z, 0.12) / (cm * 100.0); // metres deeper per pixel to the right and up
    int2 most = int2(RenderWidth - 1u, RenderHeight - 1u);
    float behind = 0.0;
    [loop]
    for (uint i = 0u; i < 16u; ++i)
    {
        float s, c;
        sincos(0.3927 * float(i), s, c);
        float2 way = float2(c, s) * radius;
        int2 to = clamp(int2(round(float2(px) + way)), int2(0, 0), most);
        float d = SceneDepth.Load(int3(to, 0));
        float expected = z + max(1.5 * (slope.x * way.x - slope.y * way.y), 0.0);
        behind += !cm_is_geometry_depth(d) || cm_linearize_depth(d) > expected + gap ? 1.0 : 0.0;
    }
    // Half of the circle is outside at the very edge, nothing a line's width further in.
    return smoothstep(0.06, 0.30, behind / 16.0) * strength;
}

// The line is black; in Demon Form it catches the green light.
float3 al_line_color(float3 n)
{
    float3 ink = sl_to_linear(AL_INK / 255.0);
    float nl = saturate(dot(n, normalize(AL_KEY)) + 0.25);
    return al_demon() ? lerp(ink, AL_GREEN, 0.75 * nl * ALASTOR_RIM) : ink;
}

// ---- a pixel ------------------------------------------------------------------------------------------------------

float3 al_albedo(uint2 px)
{
    return max(SavedAlbedo.Load(int3(px, 0)).rgb, 0.0);
}

float al_top(float3 c)
{
    return max(max(c.r, c.g), max(c.b, 1e-6));
}

// Place on the colour cube. BC1 stores green finer than red and blue, so a full channel can come back as 0.92.
float3 al_corner(float3 albedo, float top)
{
    return saturate((albedo / top - 0.04) / 0.86);
}

float al_threshold(float v)
{
    return saturate((v - AL_FLOOR) / (1.0 - AL_FLOOR)) * AL_SPAN;
}

// 1 where a line is drawn.
float al_drawn(float v)
{
    return 1.0 - smoothstep(AL_LINE + 0.02, AL_FLOOR - 0.04, v);
}

// Fortnite sends its result through the inverse of its tone curve, so the screen shows the paints as they were picked.
// The same here for 1 - exp(-0.8 x), the curve of the offline preview; the game's own is still to be compared.
void al_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, ALASTOR_SATURATION), 0.0);
    color *= 1.0 - (1.0 - ALASTOR_WHITE) * min(color, 1.0);
    color = -log(1.0 - min(color, 0.97)) / 0.8;
    HdrColorOut[px] = float4(color * (ALASTOR_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

// Everything but the head.
void al_draw(uint2 px, float3 albedo, float sceneD, float exponent)
{
    float top = al_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 corner = al_corner(albedo, top);
    float3 n = normalize(sl_view_normal(px, sceneD));
    float2x3 p = al_paint(corner);
    float3 c = lerp(p[1], p[0], al_lit(n, al_threshold(v)));
    c = lerp(c, AL_GREEN, al_rim(n, cm_view_dir(px, sceneD), exponent));
    c = lerp(c, sl_to_linear(AL_INK / 255.0), al_drawn(v));
    c = lerp(c, al_line_color(n), al_outline(px, sceneD, 0.25, 0.008));
    al_write(px, c);
}

#endif
