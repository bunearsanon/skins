// Fortnite's Character_SolveBade (Natsuki) for VODKA's custom materials (cs_5_1, `replace_uber`).
// Included by natsuki_{head,hair,upper,skirt,legs}.hlsl. All but the head define NK_PAINTS, their table of paints, first.
//
// Every place of her has a lit colour, a shaded colour, a line colour and a threshold that says how easily it falls into
// shade. The formulas follow the compiled shader of M_AnimeShader_2023; the numbers are those of her material instances.
// Only the direction of the light is ours, as a custom material does not know the lobby's.
#ifndef NATSUKI
#define NATSUKI
#include "smooth_light.hlsli"
#include "natsuki_settings.hlsli"

// ---- texture code, shared with prepare.py, which reads numbers and tables from the shaders -------------------------
// The texture holds no colours but which paint a place has and its threshold. v is the largest channel, sRGB-coded:
//   v >= FLOOR   threshold = (v - FLOOR) / (1 - FLOOR) * SPAN
//   below        a drawn line, solid at LINE
// The channels divided by the largest, in linear light, are a point on the surface of the colour cube. Its corners are
// seven paints, and places between are mixtures, so filtering at the edge of two paints mixes just these two as long as
// the bits of one corner are contained in the other's. Paints that touch are chosen that way.
// The head is different: skin is (blush, 1, 0) * v, everything else (eyes, lashes, mouth, brows) is its own plain colour.
static const float NK_FLOOR = 0.42;
static const float NK_LINE = 0.16;
static const float NK_SPAN = 0.60;

struct NkPaint
{
    float3 lit, shade, outline;
};

#ifdef NK_HAS_PAINTS
// Rows of NK_PAINTS: lit, shaded and line colour in sRGB 0..255. Row = red + 2 green + 4 blue of the corner; row 0 is not used.
NkPaint nk_paint(float3 corner)
{
    NkPaint p;
    p.lit = p.shade = p.outline = 0.0;
    [loop]
    for (uint k = 1u; k < 8u; ++k)
    {
        float3 bit = float3(k & 1u, (k >> 1u) & 1u, k >> 2u);
        float3 near = lerp(1.0 - corner, corner, bit);
        float w = near.x * near.y * near.z;
        p.lit += w * sl_to_linear(NK_PAINTS[k * 3u] / 255.0);
        p.shade += w * sl_to_linear(NK_PAINTS[k * 3u + 1u] / 255.0);
        p.outline += w * sl_to_linear(NK_PAINTS[k * 3u + 2u] / 255.0);
    }
    return p;
}
#endif

// ---- light --------------------------------------------------------------------------------------------------------

// The lobby lights her almost from the front, a little from the upper left.
static const float3 NK_KEY = float3(-0.26, 0.36, 0.90);

// 0 in shade, 1 lit. `threshold` 0.5 puts the edge where the surface is side-on to the light, more lets it go further.
float nk_lit(float3 n, float threshold, float width)
{
    float half_light = 0.5 * dot(n, normalize(NK_KEY));
    float x = lerp(1.0 - (1.0 - threshold) * 2.0 * (0.5 - half_light), 2.0 * threshold * (half_light + 0.5), step(threshold, 0.5));
    return lerp(1.0, smoothstep(0.5 - 0.5 * width, 0.5 + 0.5 * width, x), NATSUKI_SHADE);
}

float nk_shine(float3 n, float3 v, float size, float hardness, float facing, float locked)
{
    float3 key = normalize(NK_KEY);
    // `locked` flattens the light on the world's up axis, which is close to that of the picture.
    float x = lerp(dot(normalize(float3(key.x, locked * key.y, key.z)), reflect(-v, n)), dot(n, v), facing);
    return saturate((1.0 - abs(x - 1.0) / size) / (1.0 - hardness)) * NATSUKI_SHINE;
}

// The gold buttons.
float3 nk_gold_shine(float3 n, float3 v, float amount, float lit)
{
    return amount * lit * nk_shine(n, v, 0.28, 0.2, 0.71, 0.46) * float3(1.0, 0.761, 0.409);
}

// ---- outline -----------------------------------------------------------------------------------------------------

// Fortnite draws a second, slightly larger body behind her. This pass can only repaint her own pixels, so the line lies
// inside the silhouette: 1 where a circle of the line's width reaches something at least `gap` metres further back than the
// surface itself would be there.
float nk_outline(uint2 px, float sceneD, float thin, float gap)
{
    float z = cm_linearize_depth(sceneD);
    float cm = sl_pixels_per_cm(z);
    // InvHullOutline: 0.1 or 0.15 cm near, 1.2 cm from 10.5 m on, times 0.9 of the painted width
    float radius = 0.9 * lerp(thin, 1.2, saturate((z - 0.5) / 10.0)) * cm * NATSUKI_OUTLINE;
    if (NATSUKI_OUTLINE <= 0.0)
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

// Read this before `sl_solve_camera`: after it, Proton's D3DCompile hands out black.
float3 nk_albedo(uint2 px)
{
    return max(SavedAlbedo.Load(int3(px, 0)).rgb, 0.0);
}

float nk_top(float3 c)
{
    return max(max(c.r, c.g), max(c.b, 1e-6));
}

// Place on the colour cube. BC1 stores green finer than red and blue, so a full channel can come back as 0.92.
float3 nk_corner(float3 albedo, float top)
{
    return saturate((albedo / top - 0.04) / 0.86);
}

float nk_threshold(float v)
{
    return saturate((v - NK_FLOOR) / (1.0 - NK_FLOOR)) * NK_SPAN;
}

// 1 where a line is drawn.
float nk_drawn(float v)
{
    return 1.0 - smoothstep(NK_LINE + 0.02, NK_FLOOR - 0.04, v);
}

// Fortnite sends its result through the inverse of its tone curve, so the screen shows the paints as they were picked.
// The same here for 1 - exp(-0.8 x), the curve of the offline preview; the game's own is still to be compared.
void nk_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, NATSUKI_SATURATION), 0.0);
    color *= 1.0 - (1.0 - NATSUKI_WHITE) * min(color, 1.0);
    color = -log(1.0 - min(color, 0.97)) / 0.8;
    HdrColorOut[px] = float4(color * (NATSUKI_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
