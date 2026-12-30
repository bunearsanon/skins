// Laughy Llama for VODKA's custom materials (cs_5_1, `replace_uber`), ported from Meow Skulls' Fortnite lobby
// rim-lighting shader pack (`fortnite/Character_ChillCat/shaders/meow_skulls.hlsli`). Included by ll_*.hlsl.
// Clean sRGB diffuse textures + linear UNORM material maps (`*_mat_dtex.txt`: R=metalness, G=roughness, B=cavity),
// read via `cm_metalness(px)` / `cm_roughness(px)` from GBuffer1.r + GBuffer2.rgb.
#ifndef LAUGHY_LLAMA
#define LAUGHY_LLAMA
#include "smooth_light.hlsli"
#include "laughy_llama_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

float3 ll_stored(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return sl_to_stored(cm_base_color(px));
#else
    return sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
#endif
}

float ll_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// ---- light (exact Meow Skulls Fortnite lobby setup) ----------------------------------------------------------------

struct LlView
{
    float3 n, v;
    float nv, f, key, edge, studio, shine; // f: 1 - N.V; edge: the line of the lobby; shine: highlight of the key light
};

LlView ll_view(uint2 px, float sceneD)
{
    LlView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.f = max(1.0 - w.nv, 1e-4);
    w.key = dot(w.n, normalize(SL_KEY));
    float outline = sl_outline(px, sceneD, w.n);
    w.edge = smoothstep(0.55, 0.80, w.f) * outline * sl_back_light(w.n) * LL_LIGHT;
    w.studio = sl_studio(reflect(-w.v, w.n));
    float nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    w.shine = pow(max(nh, 1e-4), 30.0) * LL_LIGHT;
    return w;
}

// Soft key light from the upper left with bluish shadow.
float3 ll_matte(LlView w, float3 colour)
{
    float light = smoothstep(-0.60, 0.80, w.key);
    return colour * lerp(1.0, lerp(float3(0.34, 0.40, 0.56), 1.12, light), LL_LIGHT);
}

// The fuzz of Fortnite's cloth/fur: colour * intensity * (10 * saturate(mask * F^exponent * blend) + 1)
float3 ll_fuzz(LlView w, float3 colour, float exponent, float blend, float intensity)
{
    float fuzz = 10.0 * saturate(0.45 * blend * ll_power(w.f, exponent)) + 1.0;
    return colour * (fuzz * intensity);
}

float3 ll_metal(LlView w, float3 colour, float mirror)
{
    float soft = 0.30 + 0.70 * smoothstep(-0.5, 0.9, w.key);
    float3 c = colour * lerp(soft, 0.22 * soft + 0.95 * w.studio, mirror);
    return lerp(colour, c + 0.35 * w.shine * mirror * lerp(colour, 1.0, 0.3), LL_LIGHT);
}

float3 ll_tone(float3 x)
{
    x *= 0.6;
    return saturate((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14));
}

// For light brighter than white: Fortnite's tone curve, then the way back through the one that follows this pass.
float3 ll_bright(float3 c)
{
    float3 shown = ll_tone(max(c, 0.0));
    return -log(1.0 - min(shown, 0.95)) / 0.8 / LL_BRIGHTNESS;
}

void ll_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, LL_SATURATION), 0.0);
    HdrColorOut[px] = float4(color * (LL_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

// White cloth in full light before the tone curve
static const float LL_EXPOSURE = 1.55;

// ---- Laughy Llama material regions ---------------------------------------------------------------------------------

float3 ll_fur_lit(uint2 px, LlView w, float3 colour)
{
#ifdef CM_HAS_MATERIAL
    float metal = smoothstep(0.30, 0.65, cm_metalness(px));
    float mirror = lerp(0.45, 0.85, 1.0 - cm_roughness(px));
#else
    float metal = 0.0;
    float mirror = 0.65;
#endif
    float3 fur = ll_matte(w, ll_fuzz(w, colour, 3.0, 0.4, 0.95)) + w.edge * 0.30 * lerp(1.0, colour, 0.4);
    float3 steel = ll_metal(w, colour, mirror) * 1.25 + w.edge * 0.45;
    return lerp(fur, steel, metal);
}

float3 ll_gear_lit(uint2 px, LlView w, float3 colour, float fuzz)
{
#ifdef CM_HAS_MATERIAL
    float metal = smoothstep(0.30, 0.65, cm_metalness(px));
    float mirror = lerp(0.45, 0.85, 1.0 - cm_roughness(px));
#else
    float metal = 0.0;
    float mirror = 0.65;
#endif
    float3 soft = ll_fuzz(w, colour, 3.0, 0.4 * fuzz, 0.95);
    float3 cloth = ll_matte(w, soft) + float3(0.012, 0.013, 0.020) * ((0.3 + w.studio) * LL_LIGHT) + w.edge * 0.18;
    float3 steel = ll_metal(w, colour, mirror) * 1.25 + w.edge * 0.45;
    return lerp(cloth, steel, metal);
}

// matcap_tint carries (lowest saturation, lowest brightness, intensity) of glowing parts (nose, horn, watch screen).
float ll_glow_mask(float3 colour, float3 tint)
{
    float top = max(colour.r, max(colour.g, colour.b));
    float sat = (top - min(colour.r, min(colour.g, colour.b))) / max(top, 1.0e-4);
    return smoothstep(tint.x, tint.x + 0.15, sat) * smoothstep(tint.y, tint.y + 0.20, top);
}

#endif
