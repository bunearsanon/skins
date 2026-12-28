// Fortnite's F_MED_HoodieBlast_Meow ("N.E.K.O") for VODKA's custom materials (cs_5_1, `replace_uber`), in six styles.
// Included by neko_{body,hood,hair,head}.hlsl. The style is the profile's `rim_power` in shader.toml, 1 to 6, so all
// styles share four shaders and one mesh. The head has one texture for all; the body tells it the style (EnvState[19]).
#include "fortnite_light.hlsli"
#include "neko_settings.hlsli"
#include "neko_film.hlsli" // NK_FILM[32], 0xRRGGBB as stored: written by prepare.py from Fortnite's texture, so not in git

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Values are sRGB-coded, v is the largest channel.
// v <= PLAIN: a plain colour, v / PLAIN bright. Above: the colour at full brightness, glowing the more the higher v is.
// Hood only: glow stops at HOOD_TOP, B from SCREEN on is the LED face (R lit with open eyes, G lit with closed ones,
// B place on the gradient). Head: (l, 0, l) lips, (0, l, 0) irises.
// Galaxy only: plain colours stop at DIM, and B at SKY is cloth that shows the night sky; G is then the root of the glow.
static const float NK_PLAIN = 0.60;
static const float NK_DIM = 0.42;
static const float NK_SKY = 0.5484;
static const float NK_HOOD_TOP = 0.68;
static const float NK_SCREEN = 0.78;
static const float NK_SCREEN_SPAN = 0.20;

#define NEKO 1u
#define ROAR 2u
#define GOLD 3u
#define HOLO 4u
#define ICE 5u
#define GALAXY 6u

uint nk_style()
{
    return uint(cm_profile().rim_power + 0.5);
}

float3 nk_stored(uint2 px)
{
    return fn_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
}

struct NkSurface
{
    float3 colour; // linear
    float  glow;   // 0..1
};

NkSurface nk_surface(uint style, float3 stored, float top)
{
    float v = max(max(stored.r, stored.g), max(stored.b, 1e-4));
    NkSurface s;
    s.colour = fn_to_linear(stored / v * saturate(v / (style == GALAXY ? NK_DIM : NK_PLAIN)));
    s.glow = saturate((v - NK_PLAIN - 0.012) / (top - NK_PLAIN - 0.024));
    return s;
}

// ---- light --------------------------------------------------------------------------------------------------------
// View space: +X right, +Y up, +Z towards the camera. Directions and strengths follow recordings of the lobby.

static const float3 NK_KEY = float3(-0.42, 0.62, 0.66);
static const float3 NK_BACK_RIGHT = float3(0.86, 0.25, -0.45);
static const float3 NK_BACK_LEFT = float3(-0.90, 0.10, -0.42);

struct NkView
{
    float3 n, v;
    float nv, key, outline, back; // back: how much the lights from behind reach this side of the outline
};

NkView nk_view(uint2 px, float sceneD)
{
    NkView w;
    w.n = normalize(fn_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(NK_KEY));
    w.outline = fn_outline(px, sceneD, w.n);
    w.back = smoothstep(0.30, 0.60, dot(w.n, normalize(NK_BACK_RIGHT))) + 0.55 * smoothstep(0.40, 0.70, dot(w.n, normalize(NK_BACK_LEFT)));
    return w;
}

// The hard white line of the lobby.
float nk_rim(NkView w)
{
    return smoothstep(0.58, 0.76, 1.0 - w.nv) * w.outline * w.back * NEKO_LIGHT;
}

// Cloth, plastic, skin: a soft key light from the upper left with bluish shadow, small highlights.
float3 nk_matte(NkView w, float3 colour, float fuzz, float gloss, float3 shadow)
{
    float light = smoothstep(-0.55, 0.75, w.key);
    float3 c = colour * lerp(shadow, 1.08, light);
    float edge = pow(1.0 - w.nv, 3.0);
    c += fuzz * edge * (0.35 + 0.65 * light) * (0.25 + colour);
    float nh = saturate(dot(w.n, normalize(normalize(NK_KEY) + w.v)));
    c += NEKO_LIGHT * gloss * (0.05 * pow(nh, 14.0) + 0.30 * smoothstep(0.3, 0.95, pow(nh, 60.0)));
    return lerp(colour, c, NEKO_LIGHT);
}

// Brightness of the studio a mirror would show: a big soft light upper left, strips right and low left, dark between.
float nk_studio(float3 r)
{
    float s = 0.05 + 0.16 * smoothstep(-0.5, 0.9, r.y);
    s += 1.35 * smoothstep(0.62, 0.92, dot(r, normalize(float3(-0.48, 0.52, 0.70))));
    s += 0.80 * smoothstep(0.70, 0.93, dot(r, normalize(float3(0.82, 0.12, 0.45))));
    s += 0.45 * smoothstep(0.72, 0.95, dot(r, normalize(float3(-0.62, -0.55, 0.55))));
    s += 0.30 * smoothstep(0.75, 0.97, dot(r, normalize(float3(0.20, -0.70, 0.68))));
    return s;
}


float3 nk_film_texel(uint i)
{
    uint c = NK_FILM[i & 31u];
    return fn_to_linear(float3(uint3(c >> 16u, c >> 8u, c) & 255u) / 255.0);
}

float3 nk_film(float t)
{
    float at = frac(t) * 32.0 + 31.5;
    return lerp(nk_film_texel(uint(at)), nk_film_texel(uint(at) + 1u), frac(at));
}

// Pink, violet, blue, cyan and back: the shimmer of the pearl.
float3 nk_rainbow(float t)
{
    return float3(0.62, 0.60, 0.88) + float3(0.38, 0.38, 0.12) * cos(6.2832 * (t + float3(0.02, 0.47, 0.75)));
}

float3 nk_metal(NkView w, float3 colour, float rough)
{
    float s = lerp(nk_studio(reflect(-w.v, w.n)), 0.35 + 0.50 * saturate(w.key), rough);
    float3 c = colour * (0.07 + 0.95 * s) + lerp(colour, 1.0, 0.45) * (1.7 * pow(saturate(s - 0.62), 1.4));
    return lerp(colour, c, NEKO_LIGHT);
}

// ---- styles -------------------------------------------------------------------------------------------------------

// Colour of a lit surface without its glow. `hair`: braids keep their hair colour in every style.
float3 nk_shade(uint style, NkView w, float3 colour, bool hair)
{
    float most = max(colour.r, max(colour.g, colour.b)), least = min(colour.r, min(colour.g, colour.b));
    float vivid = saturate((most - least) / max(most, 1e-3));
    float3 white = nk_rim(w) * float3(0.95, 0.97, 1.0);
    if (hair && style >= GOLD)
    {
        return nk_matte(w, colour, 0.25, 0.8, float3(0.45, 0.42, 0.55)) + white;
    }
    if (style == GOLD)
    {
        // Everything but the carbon cloth is metal; the cloth has a clear coat.
        float metal = smoothstep(0.012, 0.04, most);
        float s = nk_studio(reflect(-w.v, w.n));
        float3 coat = colour * float3(0.42, 0.52, 0.95) * (0.6 + 1.6 * s) + 0.10 * pow(saturate(s - 0.35), 2.0) + 0.05 * pow(1.0 - w.nv, 3.0) * float3(0.6, 0.8, 1.0);
        float3 gold = nk_metal(w, colour * lerp(1.0, float3(0.76, 0.60, 0.46), saturate(vivid * 2.0)), 0.10);
        return lerp(lerp(colour, coat, NEKO_LIGHT), gold, metal) + white * 0.8;
    }
    if (style == HOLO)
    {
        // Colours, roughness and metal as in the compiled shader of MI_HoodieBlast_MeowHolofoil_Body; only the light on
        // them is ours. Foil (hood, chest, legs; painted magenta) has the oil film, glitter cloth (sleeves, skirt;
        // painted green) a film of its own along the outline. Gear is neutral.
        float lean = (min(colour.r, colour.b) - colour.g) / max(most, 1e-3);
        float foil = smoothstep(0.12, 0.30, lean), cloth = smoothstep(0.12, 0.30, -lean) * (1.0 - smoothstep(0.55, 0.75, vivid));
        float f = max(1.0 - w.nv, 1e-4);

        float3 base = lerp(colour, most, saturate(foil + cloth));
        float rough = 0.40, metal = 0.63;
        // SilkBaseColorBrightness 0.8, SilkEdgeTint, SilkEdgeAniso 0.3, SilkFresnelMax 1.2; ThinFilmScale 2, -Warp 2,
        // -Offset 0.535872, -Intensity 4, RoughnessInfluence 0.368.
        float silkRough = 0.30 * lerp(1.0, 0.3, f);
        float shown = 4.0 * saturate(f - 0.368 * 0.99 * silkRough * f) * NEKO_OIL;
        float3 silk = saturate(lerp(0.8 * most, float3(0.140, 0.286, 0.359), f)) + shown * nk_film(2.0 * f * f + 0.535872);
        // GlitterFalloffRadius 1.9, GlitterThinfilmOpacity 4, GlitterFilmPower 0.5. The noise it adds needs UVs: its mean.
        float fall = pow(f, 1.9);
        float3 glitter = most + 4.0 * fall * NEKO_OIL * nk_film(0.25 + sqrt(fall));

        base = lerp(lerp(base, glitter, cloth), silk, foil);
        rough = lerp(lerp(rough, 0.55, cloth), silkRough, foil); // 0.28 on normals scattered by flakes
        metal = lerp(lerp(metal, 0.89, cloth), saturate(1.2 - 1.2 * f), foil);
        base = saturate(base);
        float studio = nk_studio(reflect(-w.v, w.n));
        float mirror = lerp(studio * studio * 0.75 + 0.25 * studio, 0.10 + 0.62 * smoothstep(-0.25, 1.0, w.key) + 0.18 * studio, saturate(1.8 * rough - 0.30));
        float soft = 0.22 + 0.70 * smoothstep(-0.55, 0.75, w.key);
        float3 c = base * (1.0 - metal) * soft + lerp(0.06, base, metal) * (0.05 + 1.55 * mirror);
        c = lerp(base, c, NEKO_LIGHT);
        float glow = smoothstep(0.4, 0.7, vivid) * (1.0 - foil) * (1.0 - cloth);
        return lerp(c, nk_matte(w, colour, 0.2, 1.0, 0.6), glow) + white;
    }
    if (style == ICE)
    {
        float gem = smoothstep(0.25, 0.6, vivid);
        float3 pearl = nk_matte(w, colour * float3(0.64, 0.69, 0.84), 0.30, 1.2, float3(0.36, 0.46, 0.72)) + 0.10 * (nk_rainbow(w.nv + 0.4 * w.n.y) - 0.5);
        pearl = lerp(pearl, nk_metal(w, colour * float3(0.60, 0.70, 0.90), 0.15), 0.5);
        float s = nk_studio(reflect(-w.v, w.n));
        float3 ice = colour * float3(0.3, 0.68, 1.10) * (0.38 + 0.80 * s) + 0.9 * pow(saturate(s - 0.65), 1.4) + pow(1.0 - w.nv, 3.0) * float3(0.35, 0.75, 0.85);
        return lerp(pearl, lerp(colour, ice, NEKO_LIGHT), gem) + white;
    }
    if (style == GALAXY)
    {
        // Vest and shoes: black, with a cyan edge that breathes (AdvancedEmissiveColor, -FresnelPower 4, SineSpeed 0.2).
        float breath = lerp(0.4, 1.0, 0.5 + 0.5 * sin(0.2 * 0.6283185 * cm_time()));
        float edge = pow(1.0 - w.nv, 4.0) * (1.0 - smoothstep(0.02, 0.10, most));
        return nk_matte(w, colour, 0.0, 0.8, float3(0.40, 0.55, 0.75)) + NEKO_LIGHT * breath * edge * float3(0.192, 1.245, 1.5) + white * float3(0.35, 0.95, 1.0);
    }
    float bright = smoothstep(0.02, 0.12, most);
    float3 shadow = style == ROAR ? float3(0.50, 0.42, 0.45) : float3(0.44, 0.50, 0.68);
    colour *= style == ROAR ? lerp(0.55, 0.88, smoothstep(0.2, 0.6, vivid)) : 1.0;
    return nk_matte(w, colour, 0.45 * bright, 0.12, shadow) + white * lerp(0.7, 0.85, bright);
}

float3 nk_lit(uint style, NkView w, NkSurface s, bool hair)
{
    float3 c = nk_shade(style, w, s.colour, hair);
    // The LEDs breathe a little.
    float pulse = 1.0 + 0.08 * sin(2.2 * cm_time());
    float3 light = s.colour * (0.72 + 0.35 * s.glow) + 0.08 * s.glow;
    return lerp(c, light * max(pulse, 0.0) * NEKO_GLOW, smoothstep(0.0, 0.35, s.glow));
}

float nk_hash(float x)
{
    // Integers: the usual frac(sin(x) * big) gives other values on every GPU.
    uint h = asuint(x + 1000.5) * 0x9E3779B1u;
    h = (h ^ (h >> 15u)) * 0x2C1B3C6Du;
    h = (h ^ (h >> 12u)) * 0x297A2D39u;
    return float((h ^ (h >> 15u)) >> 8u) / 16777216.0;
}

// ---- night sky of Galaxy ------------------------------------------------------------------------------------------
// From the compiled shader of MI_HoodieBlast_Meow_Galaxy_Body. The sky is not on the cloth: it is looked up with the
// direction from the camera to the pixel, so she is a window to it. Left out: the two other sides of the box it is
// projected from, which only show beyond the edges of a 90 degree picture.

bool nk_is_sky(float3 stored)
{
    return stored.b > 0.5 * (NK_DIM + NK_SKY) && stored.b < 0.60;
}

// The pack's picture "matcap" (`sky_picture` in prepare.py): the nebula in RGB; in A small stars, bright stars, twinkle
// and flames, 128 x 128 each. Every one repeats.
float4 nk_picture(uint2 texel)
{
    return MatcapArray.Load(int4(texel, cm_profile().matcap_tex_slot, 0));
}

float3 nk_nebula(float2 uv)
{
    float2 at = frac(uv) * 256.0 + 255.5, f = frac(at);
    uint2 i = uint2(at);
    float3 a = lerp(nk_picture(i & 255u).rgb, nk_picture((i + uint2(1u, 0u)) & 255u).rgb, f.x);
    float3 b = lerp(nk_picture((i + uint2(0u, 1u)) & 255u).rgb, nk_picture((i + 1u) & 255u).rgb, f.x);
    return fn_to_linear(lerp(a, b, f.y));
}

float nk_sheet(uint2 corner, float2 uv)
{
    float2 at = frac(uv) * 128.0 + 127.5, f = frac(at);
    uint2 i = uint2(at);
    float a = lerp(nk_picture(corner + (i & 127u)).a, nk_picture(corner + ((i + uint2(1u, 0u)) & 127u)).a, f.x);
    float b = lerp(nk_picture(corner + ((i + uint2(0u, 1u)) & 127u)).a, nk_picture(corner + ((i + 1u) & 127u)).a, f.x);
    return lerp(a, b, f.y);
}

float2 nk_turned(float2 p, float angle)
{
    float s, c;
    sincos(angle, s, c);
    return float2(p.x * c - p.y * s, p.y * c + p.x * s);
}

float3 nk_sky(uint2 px, float3 stored, NkView w)
{
    float time = cm_time();
    float2 lens = tan(0.5 * max(FovY, 0.35)) * float2(max(Aspect, 0.5), 1.0);
    float2 ndc = (float2(px) + 0.5) / float2(RenderWidth, RenderHeight) * float2(2.0, -2.0) + float2(-1.0, 1.0);
    float3 v = -normalize(float3(ndc * lens, 1.0)); // from the pixel to the camera: +X right, +Y up, +Z ahead
    // RotationAmount 0.1; the wider the lens the bigger the sky.
    float2 at = float2(v.z * 0.0998 - v.x * 0.9950, v.y);
    float zoom = 3.0 - 2.0 * saturate((lens.x - 0.414) * 1.477105);

    // Galaxy_Tiling 0.33, Galaxy_RotationSpeed 0.01, StarSaturation 0.5
    float3 nebula = nk_nebula(nk_turned(0.33 * zoom * at - 0.5, 0.25 * 6.2832 * 0.01 * time * NEKO_DRIFT) + 0.5);
    float3 star = lerp(nebula, dot(nebula, float3(0.2126, 0.7152, 0.0722)), 0.5);
    // SmallStar_Tiling 5, SmallStar_RotationSpeed -0.125, StarBrightness_Color1 300
    float small = nk_sheet(uint2(0u, 0u), nk_turned(5.0 * zoom * at - 0.5, -0.125 * 0.25 * time * NEKO_DRIFT) + 0.5);
    float3 c = lerp(nebula, 300.0 * star, small * small);
    // BrightStar_Tiling 3, StarBrightness_Color2 950. The twinkle moves over the cloth in Fortnite, here over the picture.
    float bright = nk_sheet(uint2(128u, 0u), 3.0 * zoom * at);
    float twinkle = nk_sheet(uint2(0u, 128u), 2.0 * at + float2(0.133, 0.2) * time * NEKO_TWINKLE);
    c = lerp(c, 950.0 * star, bright * bright * twinkle);
    // AccentRimBrightness 10, EdgeFresnel, EdgeFresnel_GradientSpeed_Y 0.07, Galaxy_FresEX 8
    float flame = nk_sheet(uint2(128u, 128u), at + float2(0.0, 0.07 * time));
    float edge = pow(1.0 - w.nv, 8.0);
    c = lerp(c, lerp(10.0 * nebula, float3(1.094, 7.153, 10.0), flame), edge);
    // Galaxy_GlobalBrightness 2, GalaxyEmissiveGradientOpacity, Galaxy Emissive Gradient Color
#ifdef NK_HOOD
    float opacity = 4.0;
#else
    float opacity = 3.0;
#endif
    float glow = saturate(stored.g);
    c = 0.75 * 2.0 * c + opacity * glow * glow * float3(0.281, 1.347, 2.0);
    return min(c, 6.0) * NEKO_SKY;
}

// ---- LED face -----------------------------------------------------------------------------------------------------

float3 nk_gradient(uint style, float t)
{
    float3 a, b, c; // top, middle, bottom of the face
    if (style == ROAR)        { a = float3(1.00, 0.10, 0.07); b = float3(1.00, 0.13, 0.05); c = float3(1.00, 0.20, 0.05); }
    else if (style == GOLD)   { a = float3(0.95, 0.52, 0.10); b = float3(1.00, 0.62, 0.26); c = float3(1.00, 0.36, 0.06); }
    else if (style == HOLO)   { a = float3(0.30, 0.80, 0.55); b = float3(0.90, 0.62, 0.30); c = float3(1.00, 0.18, 0.62); }
    else if (style == ICE)    { a = float3(0.22, 0.62, 0.90); b = float3(0.30, 0.76, 0.95); c = float3(0.08, 0.50, 0.95); }
    else if (style == GALAXY) { a = float3(0.55, 0.08, 0.72); b = float3(0.95, 0.24, 0.80); c = float3(0.05, 0.70, 0.90); }
    else                      { a = float3(1.00, 0.12, 0.45); b = float3(0.95, 0.24, 0.55); c = float3(0.03, 0.72, 0.65); }
    return lerp(lerp(a, b, smoothstep(0.0, 0.5, t)), c, smoothstep(0.42, 0.68, t));
}

bool nk_on_screen(float3 stored)
{
    return stored.b > NK_SCREEN - 0.04;
}

float3 nk_screen(uint style, NkView w, uint2 px, float sceneD, float3 stored)
{
    float time = cm_time();
    float distance = cm_linearize_depth(sceneD);
    float cm = fn_pixels_per_cm(distance);
    // Height in cm along her up direction: stripes stay level when the camera does not.
    float2 at = (float2(px) - 0.5 * float2(RenderWidth, RenderHeight)) / cm;
    // Every few seconds the picture jumps sideways in bands for a moment.
    float beat = floor(time * 12.0);
    float jump = nk_hash(floor(time / 5.0)) * 4.5;
    bool torn = NEKO_GLITCH > 0.0 && frac(time / 5.0) * 5.0 > jump && frac(time / 5.0) * 5.0 < jump + 0.25;
    // Clamped as int2: clamp(x, 0.0, float(RenderWidth) - 1.0) came out as 0 from D3DCompile (as run by Proton).
    float shift = torn ? (nk_hash(floor(at.y * 0.9) + beat) - 0.5) * 2.4 * NEKO_GLITCH : 0.0;
    int2 beside = clamp(int2(round(float2(px) + float2(shift * cm, 0.0))), int2(0, 0), int2(RenderWidth - 1u, RenderHeight - 1u));
    float3 other = nk_stored(uint2(beside));
    bool usable = ProfileMask.Load(int3(beside, 0)) == TargetProfileId && nk_on_screen(other);
    float3 texel = lerp(stored, other, usable ? 1.0 : 0.0);
    // The gradient has five bits in BC1: average it over the neighbourhood.
    float sum = 0.0, count = 0.0;
    [loop]
    for (uint i = 0u; i < 12u; ++i)
    {
        float s, c;
        sincos(2.4 * float(i), s, c);
        int2 to = int2(round(float2(px) + float2(c, s) * sqrt((float(i) + 0.5) / 12.0) * clamp(1.2 * cm, 1.0, 24.0)));
        if (any(to < 0) || any(to >= int2(RenderWidth, RenderHeight)) || ProfileMask.Load(int3(to, 0)) != TargetProfileId)
        {
            continue;
        }
        float b = nk_stored(uint2(to)).b;
        if (b > NK_SCREEN - 0.04)
        {
            sum += b;
            count += 1.0;
        }
    }
    float t = saturate(((count > 0.0 ? sum / count : texel.b) - NK_SCREEN) / NK_SCREEN_SPAN);

    bool closed = false;
    if (NEKO_BLINK_EVERY > 0.0)
    {
        float turn = time / NEKO_BLINK_EVERY;
        float since = (frac(turn) - 0.8 * nk_hash(floor(turn) + 3.0)) * NEKO_BLINK_EVERY;
        closed = since > 0.0 && since < 0.16;
    }
    float ink = smoothstep(0.25, 0.60, closed ? texel.g : texel.r);
    float halo = smoothstep(0.0, 0.5, closed ? texel.g : texel.r);

    float3 c = nk_gradient(style, t);
    c = lerp(c, 1.0, 0.02) * (0.74 + 0.20 * w.nv);
    float lines = 0.5 + 0.5 * sin(6.2832 * (at.y / 0.55 + 0.35 * time));
    // Too fine to draw from far away: they would shimmer.
    c *= 1.0 - NEKO_SCANLINES * lines * smoothstep(1.5, 4.0, 0.55 * cm);
    c = lerp(c, 1.0, 0.25 * halo * (1.0 - ink));
    c = lerp(c, float3(1.35, 1.35, 1.35), ink);
    float nh = saturate(dot(w.n, normalize(normalize(NK_KEY) + w.v)));
    c += NEKO_LIGHT * (0.12 * pow(1.0 - w.nv, 3.0) + 0.25 * smoothstep(0.4, 0.95, pow(nh, 80.0)));
    return c * NEKO_SCREEN;
}

void nk_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, NEKO_SATURATION), 0.0);
    HdrColorOut[px] = float4(color * (NEKO_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}
