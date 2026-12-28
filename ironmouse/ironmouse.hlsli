// Fortnite's Character_FeelUnionSki (Ironmouse) as a custom material (cs_5_1, `replace_uber`).
// Included by im_{head,hair,upper,skirt,legs,tail}.hlsl, which say with IM_TABLE and IM_ROWS whose paints they
// have. (Not with one name and `##`: Proton's D3DCompile fails on that without a word.)
//
// The formulas follow the compiled base pass of M_AnimeShader_2023, the numbers are those of her three material instances. Only the
// direction of the light is ours: a custom material does not know the lobby's.
#ifndef IRONMOUSE
#define IRONMOUSE
#include "smooth_light.hlsli"
#include "ironmouse_settings.hlsli"

// ---- paints, shared with prepare.py, which reads the tables from here ----------------------------------------------
// Fortnite paints every place twice, lit and shaded, plus a colour for its lines. The texture here holds the lit colour, and the other
// two follow from it: each row is one paint. A stored colour takes its values from the rows nearest to it.
//   stored colour, metal | lit colour, sheen | shaded colour, unused | line colour, unused        (sRGB 0..255)
// Stored and lit colour differ only for `gloss` and `shine`, which would otherwise look like their neighbours. Shades are rows too: a
// place that is always in shade is stored in its shaded colour and must not get darker still.
#define IM_BODY_ROWS 25
static const float4 IM_BODY[IM_BODY_ROWS * 4] = {
    float4( 38,  34,  48, 0.0), float4( 38,  34,  48, 0.0), float4( 32,  27,  40, 0), float4( 27,  18,  35, 0), // cloth: hoodie, underskirt
    float4( 52,  26,  92, 1.0), float4( 42,  31,  56, 1.0), float4( 27,  21,  36, 0), float4( 12,   8,  18, 0), // gloss: shoes, straps
    float4(206, 195, 205, 1.0), float4(206, 195, 205, .52), float4(156, 144, 158, 0), float4( 90,  79,  93, 0), // silver: belt, studs, bell
    float4(251, 171, 211, 0.0), float4(251, 171, 211, 0.0), float4(236, 128, 186, 0), float4(123,  56,  98, 0), // rose: skirt, bodice
    float4(236, 128, 186, 0.0), float4(236, 128, 186, 0.0), float4(230, 122, 180, 0), float4(123,  56,  98, 0), // rose in shade
    float4(252, 116, 173, 0.0), float4(252, 116, 173, 0.0), float4(197,  75, 129, 0), float4( 96,  42,  63, 0), // stocking
    float4(230,  97, 148, 0.0), float4(230,  97, 148, 0.0), float4(200,  78, 127, 0), float4(107,  41,  66, 0), // sleeve
    float4(219,  90, 144, 0.0), float4(219,  90, 144, 0.0), float4(202,  74, 130, 0), float4(123,  52,  96, 0), // lining of the skirt
    float4(200,  75, 129, 0.0), float4(200,  75, 129, 0.0), float4(198,  74, 128, 0), float4(107,  41,  66, 0), // sleeve and stocking in shade
    float4(195,  52, 120, 0.0), float4(195,  52, 120, 0.0), float4(178,  36, 112, 0), float4( 60,  10,  36, 0), // heart: cups, bows, tail
    float4(162,  48,  96, 0.0), float4(162,  48,  96, 0.0), float4(149,  28,  84, 0), float4(109,  18,  57, 0), // hood lining
    float4(200, 140, 214, 0.0), float4(200, 140, 214, 0.0), float4(188, 106, 203, 0), float4( 79,  52,  82, 0), // light stripe
    float4(181, 105, 197, 0.0), float4(181, 105, 197, 0.0), float4(150,  70, 170, 0), float4( 71,  38,  76, 0), // dark stripe
    float4(157,  91, 175, 0.0), float4(157,  91, 175, 0.0), float4(142,  75, 160, 0), float4( 87,  38,  93, 0), // violet: sleeve, bow
    float4(132,  67, 149, 0.0), float4(132,  67, 149, 0.0), float4(132,  67, 149, 0), float4( 87,  38,  93, 0), // violet in shade
    float4(254, 236, 228, 0.0), float4(254, 236, 228, 0.0), float4(228, 176, 173, 0), float4( 74,  46,  45, 0), // skin
    float4(241, 206, 200, 0.0), float4(241, 206, 200, 0.0), float4(227, 174, 171, 0), float4( 74,  46,  45, 0), // skin between the two: else silver is nearest
    float4(228, 176, 173, 0.0), float4(228, 176, 173, 0.0), float4(226, 172, 169, 0), float4( 74,  46,  45, 0), // skin in shade
    float4(177, 181, 197, 0.0), float4(177, 181, 197, 0.0), float4(165, 170, 190, 0), float4( 41,  42,  60, 0), // frill in shade
    float4(210, 212, 222, 0.0), float4(210, 212, 222, 0.0), float4(177, 181, 197, 0), float4( 51,  53,  66, 0), // frill
    float4(250, 250, 252, 0.0), float4(250, 250, 252, 0.0), float4(190, 193, 208, 0), float4( 65,  66,  70, 0), // white
    float4(255,  88, 170, 0.0), float4(255,  88, 170, 0.0), float4(240,  80, 160, 0), float4(117,  17,  60, 0), // buckle
    float4(123,  56,  98, 0.0), float4(123,  56,  98, 0.0), float4(115,  50,  92, 0), float4( 80,  36,  62, 0), // lines on rose
    float4( 90,  79,  93, 0.0), float4( 90,  79,  93, 0.0), float4( 82,  72,  85, 0), float4( 60,  52,  62, 0), // lines on silver
    float4( 10,   8,  12, 0.0), float4( 10,   8,  12, 0.0), float4( 10,   8,  12, 0), float4( 10,   8,  12, 0), // black line
};
#define IM_HAIR_ROWS 13
static const float4 IM_HAIR[IM_HAIR_ROWS * 4] = {
    float4(252, 198, 209, 0.0), float4(252, 198, 209, 0.0), float4(227, 158, 180, 0), float4( 87,  60,  63, 0), // hair
    float4(226, 159, 180, 0.0), float4(226, 159, 180, 0.0), float4(224, 152, 176, 0), float4( 87,  60,  63, 0), // hair in shade
    float4(224, 137, 171, 0.0), float4(224, 137, 171, 0.0), float4(222, 134, 168, 0), float4( 87,  60,  63, 0), // hair, deep shade
    float4(255, 228, 180, 0.0), float4(252, 198, 209, 1.0), float4(227, 158, 180, 0), float4( 87,  60,  63, 0), // shine: the streak on the fringe
    float4(144, 113, 152, 0.0), float4(144, 113, 152, 0.0), float4( 93,  62, 103, 0), float4( 60,  42,  60, 0), // violet strand
    float4( 93,  62, 103, 0.0), float4( 93,  62, 103, 0.0), float4( 90,  59, 100, 0), float4( 60,  42,  60, 0), // violet in shade
    float4( 41,  30,  54, 0.0), float4( 41,  30,  54, 1.0), float4( 17,   8,  34, 0), float4( 17,   8,  30, 0), // clip
    float4(211, 201, 213, 0.0), float4(211, 201, 213, 0.5), float4(142, 122, 149, 0), float4( 87,  60,  63, 0), // silver clip
    float4(197,  52, 129, 0.0), float4(197,  52, 129, 1.0), float4(166,  20,  90, 0), float4( 87,  20,  50, 0), // red clip
    float4(254, 251, 253, 0.0), float4(254, 251, 253, 0.0), float4(228, 223, 227, 0), float4( 87,  60,  63, 0), // horn
    float4(251, 163, 189, 0.0), float4(251, 163, 189, 0.0), float4(227, 106, 157, 0), float4( 87,  60,  63, 0), // tip of the horn
    float4(191, 121, 142, 0.0), float4(191, 121, 142, 0.0), float4(188, 118, 139, 0), float4( 87,  60,  63, 0), // inside
    float4(170,  87, 120, 0.0), float4(170,  87, 120, 0.0), float4(160,  80, 112, 0), float4( 87,  60,  63, 0), // lines
};
#define IM_HEAD_ROWS 9
static const float4 IM_HEAD[IM_HEAD_ROWS * 4] = {
    float4(254, 235, 225, 0.0), float4(254, 235, 225, 0.0), float4(233, 197, 188, 0), float4(129,  59,  55, 0), // skin
    float4(252, 205, 197, 0.0), float4(252, 205, 197, 0.0), float4(233, 196, 188, 0), float4(129,  59,  55, 0), // blush
    float4(233, 197, 188, 0.0), float4(233, 197, 188, 0.0), float4(231, 193, 184, 0), float4(129,  59,  55, 0), // skin in shade
    float4(255, 254, 255, 0.0), float4(255, 254, 255, 0.0), float4(203, 202, 203, 0), float4(129,  59,  55, 0), // white of the eye
    float4(203, 202, 203, 0.0), float4(203, 202, 203, 0.0), float4(203, 202, 203, 0), float4(129,  59,  55, 0), // the same in shade
    float4(203, 107, 106, 0.0), float4(203, 107, 106, 0.0), float4(139,  69,  67, 0), float4(129,  59,  55, 0), // mouth
    float4(120,  73,  73, 0.0), float4(120,  73,  73, 0.0), float4(110,  66,  66, 0), float4( 90,  40,  40, 0), // line
    float4( 60,  25,  35, 0.0), float4( 60,  25,  35, 0.0), float4( 60,  25,  35, 0), float4( 60,  25,  35, 0), // lash
    float4(190, 110, 175, 0.0), float4(190, 110, 175, 0.0), float4(190, 110, 175, 0), float4(129,  59,  55, 0), // iris
};

struct ImPaint
{
    float3 lit, shade, edge;
    float metal, sheen;
};

ImPaint im_paint(float3 stored)
{
    ImPaint p;
    p.lit = p.shade = p.edge = 0.0;
    p.metal = p.sheen = 0.0;
    float3 at = sl_to_stored(stored) * 255.0;
    float least = 1e9;
    [loop]
    for (uint i = 0u; i < IM_ROWS; ++i)
    {
        float3 off = (at - IM_TABLE[i * 4u].rgb) / 255.0;
        least = min(least, dot(off, off));
    }
    float total = 0.0;
    [loop]
    for (uint k = 0u; k < IM_ROWS; ++k)
    {
        float4 key = IM_TABLE[k * 4u], lit = IM_TABLE[k * 4u + 1u], shade = IM_TABLE[k * 4u + 2u], edge = IM_TABLE[k * 4u + 3u];
        float3 off = (at - key.rgb) / 255.0;
        float w = exp(-600.0 * (dot(off, off) - least));
        float3 base = max(sl_to_linear(key.rgb / 255.0), 1e-4);
        p.lit += w * sl_to_linear(lit.rgb / 255.0) / base;
        p.shade += w * sl_to_linear(shade.rgb / 255.0) / base;
        p.edge += w * sl_to_linear(edge.rgb / 255.0);
        p.metal += w * key.a;
        p.sheen += w * lit.a;
        total += w;
    }
    p.lit *= stored / total;
    p.shade *= stored / total;
    p.edge /= total;
    p.metal /= total;
    p.sheen /= total;
    return p;
}

// ---- light --------------------------------------------------------------------------------------------------------

// The lobby lights her almost from the front, a little from the upper left.
static const float3 IM_KEY = float3(-0.26, 0.36, 0.90);

// 0 in shade, 1 lit, for a threshold of one half: `ShadingCurve_Width` 0.25 around the place where the surface is side-on to the light.
float im_lit(float3 n, float bias)
{
    float x = 0.5 * dot(n, normalize(IM_KEY)) + 0.5 + bias;
    return lerp(1.0, smoothstep(0.375, 0.625, x), IRONMOUSE_SHADE);
}

// SpecularHighlight_{Size, Hardness, CameraFacing_Blend, LockedZVector}
float im_shine(float3 n, float3 v, float size, float hardness, float facing, float locked)
{
    float3 key = normalize(IM_KEY);
    float x = saturate(lerp(dot(normalize(float3(key.xy, locked * key.z)), reflect(-v, n)), dot(n, v), facing));
    return saturate((1.0 - (1.0 - x) / size) / (1.0 - hardness)) * IRONMOUSE_SHINE;
}

// Metal is the paint in three steps by how much it faces the camera: one third, two thirds, all of it. Metallic_Roughness 0.812.
float im_metal(float nv)
{
    float x = 3.0 * pow(clamp(nv, 0.05, 1.0), 2.2); // never 0: a normal that faces away would be black
    float at = max((frac(x) - 0.812) / 0.188, 0.5);
    return saturate((ceil(x) + 0.5 * cos(6.2832 * at) + 0.5) / 3.0);
}

// ---- outline -----------------------------------------------------------------------------------------------------

// Fortnite draws a second, slightly larger body behind her. This pass can only repaint her own pixels, so the line lies
// inside the silhouette: 1 where a circle of the line's width reaches something at least `gap` metres further back than the
// surface itself would be there.
float im_outline(uint2 px, float sceneD, float thin, float gap)
{
    float z = cm_linearize_depth(sceneD);
    float cm = sl_pixels_per_cm(z);
    // LineThickness near, 1.2 cm from 10.5 m on, times 0.9 of the painted width
    float radius = 0.9 * lerp(thin, 1.2, saturate((z - 0.5) / 10.0)) * cm * IRONMOUSE_OUTLINE;
    if (IRONMOUSE_OUTLINE <= 0.0)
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

// Fortnite sends its result through the inverse of its tone curve, so the screen shows the paints as they were picked.
// The same here for 1 - exp(-0.8 x), the curve of the offline preview; the game's own is still to be compared.
void im_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, IRONMOUSE_SATURATION), 0.0);
    color *= 1.0 - (1.0 - IRONMOUSE_WHITE) * min(color, 1.0);
    color = -log(1.0 - min(color, 0.97)) / 0.8;
    HdrColorOut[px] = float4(color * (IRONMOUSE_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

// Everything made of the body's material: hoodie, skirt, legs, tail. `stored` is the texel; read it before the camera is solved, or
// Proton's D3DCompile leaves the piece black.
void im_body(uint2 px, float3 stored)
{
    float sceneD;
    if (!cm_is_my_pixel(px, sceneD))
    {
        return;
    }
    ImPaint p = im_paint(stored);
    float3 n = normalize(sl_view_normal(px, sceneD));
    float3 view = cm_view_dir(px, sceneD);
    float lit = im_lit(n, 0.08);
    float3 c = lerp(p.shade, p.lit, lit);
    c *= lerp(1.0, im_metal(dot(n, view)), p.metal);
    float shine = im_shine(n, view, 0.394, 0.2, 0.754, 0.6);
    float sheen = saturate(p.sheen * shine * 4.18 * lerp(0.2, 0.281, lit));
    c = saturate(c + sheen * lerp(1.0, p.lit, 0.976));
    c = lerp(c, p.edge, im_outline(px, sceneD, 0.20, 0.008));
    im_write(px, c);
}

#endif
