// Fortnite's Character_BoldTouch ("Catrin Glitch") as custom materials (cs_5_1, `replace_uber`). Included by cg_*.hlsl.
// Squares, cloth fuzz, gems and hair follow the compiled shaders of M_BoldTouch_Parent and MI_BoldTouch_FaceAcc with the
// values of those instances; only the light on them is ours.
#ifndef CATRIN
#define CATRIN
#include "smooth_light.hlsli"
#include "catrin_settings.hlsli"
#include "catrin_base.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Plain pieces use clean sRGB diffuse textures + real linear UNORM material maps (`material_dtex.txt` / `*_mat_dtex.txt`:
// R=metalness, G=roughness, B=cavity), read via `cm_base_color` / `cm_metalness` / `cm_roughness`.
// Moving squares (`glow_on`). Red up to TILE: the square's place in the noise, above it the lines between them. Green: brightness of the
// colour underneath; with the strength it names the colour (CG_BASE). Blue up to MASK: how strong the squares are; 1: a grey patch without any.
static const float CG_TILE = 0.72;
static const float CG_MASK = 0.75;

float cg_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

struct CgTexel
{
    float3 colour; // linear base color
    float metal;
    float rough;
};

// Read this first, before the camera is solved: fetched after it, Proton's D3DCompile can return black.
CgTexel cg_texel(uint2 px)
{
    CgTexel t;
#ifdef CM_HAS_MATERIAL
    t.colour = cm_base_color(px);
    t.metal = smoothstep(0.35, 0.65, cm_metalness(px));
    t.rough = cm_roughness(px);
#else
    t.colour = SavedAlbedo.Load(int3(px, 0)).rgb;
    t.metal = 0.0;
    t.rough = 0.7;
#endif
    return t;
}

// Raw stored data texel for `glow_on` (moving squares).
float3 cg_texel_data(uint2 px)
{
    return sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
}

// ---- light --------------------------------------------------------------------------------------------------------

struct CgView
{
    float3 n, v;
    float nv, key, nh, edge; // edge: how much the lights from behind draw the outline here
};

CgView cg_view(uint2 px, float sceneD)
{
    CgView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    w.nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    float outline = sl_outline(px, sceneD, w.n);
    w.edge = smoothstep(0.58, 0.76, 1.0 - w.nv) * outline * sl_back_light(w.n) * CATRIN_LIGHT;
    return w;
}

// Soft key light from the upper left, the blue of the lobby in the shadow. Skin lets light through: its shadow is warm.
float3 cg_key(CgView w, float skin)
{
    float3 shadow = lerp(float3(0.42, 0.44, 0.52), float3(0.62, 0.50, 0.45), skin);
    float3 lit = lerp(shadow, lerp(float3(1.72, 1.70, 1.68), float3(1.92, 1.88, 2.00), skin), smoothstep(-0.55, 0.85, w.key));
    return lerp(float3(1.0, 1.0, 1.0), lit, CATRIN_LIGHT);
}

// ---- materials ----------------------------------------------------------------------------------------------------

// Skin is the only thing that is red before green before blue; pink cloth has more blue than green.
float cg_skin(float3 colour)
{
    return smoothstep(0.02, 0.10, (colour.g - colour.b) / max(colour.r, 1e-3));
}

// `fuzz` is Fortnite's cloth mask (0.5 on jacket, shirt and shorts), 0.6 the mean of its fuzz texture.
// `locks` 1: hair, whose shaded side is deep and strong in colour, as light goes through many strands.
float3 cg_soft(CgView w, float3 colour, float fuzz, float locks)
{
    float3 deep = 0.80 * pow(max(colour, 1e-5), 1.4);
    colour = lerp(colour, deep, locks * CATRIN_LIGHT * lerp(1.0, 0.10, smoothstep(0.0, 0.85, w.key)));
    float f = 1.0 - w.nv;
    float skin = cg_skin(colour);
    float3 lifted = saturate(colour * (1.0 + 10.0 * saturate(0.6 * 0.3 * cg_power(f, 3.1))));
    float3 c = lerp(colour, lifted, fuzz * (1.0 - skin) * CATRIN_FUZZ);
    return c * cg_key(w, skin);
}

float3 cg_finish(CgView w, float3 c, float3 colour, float gloss)
{
    c += gloss * (0.030 * pow(w.nh, 10.0) + 0.045 * pow(w.nh, 40.0)) * CATRIN_LIGHT;
    float top = max(colour.r, max(colour.g, colour.b));
    return c + w.edge * lerp(0.08, 0.70, smoothstep(0.02, 0.35, top)) * float3(0.93, 0.97, 1.0);
}

float3 cg_metal(CgView w, CgTexel t)
{
    float top = max(t.colour.r, max(t.colour.g, t.colour.b));
    float level = lerp(0.12, 0.80, saturate((top - 0.12) / 0.68));
    float gold = smoothstep(0.10, 0.35, (t.colour.r - t.colour.b) / max(t.colour.r, 1e-3));
    float studio = lerp(0.7, sl_studio(reflect(-w.v, w.n)), CATRIN_LIGHT);
    float3 tint = lerp(float3(0.97, 0.99, 1.03), float3(1.0, 0.74, 0.08), gold);
    float gloss = lerp(0.65, 1.05, 1.0 - t.rough);
    return level * tint * (0.30 + 1.10 * studio * gloss) + 0.5 * w.edge * tint;
}

float3 cg_deep(float3 colour)
{
    // Fortnite's tone curve makes colours stronger than they are painted; black cloth still catches some light
    colour = max(lerp(dot(colour, float3(0.2126, 0.7152, 0.0722)), colour, 1.18), 1e-5);
    return min(1.12 * pow(colour, CATRIN_CONTRAST) + 0.004, 0.95);
}

float3 cg_all(CgView w, CgTexel t, float gloss, float fuzz, float locks)
{
    float3 colour = cg_deep(t.colour);
    float3 c = cg_finish(w, cg_soft(w, colour, fuzz, locks), colour, gloss);
    return lerp(c, cg_metal(w, t), t.metal);
}

// ---- moving squares: MF_BoldTouchCharacterGrid --------------------------------------------------------------------

// Diagonal of LowResBlurredNoiseNormalized, linear
static const float CG_NOISE[64] = {
    0.262, 0.181, 0.141, 0.141, 0.181, 0.262, 0.371, 0.474, 0.521, 0.509, 0.445, 0.361, 0.296, 0.254, 0.235, 0.235,
    0.246, 0.266, 0.283, 0.287, 0.279, 0.254, 0.223, 0.195, 0.175, 0.162, 0.153, 0.141, 0.130, 0.120, 0.107, 0.100,
    0.093, 0.091, 0.091, 0.091, 0.095, 0.102, 0.112, 0.122, 0.133, 0.141, 0.156, 0.181, 0.227, 0.292, 0.366, 0.440,
    0.491, 0.497, 0.468, 0.402, 0.332, 0.266, 0.223, 0.212, 0.235, 0.296, 0.381, 0.468, 0.527, 0.533, 0.468, 0.366
};

float cg_noise(float at)
{
    float x = frac(at) * 64.0 - 0.5;
    int i = int(floor(x));
    return lerp(CG_NOISE[uint(i + 64) & 63u], CG_NOISE[uint(i + 65) & 63u], x - floor(x));
}

float cg_smooth(float t)
{
    return t * t * (3.0 - 2.0 * t);
}

// SquareColorA, SquareColorB, SquareLineColor
static const float3 CG_SQUARE_A = float3(0.104348, 0.016333, 0.088367);
static const float3 CG_SQUARE_B = float3(0.738860, 0.218446, 0.661072);
static const float3 CG_LINE = float3(0.860870, 0.449149, 0.718897);

float3 cg_squares(uint2 px, CgView w, float3 stored)
{
    float grey = smoothstep(0.86, 0.94, stored.b);
    float strength = saturate(stored.b / CG_MASK);
    float mask = strength * 0.829294 * (1.0 - grey);
    float2 rung = float2(saturate(stored.g) * 16.0, strength * 4.0);
    uint i = min(uint(rung.x), 15u) * 5u;
    uint j = min(uint(rung.y), 3u);
    float2 part = rung - float2(float(i / 5u), float(j));
    float3 less = lerp(CG_BASE[i + j], CG_BASE[i + j + 1u], part.y);
    float3 more = lerp(CG_BASE[i + j + 5u], CG_BASE[i + j + 6u], part.y);
    float3 named = lerp(less, more, part.x);
    float3 base = cg_deep(sl_to_linear(lerp(named, stored.ggg, grey)));

    float lines = smoothstep(CG_TILE + 0.03, 0.96, stored.r);
    float at = min(stored.r, CG_TILE) / CG_TILE + 0.1 * CATRIN_SPEED * CameraPosAndTime.w;
    float low = saturate((0.824 - cg_noise(at)) / 1.072);
    float level = 2.0 * cg_smooth(cg_smooth(low) * (1.0 - lines));
    float3 grid = lerp(CG_SQUARE_A * saturate(level), CG_SQUARE_B, saturate(level - 1.0)) + CG_LINE * lines;
    grid *= mask;

    float3 paint = lerp(base, saturate(grid * 4.0), saturate(grid));
    float dark = 1.0 - smoothstep(0.15, 0.45, base.r);
    float3 c = cg_finish(w, cg_soft(w, paint, 0.5 * dark, 0.0), paint, 0.4);
    // LeggingsSquaresDayColor is 2: over bright cloth the squares shine twice as strong
    float day = cg_smooth(saturate((base.r - 0.5) * 3.333333));
    float3 shine = grid * (CATRIN_GLOW * (1.0 + day));
    cm_mark_added_glow(px, shine, c + shine);
    return c + shine;
}

void cg_write(uint2 px, float3 color)
{
    HdrColorOut[px] = float4(max(color, 0.0) * (CATRIN_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
