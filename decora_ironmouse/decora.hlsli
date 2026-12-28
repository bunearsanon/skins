// Fortnite's Character_FeelUnionMoo (Decora Ironmouse) as a custom material (cs_5_1, `replace_uber`).
// Included by dm_{head,hair,clips,upper,lower,tail}.hlsl, which say with DM_PIECE whose paints they have. Which of the two styles is
// worn comes in as `rim_power` of shader.toml: 1 Decora Ironmouse, 2 Demon Decora.
//
// The formulas follow the compiled base pass of M_AnimeShader_2023, the numbers are those of her six material instances. Only the
// direction of the light is ours: a custom material does not know the lobby's.
#ifndef DECORA
#define DECORA
#include "smooth_light.hlsli"
#include "decora_settings.hlsli"

#define DM_HEAD 0
#define DM_HAIR 1
#define DM_CLIPS 2
#define DM_UPPER 3
#define DM_LOWER 4
#define DM_TAIL 5
#include "decora_tables.hlsli"

// ---- paints --------------------------------------------------------------------------------------------------------
// Fortnite paints every place twice, lit and shaded, plus a colour for its lines. The texture here holds the lit colour, and the rest
// follows from it: prepare.py fits DM_TABLE to Epic's pictures.

struct DmPaint
{
    float3 lit, shade, edge; // linear
    float metal, sheen, rim;
};

bool dm_demon()
{
    return cm_profile().rim_power > 1.5;
}

DmPaint dm_paint(float3 stored)
{
    float3 at = saturate(sl_to_stored(stored));
    uint first = dm_demon() ? 4u * DM_ROWS : 0u;
    float4 off = 0.0, edge = 0.0, own = 0.0;
    float metal = 0.0, total = 0.0;
    [loop]
    for (uint i = 0u; i < DM_ROWS; ++i)
    {
        float4 key = DM_TABLE[first + i * 4u];
        float3 d = at - key.rgb;
        float w = 1e-4 / (dot(d, d) + 2e-4);
        w = w * w * w;
        off += w * DM_TABLE[first + i * 4u + 1u];
        edge += w * DM_TABLE[first + i * 4u + 2u];
        own += w * DM_TABLE[first + i * 4u + 3u];
        metal += w * key.a;
        total += w;
    }
    off /= total;
    edge /= total;
    DmPaint p;
    p.lit = sl_to_linear(saturate(at + own.rgb / total)); // `GLOSS` in prepare.py
    p.shade = sl_to_linear(saturate(at + off.rgb));
    p.edge = sl_to_linear(saturate(edge.rgb));
    p.metal = saturate(metal / total);
    p.sheen = saturate(off.a);
    p.rim = saturate(edge.a);
    return p;
}

// ---- light --------------------------------------------------------------------------------------------------------

// The lobby lights her almost from the front, a little from the upper left.
static const float3 DM_KEY = float3(-0.26, 0.36, 0.90);

// 0 in shade, 1 lit, for a threshold of one half: `ShadingCurve_Width` 0.25 around the place where the surface is side-on to the light.
float dm_lit(float3 n, float bias)
{
    float x = 0.5 * dot(n, normalize(DM_KEY)) + 0.5 + bias;
    return lerp(1.0, smoothstep(0.375, 0.625, x), DECORA_SHADE);
}

// SpecularHighlight_{Size, Hardness, CameraFacing_Blend, LockedZVector}
float dm_shine(float3 n, float3 v, float size, float hardness, float facing, float locked)
{
    float3 key = normalize(DM_KEY);
    float x = saturate(lerp(dot(normalize(float3(key.xy, locked * key.z)), reflect(-v, n)), dot(n, v), facing));
    return saturate((1.0 - (1.0 - x) / size) / (1.0 - hardness)) * DECORA_SHINE;
}

// Metal is the paint in three steps by how much it faces the camera: one third, two thirds, all of it. Metallic_Roughness 0.52.
float dm_metal(float nv)
{
    float x = 3.0 * pow(clamp(nv, 0.05, 1.0), 2.2); // never 0: a normal that faces away would be black
    float at = max((frac(x) - 0.52) / 0.48, 0.5);
    return saturate((ceil(x) + 0.5 * cos(6.2832 * at) + 0.5) / 3.0);
}

// The white stockings fade to white at their edges: RimLight_{FresnelExponent, Min, Max, CameraFacing_Blend}
float dm_rim(float3 n, float3 v)
{
    bool demon = dm_demon();
    float fresnel = pow(max(1.0 - saturate(dot(n, v)), 1e-4), demon ? 3.936 : 2.328);
    float least = demon ? 0.08 : 0.0856, most = demon ? 0.432 : 0.3904;
    float facing = saturate(dot(n, normalize(DM_KEY)));
    return saturate((fresnel - least) / (most - least)) * lerp(facing, 1.0, demon ? 0.0528 : 0.1736) * DECORA_SHINE;
}

// ---- outline -----------------------------------------------------------------------------------------------------

// Fortnite draws a second, slightly larger body behind her. This pass can only repaint her own pixels, so the line lies
// inside the silhouette: 1 where a circle of the line's width reaches something at least `gap` metres further back than the
// surface itself would be there.
float dm_outline(uint2 px, float sceneD, float thin, float gap)
{
    if (DECORA_OUTLINE <= 0.0)
    {
        return 0.0;
    }
    float z = cm_linearize_depth(sceneD);
    float cm = sl_pixels_per_cm(z);
    // LineThickness near, 1.2 cm from 10.5 m on, times 0.9 of the painted width
    float radius = 0.9 * lerp(thin, 1.2, saturate((z - 0.5) / 10.0)) * cm * DECORA_OUTLINE;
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
void dm_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, DECORA_SATURATION), 0.0);
    color *= 1.0 - (1.0 - DECORA_WHITE) * min(color, 1.0);
    color = -log(1.0 - min(color, 0.97)) / 0.8;
    HdrColorOut[px] = float4(color * (DECORA_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

// `stored` is the texel; read it before the camera is solved, or Proton's D3DCompile leaves the piece black.
void dm_pixel(uint2 px, float3 stored)
{
    float sceneD;
    if (!cm_is_my_pixel(px, sceneD))
    {
        return;
    }
    DmPaint p = dm_paint(stored);
    float3 n = normalize(sl_view_normal(px, sceneD));
#if DM_PIECE == DM_HEAD
    float3 c = lerp(p.shade, p.lit, dm_lit(n, 0.0));
    c = lerp(c, p.edge, dm_outline(px, sceneD, 0.15, 0.025));
#else
    float3 view = cm_view_dir(px, sceneD);
    bool demon = dm_demon();
#if DM_PIECE == DM_HAIR
    float lit = dm_lit(n, 0.0);
    float3 c = lerp(p.shade, p.lit, lit);
    float shine = dm_shine(n, view, demon ? 0.76 : 0.767, 0.3, 0.0, 0.0);
    float sheen = saturate(p.sheen * shine * lerp(0.2, 1.0, lit));
    c = saturate(c + sheen * lerp(1.0, p.lit, demon ? 0.764 : 1.0));
#else
    float lit = dm_lit(n, 0.05);
    float3 c = lerp(p.shade, p.lit, lit);
    c *= lerp(1.0, dm_metal(dot(n, view)), p.metal);
    float shine = dm_shine(n, view, demon ? 0.1168 : 0.1224, 0.2, demon ? 0.754 : 0.759, demon ? 0.6 : 0.778);
    float sheen = saturate(p.sheen * shine * (demon ? 4.18 : 2.0) * lerp(0.2, demon ? 1.0 : 0.8, lit));
    float3 tint = demon ? float3(0.8, 0.7, 0.6) : 1.0;
    c = saturate(c + sheen * tint * lerp(1.0, p.lit, demon ? 0.31 : 0.545));
#if DM_PIECE == DM_LOWER
    c = lerp(c, 1.0, p.rim * dm_rim(n, view)); // the pins have it too, but there it is the size of a pixel
#endif
#endif
    c = lerp(c, p.edge, dm_outline(px, sceneD, 0.15, 0.008));
#endif
    dm_write(px, c);
}

#endif
