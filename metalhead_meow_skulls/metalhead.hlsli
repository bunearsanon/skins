// Fortnite's Character_GothClaws ("Metalhead Meow Skulls") as custom materials (cs_5_1, `replace_uber`). Included by mt_*.hlsl.
// Cloth fuzz and the thin film of the lenses follow the compiled shaders of MI_GothClaws_Body, _Head and _FaceAcc with the
// values of those instances. The light on them is ours, matched to the lobby recording.
#ifndef METALHEAD
#define METALHEAD
#include "smooth_light.hlsli"
#include "metalhead_settings.hlsli"

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Everything is the painted colour, with relief and cavities in it, but for two:
//   Metal is grey with its green turned down to METAL. Nothing else on her has less green than red and blue.
//   Lenses are pure green, the brightness is their relief.
// Glossy ink is pure grey, see `mt_ink`.
static const float MT_METAL = 0.50;

float mt_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// Read this before `mt_view`: fetched after the camera is solved, Proton's D3DCompile returned black (seen on Sugar).
float3 mt_texel(uint2 px)
{
    return SavedAlbedo.Load(int3(px, 0)).rgb;
}

// ---- light --------------------------------------------------------------------------------------------------------

struct MtView
{
    float3 n, v;
    float nv, key, nh, rim;
};

MtView mt_view(uint2 px, float sceneD)
{
    MtView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    w.nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    float outline = sl_outline(px, sceneD, w.n);
    w.rim = smoothstep(0.68, 0.88, 1.0 - w.nv) * outline * sl_back_light(w.n) * METALHEAD_LIGHT;
    return w;
}

// Soft key light from the upper left, the blue of the lobby in the shadow.
float3 mt_key(MtView w, float3 shadow, float3 lit)
{
    return lerp(float3(1.0, 1.0, 1.0), lerp(shadow, lit, smoothstep(-0.55, 0.75, w.key)), METALHEAD_LIGHT);
}

// ---- materials ----------------------------------------------------------------------------------------------------

// `ClothFuzz`: base * 0.9 * (1 + 10 * saturate(texture * (1 - nv)^4)), 0.62 is the mean of the texture (LIKELY, read for Sugar).
float mt_fuzz(MtView w)
{
    return 0.9 * (1.0 + 10.0 * METALHEAD_FUZZ * saturate(0.62 * mt_power(1.0 - w.nv, 4.0)));
}

// Epic's tone curve makes colours richer than the texture; measured on the recording: cream, brown and navy fur, plaid.
float3 mt_rich(float3 c, float amount)
{
    return max(lerp(dot(c, float3(0.2126, 0.7152, 0.0722)).xxx, c, amount), 0.0);
}

// Glossy ink: print, sleeve patch and badges have roughness 0.3 to 0.4 in the skin's S texture and are its only light greys.
float3 mt_ink(float3 base, MtView w)
{
    float top = max(base.r, max(base.g, base.b)), low = min(base.r, min(base.g, base.b));
    float ink = smoothstep(0.07, 0.15, low) * (1.0 - smoothstep(0.08, 0.14, (top - low) / max(top, 1e-3)));
    return ink * (0.085 + 0.10 * pow(w.nh, 6.0)) * METALHEAD_LIGHT;
}

float3 mt_cloth(float3 base, MtView w)
{
    float3 c = saturate(mt_rich(base, 1.22) * mt_fuzz(w)) * mt_key(w, float3(0.55, 0.58, 0.74), float3(1.00, 0.99, 0.98));
    return c + 0.45 * w.rim * float3(0.95, 0.97, 1.0);
}

// Everything that is neither fuzzy nor metal: roughness 0.5 to 0.7
float3 mt_plain(float3 base, MtView w)
{
    float3 c = mt_rich(base, 1.10) * mt_key(w, float3(0.58, 0.60, 0.74), float3(1.18, 1.16, 1.14));
    c += (0.001 + 0.010 * pow(w.nh, 10.0) + 0.030 * pow(w.nh, 40.0)) * METALHEAD_LIGHT;
    return c + 0.14 * w.rim * float3(0.95, 0.97, 1.0); // soles and belt have flat sides, which catch all of it
}

// Silver, roughness 0.17
float3 mt_metal(float level, MtView w)
{
    float s = lerp(0.6, 0.36 + 0.62 * sl_studio(reflect(-w.v, w.n)), METALHEAD_LIGHT);
    return level * s * lerp(float3(0.85, 0.92, 1.12), float3(1.0, 1.0, 1.0), smoothstep(-0.2, 0.8, w.key)) + 0.4 * w.rim;
}

// T_ThinFilm_Crisis_TangerineCrisis, every fourth of its 64 colours, linear
float3 mt_film(float u)
{
    static const float3 FILM[16] = {
        float3(0.738, 0.319, 0.171), float3(0.617, 0.133, 0.026), float3(0.328, 0.038, 0.0), float3(0.178, 0.022, 0.0),
        float3(0.188, 0.023, 0.0), float3(0.231, 0.028, 0.0), float3(0.323, 0.037, 0.0), float3(0.440, 0.048, 0.0),
        float3(0.565, 0.069, 0.002), float3(0.597, 0.107, 0.014), float3(0.617, 0.133, 0.026), float3(0.624, 0.136, 0.028),
        float3(0.617, 0.127, 0.024), float3(0.638, 0.159, 0.041), float3(0.658, 0.191, 0.063), float3(0.680, 0.223, 0.087) };
    float x = saturate(u) * 15.0;
    uint i = min(uint(x), 14u);
    return lerp(FILM[i], FILM[i + 1u], x - float(i));
}

// Red glass, metal 0.53, roughness 0.15. ThinFilmIntensity 46 * (1 - nv)^1.96 of the film at (1 - nv)^0.5 on top.
float3 mt_lens(float level, MtView w)
{
    float f = max(1.0 - w.nv, 1e-4);
    float3 base = saturate(float3(0.352, 0.036, 0.015) + 46.0 * METALHEAD_FILM * pow(f, 1.959) * mt_film(sqrt(f)));
    float shine = lerp(1.0, 0.42 + 0.62 * sl_studio(reflect(-w.v, w.n)), METALHEAD_LIGHT);
    return base * (level * shine) + (0.004 + 0.45 * pow(w.nh, 90.0)) * METALHEAD_LIGHT;
}

// 0 paint, 1 metal; and what of the texel is no metal
float mt_is_metal(float3 stored)
{
    float top = max(max(stored.r, stored.b), 0.05);
    return smoothstep(0.12, 0.34, (min(stored.r, stored.b) - stored.g) / top);
}

// ---- output -------------------------------------------------------------------------------------------------------

// What leaves this pass runs through a tone curve once more. This undoes it, so the colours above are those on the screen.
void mt_write(uint2 px, float3 color)
{
    float3 c = -log(1.0 - clamp(color, 0.0, 0.95)) / 0.8;
    HdrColorOut[px] = float4(c * (METALHEAD_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
