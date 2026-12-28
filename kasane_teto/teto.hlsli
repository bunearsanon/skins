// Fortnite's Character_CactusBait (Kasane Teto) as a custom material (cs_5_1, `replace_uber`).
// Included by kt_{head,hair,top,skirt,legs}.hlsl, which say with KT_PIECE whose paints they have.
//
// The formulas follow the compiled base passes of M_CactusBait_Parent (body, hair) and M_AnimeShader_2023 (head), the numbers are those
// of her three material instances. Ours are the direction of the light, which a custom material does not know, and the beat of the
// style Reactive: Fortnite takes it from the sound.
#ifndef TETO
#define TETO
#include "smooth_light.hlsli"
#include "teto_settings.hlsli"

#define KT_HEAD 0
#define KT_HAIR 1
#define KT_TOP 2
#define KT_SKIRT 3
#define KT_LEGS 4
#ifdef KT_PIECE
#include "teto_tables.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif
#endif

// ---- paints --------------------------------------------------------------------------------------------------------
// The textures hold codes: which paint, and how far down its threshold is. KT_TABLE, written by prepare.py, has a segment between
// two codes per row, and a texel is read off the nearest one.

struct KtPaint
{
    float3 lit, shade; // linear
    float threshold, sheen, glow;
};

#ifdef KT_PIECE
KtPaint kt_paint(float3 stored)
{
    float3 at = saturate(sl_to_stored(stored)), own = 0.0;
    float4 code = 0.0, lit = 0.0, shade = 0.0;
    float total = 0.0;
    [loop]
    for (uint i = 0u; i < KT_ROWS; ++i)
    {
        float4 a = KT_TABLE[i * 6u], b = KT_TABLE[i * 6u + 3u];
        float3 way = b.rgb - a.rgb;
        float u = saturate(dot(at - a.rgb, way) / max(dot(way, way), 1e-6));
        float4 near = lerp(a, b, u);
        float3 d = at - near.rgb;
        float w = 1e-4 / (dot(d, d) + 2e-4);
        w = w * w * w;
        code += w * near;
        lit += w * lerp(KT_TABLE[i * 6u + 1u], KT_TABLE[i * 6u + 4u], u);
        shade += w * lerp(KT_TABLE[i * 6u + 2u], KT_TABLE[i * 6u + 5u], u);
        total += w;
    }
    code /= total;
    lit /= total;
    shade /= total;
    float3 rest = 0.0;
#if KT_PIECE == KT_HEAD
    rest = at - code.rgb; // eyes and blush are pictures, not paints
#endif
    KtPaint p;
    p.lit = sl_to_linear(saturate(lit.rgb + rest));
    p.shade = sl_to_linear(saturate(shade.rgb + rest));
    p.threshold = code.a;
    p.sheen = saturate(lit.a);
    p.glow = saturate(shade.a);
    return p;
}
#endif

// ---- light --------------------------------------------------------------------------------------------------------

// The lobby lights her almost from the front, a little from the upper left.
static const float3 KT_KEY = float3(-0.26, 0.36, 0.90);

// 0 in shade, 1 lit. All of her thresholds are below one half; `ShadingCurve_{Bias, Width}`.
float kt_lit(float3 n, float3 light, float threshold, float bias, float width)
{
    float x = threshold * (1.0 + dot(n, normalize(light))) + bias;
    return lerp(1.0, smoothstep(0.5 - 0.5 * width, 0.5 + 0.5 * width, x), TETO_SHADE);
}

// Towards the camera, in view space: the same as the header's `cm_view_dir`. Proton's D3DCompile got that one wrong in a cut-down
// debug shader (every pixel read as the top left corner), so the pack does not rely on it.
float3 kt_view(uint2 px)
{
    float2 ndc = (float2(px) + 0.5) / float2(RenderWidth, RenderHeight) * float2(2.0, -2.0) + float2(-1.0, 1.0);
    float2 ray = ndc * tan(0.5 * max(FovY, 0.35)) * float2(max(Aspect, 0.5), 1.0);
    return normalize(float3(-ray, 1.0));
}

// SpecularHighlight_{Size, Hardness}; `CameraFacing_Blend` is 1 on all of her, so it sits where a surface faces the camera.
float kt_shine(float nv, float size, float hardness)
{
    return saturate((1.0 - (1.0 - saturate(nv)) / size) / (1.0 - hardness)) * TETO_SHINE;
}

// Boots: the paint in three steps by how much it faces the camera. Metallic_{Roughness 0.5, Intensity 0.9}
float kt_metal(float nv)
{
    float x = 3.0 * pow(clamp(nv, 0.05, 1.0), 2.2); // never 0: a normal that faces away would be black
    float at = max((frac(x) - 0.5) * 2.0, 0.5);
    return saturate(((ceil(x) + 0.5 * cos(6.2832 * at) + 0.5) / 3.0 - 1.0) * 0.9 + 1.0);
}

// ---- style Reactive -----------------------------------------------------------------------------------------------

// A beat and a softer one after it, 0..1.
float kt_beat(float ahead)
{
    float t = frac(cm_time() * TETO_BEAT + ahead);
    float hit = smoothstep(0.0, 0.08, t) * exp(-5.0 * t), after = smoothstep(0.45, 0.53, t) * exp(-6.0 * max(t - 0.45, 0.0));
    return saturate(1.35 * hit + 0.75 * after);
}

// Written by the meshes of the style, `kt_reactive.hlsl` and `kt_calm.hlsl`; read by the others, a frame late at worst.
#define KT_WORD 0x4B540000u
void kt_say(uint2 group, uint thread, uint on)
{
    if (group.x == 0u && group.y == 0u && thread == 0u)
    {
        EnvState[19] = KT_WORD | on;
    }
}

float kt_reactive()
{
    return EnvState[19] == (KT_WORD | 1u) ? 1.0 : 0.0;
}

// ---- outline -----------------------------------------------------------------------------------------------------

// Fortnite draws a second, slightly larger body behind her. This pass can only repaint her own pixels, so the line lies
// inside the silhouette: 1 where a circle of the line's width reaches something at least `gap` metres further back than the
// surface itself would be there.
float kt_outline(uint2 px, float sceneD, float close, float far, float gap)
{
    if (TETO_OUTLINE <= 0.0)
    {
        return 0.0;
    }
    float z = cm_linearize_depth(sceneD);
    float cm = sl_pixels_per_cm(z);
    // LineThickness near, `far` from 10.5 m on
    float radius = lerp(close, far, saturate((z - 0.5) / 10.0)) * cm * TETO_OUTLINE;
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
void kt_write(uint2 px, float3 color, float3 light)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, TETO_SATURATION), 0.0);
    color *= 1.0 - (1.0 - TETO_WHITE) * min(color, 1.0);
    color = -log(1.0 - min(color, 0.97)) / 0.8 + light;
    cm_mark_added_glow(px, light, color);
    HdrColorOut[px] = float4(color * (TETO_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#ifdef KT_PIECE
// `stored` is the texel; read it before the camera is solved, or Proton's D3DCompile leaves the piece black.
void kt_pixel(uint2 px, float3 stored)
{
    float sceneD;
    if (!cm_is_my_pixel(px, sceneD))
    {
        return;
    }
    KtPaint p = kt_paint(stored);
    float3 n = normalize(sl_view_normal(px, sceneD));
    float nv = dot(n, kt_view(px));
    float3 light = 0.0;
#if KT_PIECE == KT_HEAD
    // `LockedZLightVector_Blend` 0: the light on her face stays level.
    float lit = kt_lit(n, float3(KT_KEY.x, 0.0, KT_KEY.z), p.threshold, 0.05, 0.15);
    float3 c = lerp(p.shade, p.lit, lit);
    float ink = kt_outline(px, sceneD, 0.2, 1.15, 0.025);
#elif KT_PIECE == KT_HAIR
    float lit = kt_lit(n, KT_KEY, p.threshold, 0.1, 0.25);
    float3 c = lerp(p.shade, p.lit, lit);
    float sheen = saturate(p.sheen * kt_shine(nv, 0.35, 0.6) * lerp(0.2, 1.0, lit));
    c = saturate(c + sheen * lerp(1.0, p.lit, 0.95));
    float ink = kt_outline(px, sceneD, 0.15, 1.5, 0.008);
    float facing = 2.0; // FresnelExponent
#else
    float lit = kt_lit(n, KT_KEY, p.threshold, 0.0, 0.25);
    float3 c = lerp(p.shade, p.lit, lit);
    float sheen = 0.0;
#if KT_PIECE == KT_LEGS
    c *= lerp(1.0, kt_metal(nv), p.sheen);
    sheen = saturate(p.sheen * kt_shine(nv, 0.07, 0.5) * 0.4 * lerp(0.2, 1.0, lit));
#endif
    c = saturate(c + sheen);
    float ink = kt_outline(px, sceneD, 0.15, 1.2, 0.008);
    float facing = 3.0;
#endif
#if KT_PIECE != KT_HEAD
    // Emissive_Color 1, 0, 0.083, brightest where a surface faces the camera. Fortnite's bloom turns it pink; the second colour stands for that.
    float glow = kt_reactive() * p.glow * lerp(TETO_GLOW_REST, 1.0, kt_beat(0.0)) * pow(max(nv, 0.01), facing) * TETO_GLOW * (1.0 - ink);
    light = glow * float3(3.00, 0.18, 0.85);
#endif
    kt_write(px, c * (1.0 - ink), light);
}
#endif

#endif
