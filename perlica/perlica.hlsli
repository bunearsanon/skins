// Fortnite's Character_GraphShook (Perlica) as a custom material (cs_5_1, `replace_uber`).
// Included by pl_{head,hair,coat,dress,legs}.hlsl, which say with PL_PIECE whose paints they have.
//
// The formulas follow the compiled base pass of M_AnimeShader_2023, the numbers are those of her three material instances. Only the
// direction of the light is ours: a custom material does not know the lobby's.
#ifndef PERLICA
#define PERLICA
#include "smooth_light.hlsli"
#include "perlica_settings.hlsli"

#define PL_HEAD 0
#define PL_HAIR 1
#define PL_COAT 2
#define PL_DRESS 3
#define PL_LEGS 4
#include "perlica_tables.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- paints --------------------------------------------------------------------------------------------------------
// Fortnite paints every place twice, lit and shaded. The texture here holds the lit colour, and the rest follows from it:
// prepare.py fits PL_TABLE to Epic's pictures.

struct PlPaint
{
    float3 lit, shade; // linear
    float metal, sheen, edge, glow;
};

PlPaint pl_paint(float3 stored)
{
    float3 at = saturate(sl_to_stored(stored));
    float4 shade = 0.0, own = 0.0;
    float metal = 0.0, glow = 0.0, total = 0.0;
    [loop]
    for (uint i = 0u; i < PL_ROWS; ++i)
    {
        float4 key = PL_TABLE[i * 4u];
        float3 d = at - key.rgb;
        float w = 1e-4 / (dot(d, d) + 2e-4);
        w = w * w * w;
        shade += w * PL_TABLE[i * 4u + 1u];
        own += w * PL_TABLE[i * 4u + 2u];
        glow += w * PL_TABLE[i * 4u + 3u].x;
        metal += w * key.a;
        total += w;
    }
    shade /= total;
    own /= total;
    metal /= total;
#if PL_PIECE != PL_HEAD
    // Grey metal is stored a little greener than it is, `TAG` in prepare.py. Among greys that alone tells metal from cloth; between two rows the
    // table took off only half of it. Coloured metal (the blue on the coat) stays with the table.
    float green = at.g - 0.5 * (at.r + at.b);
    float neutral = 1.0 - smoothstep(0.06, 0.11, abs(at.r - at.b));
    float tagged = smoothstep(0.035, 0.065, green) * (1.0 - smoothstep(0.16, 0.20, green));
    float3 untag = (float3(0.055, -0.065, 0.055) * tagged - own.rgb) * neutral;
    own.rgb += untag;
    shade.rgb += untag;
    metal = lerp(metal, tagged, neutral);
#endif
    PlPaint p;
    p.lit = sl_to_linear(saturate(at + own.rgb));
    p.shade = sl_to_linear(saturate(at + shade.rgb));
    p.metal = saturate(metal);
    p.sheen = saturate(shade.a);
    p.edge = saturate(own.a);
    p.glow = saturate(glow / total);
#if PL_PIECE == PL_LEGS
    // The painted folds at the knees are as dark as the shoes, and the table wavered between the two from texel to texel. The hue tells them
    // apart: blue is 0.74 to 0.84 of red all over the tights, equal to it on the shoes, a fifth of it on the yellow tube.
    float warm = 1.0 - at.b / max(at.r, 0.02);
    float tights = smoothstep(0.07, 0.15, warm) * (1.0 - smoothstep(0.35, 0.55, warm)) * smoothstep(0.12, 0.18, at.r);
    float3 dim = at * saturate(float3(0.735, 0.760, 0.760) + 0.9 * max(0.39 - at.r, 0.0));
    p.shade = lerp(p.shade, sl_to_linear(dim), tights);
    p.sheen *= 1.0 - tights;
    p.edge = lerp(p.edge, 1.0, tights);
#endif
    return p;
}

// ---- light --------------------------------------------------------------------------------------------------------

// The lobby lights her almost from the front, a little from the upper left.
static const float3 PL_KEY = float3(-0.26, 0.36, 0.90);

// 0 in shade, 1 lit, for a threshold of one half: `ShadingCurve_Width` around the place where the surface is side-on to the light.
float pl_lit(float3 n, float width)
{
    float x = 0.5 * dot(n, normalize(PL_KEY)) + 0.5;
    return lerp(1.0, smoothstep(0.5 - 0.5 * width, 0.5 + 0.5 * width, x), PERLICA_SHADE);
}

// SpecularHighlight_{Size, Hardness, CameraFacing_Blend}; LockedZVector is 0 on all of her
float pl_shine(float3 n, float3 v, float size, float hardness, float facing)
{
    float x = saturate(lerp(dot(normalize(float3((normalize(PL_KEY) + v).xy, 1e-4)), n), dot(n, v), facing));
    return saturate((1.0 - (1.0 - x) / size) / (1.0 - hardness)) * PERLICA_SHINE;
}

// Metal is the paint in three steps by how much it faces the camera: one third, two thirds, all of it.
float pl_metal(float nv, float roughness)
{
    float x = 3.0 * pow(clamp(nv, 0.05, 1.0), 2.2); // never 0: a normal that faces away would be black
    float at = max((frac(x) - roughness) / (1.0 - roughness), 0.5);
    return saturate((ceil(x) + 0.5 * cos(6.2832 * at) + 0.5) / 3.0);
}

// The sheer tights: RimLight_{FresnelExponent 0.576, Min 0.0928, Max 0.5824} towards black, of which `AdditiveBlend` leaves a tenth
float pl_tights(float nv)
{
    return saturate((pow(max(1.0 - saturate(nv), 1e-4), 0.576) - 0.0928) / 0.4896) * 0.9 * PERLICA_TIGHTS;
}

// ---- outline -----------------------------------------------------------------------------------------------------

// Fortnite draws a second, slightly larger body behind her. This pass can only repaint her own pixels, so the line lies
// inside the silhouette: 1 where a circle of the line's width reaches something at least `gap` metres further back than the
// surface itself would be there.
float pl_outline(uint2 px, float sceneD, float far, float gap)
{
    if (PERLICA_OUTLINE <= 0.0)
    {
        return 0.0;
    }
    float z = cm_linearize_depth(sceneD);
    float cm = sl_pixels_per_cm(z);
    // LineThickness 0.1 cm near, `far` from 10.5 m on
    float radius = lerp(0.1, far, saturate((z - 0.5) / 10.0)) * cm * PERLICA_OUTLINE;
    // From far away a whole pixel would be a black figure.
    float strength = smoothstep(0.25, 0.8, radius);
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
void pl_write(uint2 px, float3 color, float glow)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, PERLICA_SATURATION), 0.0);
    color *= 1.0 - (1.0 - PERLICA_WHITE) * min(color, 1.0);
    color = -log(1.0 - min(color, 0.97)) / 0.8;
    color *= lerp(1.0, PERLICA_GLOW, glow);
    cm_mark_glow(px, glow);
    HdrColorOut[px] = float4(color * (PERLICA_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

// `stored` is the texel; read it before the camera is solved, or Proton's D3DCompile leaves the piece black.
void pl_pixel(uint2 px, float3 stored)
{
    float sceneD;
    if (!cm_is_my_pixel(px, sceneD))
    {
        return;
    }
    PlPaint p = pl_paint(stored);
    float3 n = normalize(sl_view_normal(px, sceneD));
    float3 view = cm_view_dir(px, sceneD);
    float nv = dot(n, view);
#if PL_PIECE == PL_HEAD
    float lit = pl_lit(n, 0.1);
    float3 c = lerp(p.shade, p.lit, lit);
    // The eyes are metal with a bias in Fortnite, and a normal map that is not here tilts them through its steps: 0.46 to 1.46 times the
    // paint. The mean of it, measured in the recording.
    c *= lerp(1.0, PERLICA_EYES, p.metal);
    float sheen = saturate(p.sheen * pl_shine(n, view, 0.69, 0.33, 0.0) * lerp(0.2, 1.0, lit));
    c = saturate(c + sheen * p.lit);
    c = lerp(c, float3(0.456, 0.175, 0.114), pl_outline(px, sceneD, 0.1, 0.025));
#elif PL_PIECE == PL_HAIR
    float lit = pl_lit(n, 0.2);
    float3 c = lerp(p.shade, p.lit, lit);
    c *= lerp(1.0, pl_metal(nv, 0.6), p.metal);
    float sheen = saturate(p.sheen * pl_shine(n, view, 0.45, 0.2, 1.0) * lerp(0.2, 0.85, lit));
    c = saturate(c + sheen * p.lit);
    c = lerp(c, float3(0.184, 0.127, 0.093), pl_outline(px, sceneD, 0.5, 0.008));
#else
    float lit = pl_lit(n, 0.2);
    float3 c = lerp(p.shade, p.lit, lit);
    c *= lerp(1.0, pl_metal(nv, 0.617), p.metal);
    float sheen = saturate(p.sheen * pl_shine(n, view, 0.1148, 0.0, 1.0) * 2.463 * lerp(0.2, 1.0, lit));
    c = saturate(c + sheen * lerp(1.0, p.lit, 0.751));
#if PL_PIECE == PL_LEGS
    c *= 1.0 - p.edge * pl_tights(nv);
#endif
    c = lerp(c, p.lit, p.glow);
    // The line is black, and the colour of shaded skin on the arms
#if PL_PIECE == PL_DRESS
    float skin = smoothstep(0.12, 0.25, p.lit.r - p.lit.b) * step(0.45, p.lit.g);
    c = lerp(c, skin * float3(0.456, 0.175, 0.114), pl_outline(px, sceneD, 0.5, 0.008));
#else
    c = lerp(c, 0.0, pl_outline(px, sceneD, 0.5, 0.008) * (1.0 - p.glow));
#endif
#endif
    pl_write(px, c, p.glow);
}

#endif
