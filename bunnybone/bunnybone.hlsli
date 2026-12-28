// Fortnite's Character_TutSoothe ("Bunnybone") as custom materials (cs_5_1, `replace_uber`). Included by bb_*.hlsl.
// Smoke, cloth fuzz, silk and the glow's falloff follow the compiled shaders of MI_TutSoothe_Body and _Head with the values of
// those instances. The light on them is ours, matched to the lobby recording.
#ifndef BUNNYBONE
#define BUNNYBONE
#include "smooth_light.hlsli"
#include "bunnybone_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Blue up to PLAIN: a colour, stored as PLAIN * srgb, with relief, cavities and glow in it.
// Blue at 1: her smoky body. Red and green are the smoke's density at two moments three seconds apart.
// On the head, more blue than red is silver (the ear rings), SILVER is how much more.
static const float BB_PLAIN = 0.72;
static const float BB_SILVER = 1.9;

struct BbTexel
{
    float3 base;   // linear colour, as painted
    float2 clouds; // density of the smoke at the two moments
    float smoke;   // 1 on her body
};

// Read this first, before the camera is solved: fetched after it, Proton's D3DCompile returned black (seen on Sugar).
float3 bb_stored(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return sl_to_stored(cm_base_color(px));
#else
    return sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
#endif
}

BbTexel bb_decode(float3 stored)
{
    BbTexel t;
    t.smoke = smoothstep(0.76, 0.84, stored.b);
    t.clouds = saturate(stored.rg);
    float3 c = stored;
    // Where filtering mixes smoke into a colour, blue is too high. Only teal and the star on her leg have more blue than this.
    float most = max(1.12 * c.r, 1.05 * c.g);
    c.b = lerp(min(c.b, most), c.b, smoothstep(0.08, 0.14, c.g - c.r));
    t.base = sl_to_linear(saturate(c / BB_PLAIN));
    return t;
}

float bb_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// ---- light --------------------------------------------------------------------------------------------------------

struct BbView
{
    float3 n, v;
    float nv, key, nh, rim;
};

BbView bb_view(uint2 px, float sceneD)
{
    BbView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    w.nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    float outline = sl_outline(px, sceneD, w.n);
    w.rim = smoothstep(0.62, 0.82, 1.0 - w.nv) * outline * sl_back_light(w.n) * BUNNYBONE_LIGHT;
    return w;
}

// Soft key light from the upper left, the blue of the lobby in the shadow.
float3 bb_key(BbView w, float3 shadow, float3 lit)
{
    return lerp(float3(1.0, 1.0, 1.0), lerp(shadow, lit, smoothstep(-0.55, 0.75, w.key)), BUNNYBONE_LIGHT);
}

// Epic's tone curve makes colours richer than the texture.
float3 bb_rich(float3 c, float amount)
{
    return max(lerp(dot(c, float3(0.2126, 0.7152, 0.0722)).xxx, c, amount), 0.0);
}

// ---- materials ----------------------------------------------------------------------------------------------------

// `ClothFuzz`: base * 0.63 * (1 + 10 * saturate(texture * (1 - nv)^1.35 * 0.65)), mixed in by `mask` (0.3 on bandages, 0.75 on
// the dress). 0.62 is the mean of T_Fuzz_MASK.
float3 bb_fuzz(float3 base, BbView w, float mask)
{
    float f = 0.63 * (1.0 + 10.0 * saturate(0.62 * 0.65 * bb_power(1.0 - w.nv, 1.35)));
    return lerp(base, saturate(base * f), mask * BUNNYBONE_FUZZ);
}

float3 bb_cloth(float3 base, BbView w, float mask, float rich)
{
    float3 c = bb_fuzz(bb_rich(base, rich), w, mask) * bb_key(w, float3(0.60, 0.62, 0.78), float3(1.40, 1.39, 1.43));
    c /= 1.0 + 0.6 * max(max(c.r, max(c.g, c.b)) - 0.55, 0.0); // the fuzz lifts edges past what the recording shows
    return c + 0.45 * w.rim * float3(0.95, 0.97, 1.0);
}

// Leather, rubber, plastic; `gloss` 0..1
float3 bb_plain(float3 base, BbView w, float rich, float gloss)
{
    float3 c = bb_rich(base, rich) * bb_key(w, float3(0.55, 0.57, 0.72), float3(1.16, 1.14, 1.12));
    c += gloss * (0.030 * pow(w.nh, 10.0) + 0.110 * pow(w.nh, 60.0)) * BUNNYBONE_LIGHT;
    return c + 0.20 * w.rim * float3(0.95, 0.97, 1.0);
}

// `Silk`: 1.2 times the colour, grey 0.109 where it turns away
float3 bb_silk(float3 base, BbView w)
{
    float f = 1.0 - w.nv;
    float3 c = lerp(base, lerp(1.2 * base, float3(0.109, 0.109, 0.109), f * f), 0.5);
    return bb_plain(0.92 * c, w, 0.98, 0.6);
}

float3 bb_metal(float3 base, BbView w)
{
    float s = lerp(0.7, 0.30 + 0.95 * sl_studio(reflect(-w.v, w.n)), BUNNYBONE_LIGHT);
    return saturate(1.7 * base) * s + 0.3 * w.rim;
}

// Bones, soles and leaves shine teal, the only colour with more green than red. `EmissiveFresnelPower` 0.8: less where it turns away.
float bb_is_teal(float3 base)
{
    float3 s = sl_to_stored(base);
    return smoothstep(0.02, 0.16, s.g - s.r);
}

float3 bb_glow(float3 base, BbView w)
{
    float level = lerp(1.0, bb_power(w.nv, 0.8), 0.45);
    // Bright light turns whitish in Epic's tone curve: the bones' core does, their deep teal border does not.
    float white = smoothstep(0.42, 0.72, base.g);
    float3 c = bb_rich(base, 1.42) * float3(1.0, 1.20, 1.50) + white * float3(0.20, 0.02, 0.02);
    return c * (level * BUNNYBONE_GLOW);
}

// `MF_TutSoothe_Smoke`: two strips of colour, dark brown and blue grey, the second only where the smoke is thin and faces us.
// Half of it shines by itself (`EmissiveIntensity` 0.5).
float3 bb_smoke(float2 clouds, BbView w)
{
    float turn = 0.5 - 0.5 * cos(CameraPosAndTime.w * BUNNYBONE_SMOKE * 0.7853982);
    float s = lerp(clouds.x, clouds.y, turn);
    s = saturate(0.5 + (s - 0.5) / sqrt(turn * turn + (1.0 - turn) * (1.0 - turn))); // a mix of two clouds is flatter than one
    float thin = max(0.9 - s, 0.0);
    float t = clamp(thin * thin, 0.1, 0.99);
    float3 blue = sl_to_linear(float3(0.012, 0.012, 0.012) + t * float3(0.44, 0.49, 0.50));
    float3 brown = sl_to_linear(lerp(float3(0.122, 0.117, 0.117), float3(0.224, 0.180, 0.180), clamp(s, 0.1, 0.99)));
    float3 c = brown * float3(0.62, 0.76, 1.05) + (1.0 - sqrt(1.0 - w.nv)) * t * 1.8 * blue; // 0.9 in the shader; the tone curve lifts it
    float3 lit = c * (0.5 + bb_key(w, float3(0.45, 0.50, 0.70), float3(1.10, 1.10, 1.12)));
    return lit + (0.004 + 0.012 * pow(w.nh, 8.0)) * BUNNYBONE_LIGHT + 0.16 * w.rim * float3(0.80, 0.92, 1.1);
}

// ---- output -------------------------------------------------------------------------------------------------------

// What leaves this pass runs through a tone curve once more. This undoes it, so the colours above are those on the screen.
void bb_write(uint2 px, float3 color)
{
    float3 c = -log(1.0 - clamp(color, 0.0, 0.95)) / 0.8;
    HdrColorOut[px] = float4(c * (BUNNYBONE_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
