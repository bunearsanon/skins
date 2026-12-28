// Fortnite's Character_RaspberryPaw_Gummy (Kawaii Team Leader) for VODKA's custom materials (cs_5_1, `replace_uber`).
//
// Her look is a painted one: every place has a lit colour, a shaded colour, a drawn line and a threshold that says how
// easily it falls into shade. The formulas follow the compiled shaders of her materials (M_AnimeShader_2023 family and the
// "Comic" one of the Super Level); the numbers are those of her material instances. Only the lights are ours, as a custom
// material does not know the lobby's.
//
// A profile's `rim_power` in shader.toml is no rim: it is the number of its palette in kawaii_paints.hlsli.
#ifndef KAWAII
#define KAWAII
#include "smooth_light.hlsli"
#include "kawaii_settings.hlsli"
#include "kawaii_paints.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- what is chosen in the menu ------------------------------------------------------------------------------------
// EnvState[19], the pack's own word: bits 0-1 style (Kawaii, Dark Kawaii, Kigurumi), 2-3 shading (Cel, Outlined Gradient,
// Gradient), 4 Super Level. The upper body writes its style, two hidden grains the rest (kawaii_switch.hlsl). All zero, the
// state before anything has written it, is the default look.
#define KT_CEL 0u
#define KT_OUTLINED 1u
#define KT_GRADIENT 2u

uint kt_style() { return EnvState[19] & 3u; }
uint kt_shading() { return (EnvState[19] >> 2u) & 3u; }
bool kt_comic() { return ((EnvState[19] >> 4u) & 1u) != 0u; }

// ---- texture code, shared with paint.py, which reads the numbers from here --------------------------------------------
// The texture holds no colours but which paint a place has and its threshold. v is the largest channel, sRGB-coded:
//   v >= FLOOR   threshold = (v - FLOOR) / (1 - FLOOR) * SPAN
//   below        a drawn line, solid at LINE
// The channels divided by the largest, in linear light, are a point on the surface of the colour cube: its corners are seven
// paints, places between are mixtures.
static const float KT_FLOOR = 0.42;
static const float KT_LINE = 0.16;
static const float KT_SPAN = 0.60;

struct KtPaint
{
    float3 lit, shade, ink, sheen;
    float4 region; // skin, accent, armour, dark
    float gloss, metal, glow, rim;
    float solid;  // drawn lines stay black in the gradient looks, too
    float2 curve; // width and bias of the step from lit to shade
};

float3 kt_rgb(uint c)
{
    return sl_to_linear(float3(uint3(c >> 16u, c >> 8u, c) & 255u) / 255.0);
}

float kt_six(uint what, uint at)
{
    return float((what >> at) & 63u) / 63.0;
}

KtPaint kt_paint(float3 corner, uint palette)
{
    KtPaint p;
    p.lit = p.shade = p.ink = 0.0;
    p.region = 0.0;
    p.gloss = p.metal = p.glow = p.rim = p.solid = 0.0;
    p.curve = 0.0;
    uint row = 8u * (min(max(palette, 1u), uint(KT_PALETTES)) - 1u);
    float sum = 0.0;
    [loop]
    for (uint k = 1u; k < 8u; ++k)
    {
        float3 bit = float3(k & 1u, (k >> 1u) & 1u, k >> 2u);
        float3 near = lerp(1.0 - corner, corner, bit);
        float w = near.x * near.y * near.z;
        uint3 e = KT_TABLE[row + k];
        p.lit += w * kt_rgb(e.x);
        p.shade += w * kt_rgb(e.y);
        uint r = e.z & 3u;
        p.region += w * float4(r == 0u ? 1.0 : 0.0, r == 1u ? 1.0 : 0.0, r == 2u ? 1.0 : 0.0, r == 3u ? 1.0 : 0.0);
        p.gloss += w * kt_six(e.z, 2u);
        p.metal += w * kt_six(e.z, 8u);
        p.glow += w * kt_six(e.z, 14u);
        p.rim += w * kt_six(e.z, 20u);
        // ShadingCurve_Width / _Bias of body, hair, hood and helmet
        uint kind = e.z >> 26u;
        p.curve += w * (kind == 0u ? float2(0.08, 0.0) : kind == 1u ? float2(0.3576, 0.035) : kind == 2u ? float2(0.25, 0.15) : float2(0.30, 0.15));
        sum += w;
    }
    float scale = 1.0 / max(sum, 1e-3);
    p.lit *= scale;
    p.shade *= scale;
    p.region *= scale;
    p.curve *= scale;
    p.ink = p.lit * (float(KT_TABLE[row].x) / 255.0); // Dynamic_DFLColor_Darkening, only Dark Kawaii has one
    p.sheen = KT_TABLE[row].x > 0u ? float3(0.402, 0.337, 0.651) : float3(0.863, 0.863, 0.311); // Specular_Color of the hair
    return p;
}

float3 kt_albedo(uint2 px)
{
    return max(SavedAlbedo.Load(int3(px, 0)).rgb, 0.0);
}

float kt_top(float3 c)
{
    return max(max(c.r, c.g), max(c.b, 1e-6));
}

// Place on the colour cube. BC1 stores green finer than red and blue, so a full channel can come back as 0.92.
float3 kt_corner(float3 albedo, float top)
{
    return saturate((albedo / top - 0.04) / 0.86);
}

float kt_threshold(float v)
{
    return saturate((v - KT_FLOOR) / (1.0 - KT_FLOOR)) * KT_SPAN;
}

// 1 where a line is drawn.
float kt_drawn(float v)
{
    return 1.0 - smoothstep(KT_LINE + 0.02, KT_FLOOR - 0.04, v);
}

// ---- light --------------------------------------------------------------------------------------------------------

// View space. The lobby lights her almost from the front, a little from the upper left.
static const float3 KT_KEY = float3(-0.30, 0.42, 0.86);

// 0 in shade, 1 lit. `threshold` 0.5 puts the edge where the surface is side-on to the light, more lets it go further.
float kt_lit(float3 n, float threshold, float2 curve)
{
    float half_light = 0.5 * dot(n, normalize(KT_KEY));
    float x = lerp(1.0 - (1.0 - threshold) * 2.0 * (0.5 - half_light), 2.0 * threshold * (half_light + 0.5), step(threshold, 0.5));
    x += 0.5 * curve.x * curve.y;
    return lerp(1.0, smoothstep(0.5 - 0.5 * curve.x, 0.5 + 0.5 * curve.x, x), KAWAII_SHADE);
}

float kt_shine(float3 n, float3 v, float size, float hardness, float facing, float locked)
{
    float3 key = normalize(KT_KEY);
    float x = lerp(dot(normalize(float3(key.xy, locked * key.z)), reflect(-v, n)), dot(n, v), facing);
    return saturate((1.0 - abs(x - 1.0) / size) / (1.0 - hardness)) * KAWAII_GLOSS;
}

// Metal in three steps by how much it faces the camera (MetalBands).
float kt_bands(float nv)
{
    float x = 3.0 * pow(saturate(nv), 2.2);
    return (0.5 * cos(max(saturate((frac(x) - 0.1) / 0.9), 0.5) * 6.2832) + 0.5 + floor(x)) / 3.0;
}

// ---- outline and edge light ---------------------------------------------------------------------------------------

// Fortnite draws a second, slightly larger body behind her. This pass can only repaint her own pixels, so the line lies
// inside the silhouette: 1 where a circle of the line's width reaches something at least `gap` metres further back than the
// surface itself would be there.
float kt_outline(uint2 px, float sceneD, float gap)
{
    if (KAWAII_OUTLINE <= 0.0 || kt_shading() == KT_GRADIENT)
    {
        return 0.0;
    }
    float z = cm_linearize_depth(sceneD);
    float cm = sl_pixels_per_cm(z);
    float radius = 0.9 * lerp(0.15, 1.0, saturate((z - 0.5) / 10.0)) * cm * KAWAII_OUTLINE;
    float strength = smoothstep(0.35, 1.0, radius); // from far away a whole pixel would be a black figure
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
    return smoothstep(0.06, 0.30, behind / 16.0) * strength; // half of the circle is outside at the very edge
}

// 1 along the silhouette, `width` centimetres wide.
float kt_edge(uint2 px, float sceneD, float3 n, float width)
{
    float z = cm_linearize_depth(sceneD);
    float2 way = float2(n.x, -n.y) / max(length(n.xy), 1e-3) * clamp(width * sl_pixels_per_cm(z), 1.0, 24.0);
    int2 to = clamp(int2(round(float2(px) + way)), int2(0, 0), int2(RenderWidth - 1u, RenderHeight - 1u));
    float d = SceneDepth.Load(int3(to, 0));
    return (!cm_is_geometry_depth(d) || cm_linearize_depth(d) > z + 0.03) && length(n.xy) > 0.55 ? 1.0 : 0.0;
}

// Two-tone rim light: warm white from the left, cyan from the right.
float3 kt_rim(uint2 px, float sceneD, float3 n)
{
    float edge = kt_edge(px, sceneD, n, 0.55) * KAWAII_RIM;
    return edge * (smoothstep(0.35, 0.65, -n.x) * float3(0.95, 0.62, 0.42) + smoothstep(0.45, 0.75, n.x) * float3(0.02, 0.48, 0.60));
}

// ---- Super Level --------------------------------------------------------------------------------------------------

// The paints of the comic look replace hers by region.
void kt_comic_paint(inout KtPaint p)
{
    p.lit = p.region.x * float3(0.9047, 0.7720, 0.7293) + p.region.y * float3(0.3900, 0.0345, 0.0460)
          + p.region.z * float3(0.7749, 0.7668, 0.7507) + p.region.w * float3(0.0180, 0.0180, 0.0180);
    p.shade = p.region.x * float3(0.5656, 0.1666, 0.2292) + p.region.y * float3(0.1900, 0.0120, 0.0170)
            + p.region.z * float3(0.3142, 0.3017, 0.3142) + p.region.w * float3(0.0060, 0.0060, 0.0065);
    p.ink = 0.0;
    p.curve = float2(0.08, 0.0);
    p.metal = p.gloss = p.glow = 0.0;
}

float kt_dots(float2 cm, float pitch, float px_per_cm)
{
    float2 at = float2(cm.x - cm.y, cm.x + cm.y) * 0.7071 / pitch;
    float r = length(frac(at) - 0.5);
    float soft = max(0.75 / (px_per_cm * pitch), 0.02);
    float dot_ = 1.0 - smoothstep(0.18 - soft, 0.18 + soft, r);
    return lerp(dot_, 0.102, smoothstep(0.25, 0.6, soft)); // too fine for the screen: its average
}

// Dots on what is lit and strokes in the shade. Fortnite pins the pattern to a plane that turns with the camera and goes
// through her; here it is pinned to the screen at her distance.
void kt_comic_pattern(uint2 px, float sceneD, inout KtPaint p)
{
    float z = cm_linearize_depth(sceneD);
    float far = asfloat(EnvState[18]) > 0.0 ? asfloat(EnvState[18]) : z;
    float scale = sl_pixels_per_cm(far);
    float coarse = 1.0 / (1.0 - 0.5 * saturate((far - 1.0) / 4.0)); // half as many from 5 m on
    float2 cm = (float2(px) + 0.5 - 0.5 * float2(RenderWidth, RenderHeight)) / scale;
    float light = kt_dots(cm, 0.76 * coarse, scale) * lerp(0.65, 1.0, p.region.x) * (1.0 - p.region.w);
    p.lit *= lerp(1.0, 0.592, light * KAWAII_COMIC);
    float dark = kt_dots(cm, 0.95 * coarse, scale) * 0.65 * p.region.w;
    p.lit = lerp(p.lit, float3(0.08, 0.085, 0.095), dark * KAWAII_COMIC);
    // Strokes along one diagonal, each with a width of its own that swells and thins
    float across = (cm.x * 0.7317 + cm.y * 0.6816) / (0.71 * coarse), along = (cm.y * 0.7317 - cm.x * 0.6816) / (0.71 * coarse);
    float seed = frac(sin(floor(across) * 12.9898) * 43758.5453);
    float width = 0.4 * (1.0 + 0.65 * ((sin(along * 0.21 + seed * 6.2832) * 0.14 + 0.86) * (seed * 1.24 + 0.38) - 1.0));
    float soft = max(0.75 / (scale * 0.71 * coarse), 0.03);
    float stroke = 1.0 - smoothstep(0.5 * width - soft, 0.5 * width + soft, abs(frac(across) - 0.5));
    stroke = lerp(stroke, 0.4, smoothstep(0.3, 0.7, soft));
    p.shade = lerp(p.shade, min(p.shade, 0.001), saturate(1.4 * stroke) * lerp(1.0, 0.4, p.region.x) * KAWAII_COMIC);
}

// ---- a pixel ------------------------------------------------------------------------------------------------------

// The colour of a surface with paint `p`. `drawn` is a line of the texture.
float3 kt_shade(uint2 px, float sceneD, KtPaint p, float threshold, float drawn, bool comic)
{
    float3 n = normalize(sl_view_normal(px, sceneD));
    float3 view = cm_view_dir(px, sceneD);
    float nv = saturate(dot(n, view));
    uint shading = kt_shading();
    float outline = kt_outline(px, sceneD, 0.008);
    float3 c;
    if (shading == KT_CEL)
    {
        float lit = kt_lit(n, 0.05 + 0.95 * threshold, p.curve);
        c = lerp(p.shade, p.lit, lit);
        c *= lerp(1.0, 0.3 + kt_bands(nv), p.metal);
        // Specular highlight: on the hair a wide painted one, elsewhere small
        float hair = saturate((p.curve.x - 0.30) / 0.05) * p.region.w;
        c += p.gloss * lerp(kt_shine(n, view, 0.4, 0.2, 0.6, 0.286) * 1.057 * lerp(0.2, 1.5, lit) * p.lit,
                            kt_shine(n, view, 0.8, 0.2, 0.5, 0.286) * 0.87 * lerp(0.2, 0.7, lit) * p.sheen, hair);
        c = lerp(c, p.ink, drawn);
        if (comic)
        {
            float edge = (1.0 - nv) > 0.737 ? 1.0 : 0.0; // RimExponent 6 over a band at 0.16
            c = lerp(c, lerp(float3(0.469, 0.009, 0.027), 0.853, lit), edge * KAWAII_RIM * (1.0 - 0.9 * p.region.w));
        }
        else
        {
            c += kt_rim(px, sceneD, n) * lerp(0.25, 1.0, p.rim) * (1.0 - drawn);
        }
    }
    else
    {
        // PBR_Shading: one paint, light that runs softly over it, lines a fifth as deep, no two-tone rim.
        float open = lerp(0.62, 1.0, smoothstep(0.0, 0.5, threshold)); // stands in for the painted occlusion
        float key = smoothstep(0.28, 1.0, 0.5 * dot(n, normalize(SL_KEY)) + 0.5) * open;
        float3 base = lerp(p.lit, p.shade, 0.1);
        if (comic)
        {
            base = lerp(p.lit * 0.8, p.shade, 1.0 - kt_lit(n, 0.05 + 0.95 * threshold, p.curve));
        }
        base = lerp(base, lerp(0.2 * base, p.ink, p.solid), lerp(0.85, 1.0, p.solid) * drawn);
        // Epic's picture of this look: a third more light than the paint where she faces it, deep and warm where not
        float3 light = lerp(float3(0.20, 0.17, 0.19), float3(1.28, 1.24, 1.24), key);
        c = base * light * (1.0 - 0.75 * p.metal);
        float3 h = normalize(normalize(SL_KEY) + view);
        float hair = saturate((p.curve.x - 0.30) / 0.05) * p.region.w;
        c += (pow(saturate(dot(n, h)), 14.0) * 0.10 + pow(saturate(dot(n, h)), 60.0) * lerp(0.06, 0.22, max(hair, p.gloss))) * open * (1.0 - p.metal);
        c += hair * p.gloss * 0.35 * smoothstep(0.35, 0.8, key) * p.sheen;
        c += p.metal * base * sl_studio(reflect(-view, n)) * 1.25;
        c += sl_outline(px, sceneD, n) * smoothstep(0.55, 0.8, 1.0 - nv) * sl_back_light(n) * float3(0.20, 0.22, 0.26) * KAWAII_RIM;
    }
    float3 shine = p.glow * p.lit * KAWAII_GLOW * (shading == KT_CEL ? 1.0 : 0.6);
    c += shine;
    cm_mark_added_glow(px, shine * (1.0 - outline), c);
    return lerp(c, p.lit * 0.01, outline);
}

// Fortnite sends its result through the inverse of its tone curve, so the screen shows the paints as they were picked.
// The same here for 1 - exp(-0.8 x), the curve of the offline preview; the game's own is still to be compared.
void kt_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, KAWAII_SATURATION), 0.0);
    float3 over = max(color - 1.0, 0.0);
    color *= 1.0 - (1.0 - KAWAII_WHITE) * min(color, 1.0);
    color = -log(1.0 - min(color, 0.95)) / 0.8 + over;
    HdrColorOut[px] = float4(color * (KAWAII_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

// Everything but the head: read the paint of a pixel and shade it.
void kt_piece(uint2 px, float sceneD, float3 albedo, uint palette)
{
    float top = kt_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    KtPaint p = kt_paint(kt_corner(albedo, top), palette);
    bool comic = kt_comic();
    if (comic)
    {
        kt_comic_paint(p);
        kt_comic_pattern(px, sceneD, p);
    }
    kt_write(px, kt_shade(px, sceneD, p, kt_threshold(v), kt_drawn(v), comic));
}

uint kt_palette()
{
    return uint(cm_profile().rim_power + 0.5);
}

#endif
