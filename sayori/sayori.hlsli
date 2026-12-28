// Fortnite's Character_MileAhoy (Sayori) for VODKA's custom materials (cs_5_1, `replace_uber`).
// Included by sayori_{head,hair,upper,lower}.hlsl, which say which piece they are with SY_PIECE.
//
// Her look is a painted one: every place has a lit colour, a shaded colour, a line colour and a threshold that says how
// easily it falls into shade. The formulas follow the compiled shader of M_AnimeShader_2023; the numbers are those of
// her material instances. Only the direction of the light is ours, as a custom material does not know the lobby's.
#ifndef SAYORI
#define SAYORI
#include "smooth_light.hlsli"
#include "sayori_settings.hlsli"

#define SY_HEAD 0
#define SY_HAIR 1
#define SY_UPPER 2
#define SY_LOWER 3

// ---- texture code, shared with prepare.py, which reads numbers and tables from here --------------------------------
// The texture holds no colours but which paint a place has and its threshold. v is the largest channel, sRGB-coded:
//   v >= FLOOR   threshold = (v - FLOOR) / (1 - FLOOR) * SPAN
//   below        a drawn line, solid at LINE
// The channels divided by the largest, in linear light, are a point on the surface of the colour cube. Its corners are
// seven paints, and places between are mixtures, so filtering at the edge of two paints mixes just these two as long as
// the bits of one corner are contained in the other's. Paints that touch are chosen that way.
// The head is different: skin is (blush, 1, 0) * v, everything else (eyes, lashes, mouth, brows) is its own plain colour.
static const float SY_FLOOR = 0.42;
static const float SY_LINE = 0.16;
static const float SY_SPAN = 0.60;

struct SyPaint
{
    float3 lit, shade, outline;
};

// Rows: lit, shaded and line colour in sRGB 0..255. Row = red + 2 green + 4 blue of the corner; row 0 is not used.
static const float3 SY_PAINTS_HAIR[24] = {
    float3(239, 167, 150), float3(200,  91,  99), float3( 87,  12,  27),
    float3(239, 167, 150), float3(200,  91,  99), float3( 87,  12,  27), // hair
    float3(189,  14,  38), float3( 93,   9,  21), float3( 37,  48,  74), // (free)
    float3(165,  77,  82), float3(175,  83,  90), float3( 87,  12,  27), // dark: strands painted on the inside
    float3(126,  10,  27), float3( 74,   5,  13), float3( 37,  48,  74), // fold: inside of the bow
    float3(239, 167, 150), float3(200,  91,  99), float3( 87,  12,  27), // band: where the highlight may be
    float3(189,  14,  38), float3( 93,   9,  21), float3( 37,  48,  74), // bow
    float3(239, 167, 150), float3(221, 130, 118), float3( 87,  12,  27), // tip: ends of the fringe, with a lighter shade
};
static const float3 SY_PAINTS_UPPER[24] = {
    float3(181, 164, 167), float3(109,  79,  90), float3( 66,  46,  54),
    float3(200, 114,  76), float3(137,  71,  60), float3(112,  38,  35), // sweater
    float3(252, 235, 211), float3(216, 129, 117), float3(109,  79,  90), // skin
    float3(189,  14,  38), float3( 93,   9,  21), float3( 93,   9,  21), // ribbon
    float3(181, 164, 167), float3(109,  79,  90), float3( 66,  46,  54), // blazer
    float3(173, 130,  79), float3(123,  78,  43), float3(109,  79,  90), // gold
    float3(137, 104, 106), float3(112,  82,  93), float3( 66,  46,  54), // hem: the blazer darkens towards it
    float3(255, 255, 255), float3(193, 203, 239), float3( 35,  49,  74), // white
};
static const float3 SY_PAINTS_LOWER[24] = {
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41),
    float3(252, 235, 211), float3(216, 129, 117), float3(109,  79,  90), // skin
    float3(140, 197, 228), float3( 90, 130, 159), float3( 35,  49,  74), // toecap
    float3(255, 255, 255), float3(169, 187, 216), float3( 35,  49,  74), // shoe
    float3( 93, 114, 167), float3( 57,  71, 123), float3( 16,  26,  41), // skirt
    float3(200, 114,  76), float3(137,  71,  60), float3(112,  38,  35), // sweater
    float3( 30,  45,  72), float3( 35,  45,  79), float3( 16,  26,  41), // pleat: the depth between two pleats
    float3(255, 255, 255), float3(193, 203, 239), float3( 35,  49,  74), // sock
};
static const float3 SY_SKIN_LIT = float3(252, 235, 211);
static const float3 SY_SKIN_BLUSH = float3(255, 195, 156);
static const float3 SY_SKIN_SHADE = float3(216, 129, 117);
static const float3 SY_SKIN_LINE = float3(54, 3, 8);
static const float3 SY_SKIN_EDGE = float3(84, 22, 28); // Fortnite: (46, 4, 16), but softened over a pixel or two

SyPaint sy_paint(float3 corner)
{
    SyPaint p;
    p.lit = p.shade = p.outline = 0.0;
#if SY_PIECE != SY_HEAD
    [loop]
    for (uint k = 1u; k < 8u; ++k)
    {
        float3 bit = float3(k & 1u, (k >> 1u) & 1u, k >> 2u);
        float3 near = lerp(1.0 - corner, corner, bit);
        float w = near.x * near.y * near.z;
#if SY_PIECE == SY_HAIR
        p.lit += w * sl_to_linear(SY_PAINTS_HAIR[k * 3u] / 255.0);
        p.shade += w * sl_to_linear(SY_PAINTS_HAIR[k * 3u + 1u] / 255.0);
        p.outline += w * sl_to_linear(SY_PAINTS_HAIR[k * 3u + 2u] / 255.0);
#elif SY_PIECE == SY_UPPER
        p.lit += w * sl_to_linear(SY_PAINTS_UPPER[k * 3u] / 255.0);
        p.shade += w * sl_to_linear(SY_PAINTS_UPPER[k * 3u + 1u] / 255.0);
        p.outline += w * sl_to_linear(SY_PAINTS_UPPER[k * 3u + 2u] / 255.0);
#else
        p.lit += w * sl_to_linear(SY_PAINTS_LOWER[k * 3u] / 255.0);
        p.shade += w * sl_to_linear(SY_PAINTS_LOWER[k * 3u + 1u] / 255.0);
        p.outline += w * sl_to_linear(SY_PAINTS_LOWER[k * 3u + 2u] / 255.0);
#endif
    }
#endif
    return p;
}

// ---- light --------------------------------------------------------------------------------------------------------

// The lobby lights her almost from the front, a little from the upper left.
static const float3 SY_KEY = float3(-0.26, 0.36, 0.90);

// 0 in shade, 1 lit. `threshold` 0.5 puts the edge where the surface is side-on to the light, more lets it go further.
float sy_lit(float3 n, float threshold, float width)
{
    float half_light = 0.5 * dot(n, normalize(SY_KEY));
    float x = lerp(1.0 - (1.0 - threshold) * 2.0 * (0.5 - half_light), 2.0 * threshold * (half_light + 0.5), step(threshold, 0.5));
    return lerp(1.0, smoothstep(0.5 - 0.5 * width, 0.5 + 0.5 * width, x), SAYORI_SHADE);
}

float sy_shine(float3 n, float3 v, float size, float hardness, float facing, float locked)
{
    float3 key = normalize(SY_KEY);
    float x = lerp(dot(normalize(float3(key.xy, locked * key.z)), reflect(-v, n)), dot(n, v), facing);
    return saturate((1.0 - abs(x - 1.0) / size) / (1.0 - hardness)) * SAYORI_SHINE;
}

// ---- outline -----------------------------------------------------------------------------------------------------

// Fortnite draws a second, slightly larger body behind her. This pass can only repaint her own pixels, so the line lies
// inside the silhouette: 1 where a circle of the line's width reaches something at least `gap` metres further back than the
// surface itself would be there.
float sy_outline(uint2 px, float sceneD, float thin, float gap)
{
    float z = cm_linearize_depth(sceneD);
    float cm = sl_pixels_per_cm(z);
    // InvHullOutline: 0.1 or 0.15 cm near, 1.2 cm from 10.5 m on, times 0.9 of the painted width
    float radius = 0.9 * lerp(thin, 1.2, saturate((z - 0.5) / 10.0)) * cm * SAYORI_OUTLINE;
    if (SAYORI_OUTLINE <= 0.0)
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

// ---- a pixel ------------------------------------------------------------------------------------------------------

float3 sy_albedo(uint2 px)
{
    return max(SavedAlbedo.Load(int3(px, 0)).rgb, 0.0);
}

float sy_top(float3 c)
{
    return max(max(c.r, c.g), max(c.b, 1e-6));
}

// Place on the colour cube. BC1 stores green finer than red and blue, so a full channel can come back as 0.92.
float3 sy_corner(float3 albedo, float top)
{
    return saturate((albedo / top - 0.04) / 0.86);
}

float sy_threshold(float v)
{
    return saturate((v - SY_FLOOR) / (1.0 - SY_FLOOR)) * SY_SPAN;
}

// 1 where a line is drawn.
float sy_drawn(float v)
{
    return 1.0 - smoothstep(SY_LINE + 0.02, SY_FLOOR - 0.04, v);
}

// Fortnite sends its result through the inverse of its tone curve, so the screen shows the paints as they were picked.
// The same here for 1 - exp(-0.8 x), the curve of the offline preview; the game's own is still to be compared.
void sy_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, SAYORI_SATURATION), 0.0);
    color *= 1.0 - (1.0 - SAYORI_WHITE) * min(color, 1.0);
    color = -log(1.0 - min(color, 0.97)) / 0.8;
    HdrColorOut[px] = float4(color * (SAYORI_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
