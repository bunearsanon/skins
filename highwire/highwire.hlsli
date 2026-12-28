// Fortnite's Character_VitalPsych (Pack Leader Highwire) for VODKA's custom materials (cs_5_1, `replace_uber`).
// Included by hw_*.hlsl. The style is the profile's `rim_power` in shader.toml: 1 Pack Leader, 2 Kinetic Rush,
// 3 Neon Citrus, 4 MEGA Wave. Colours and formulas follow the compiled shaders of her materials; the light on them is ours.
#ifndef HIGHWIRE
#define HIGHWIRE
#include "smooth_light.hlsli"
#include "highwire_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Values are sRGB-coded. Pack Leader: up to PLAIN a plain colour, stored PLAIN times as bright; above it what is special,
// ice on the body and the glow of the teeth on the mask.
// Super Levels, by zone of the suit:
//   suit       red SUIT..1: how near the next wire is, over REACH of Fortnite's distance; green and blue 0.4 + SWING * cos, sin of
//              the place in the noise
//   accent     only green, secondary only blue, LOW..1: cavities and relief; red up to 0.4 in secondary: its own glow (fur, claws)
//   paint      grey up to PAINT; from 0.4 to 0.5 where it glows
//   glow       white: teeth
static const float HW_PLAIN = 0.78;
static const float HW_SUIT = 0.60;
static const float HW_REACH = 0.55;
static const float HW_SWING = 0.30;
static const float HW_LOW = 0.45;
static const float HW_PAINT = 0.30;

uint hw_style()
{
    return clamp(uint(cm_profile().rim_power + 0.5), 1u, 4u);
}

float3 hw_stored(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return sl_to_stored(cm_base_color(px));
#else
    return sl_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
#endif
}

float hw_top(float3 c)
{
    return max(max(c.r, c.g), max(c.b, 1e-4));
}

float hw_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// ---- light --------------------------------------------------------------------------------------------------------

struct HwView
{
    float3 n, v;
    float nv, key, edge, studio, shine; // edge: the white line of the lobby; shine: tight highlight of the key light
};

HwView hw_view(uint2 px, float sceneD)
{
    HwView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    float outline = sl_outline(px, sceneD, w.n);
    w.edge = smoothstep(0.58, 0.76, 1.0 - w.nv) * outline * sl_back_light(w.n) * HIGHWIRE_LIGHT;
    w.studio = sl_studio(reflect(-w.v, w.n));
    float nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    w.shine = pow(max(nh, 1e-4), 40.0) * HIGHWIRE_LIGHT;
    return w;
}

// Soft key light from the upper left with bluish shadow.
float3 hw_matte(HwView w, float3 colour)
{
    float light = smoothstep(-0.55, 0.75, w.key);
    return colour * lerp(1.0, lerp(float3(0.42, 0.45, 0.56), 1.18, light), HIGHWIRE_LIGHT);
}

// The metal's ramp over N.V (curve atlas, row 39: 43 to 216 of 255), then a painted studio in it.
float3 hw_metal(HwView w, float3 colour, float mirror)
{
    float ramp = lerp(0.17, 0.85, smoothstep(0.2, 0.95, w.nv));
    float soft = 0.30 + 0.70 * smoothstep(-0.5, 0.9, w.key);
    float3 c = colour * lerp(soft, ramp * 0.55 * soft + 0.85 * w.studio, mirror);
    return lerp(colour, c + 0.35 * w.shine * mirror * lerp(colour, 1.0, 0.4), HIGHWIRE_LIGHT);
}

float3 hw_tone(float3 x)
{
    x *= 0.6;
    return saturate((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14));
}

// For light brighter than white: Fortnite's tone curve, then the way back through the one that follows this pass, so that
// bright colours turn the way they do there.
float3 hw_bright(float3 c)
{
    float3 shown = hw_tone(c);
    return -log(1.0 - min(shown, 0.95)) / 0.8 / HIGHWIRE_BRIGHTNESS;
}

void hw_write(uint2 px, float3 color)
{
    color = max(lerp(dot(color, float3(0.2126, 0.7152, 0.0722)), color, HIGHWIRE_SATURATION), 0.0);
    HdrColorOut[px] = float4(color * (HIGHWIRE_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

// ---- Pack Leader --------------------------------------------------------------------------------------------------

// Ice: CrystalGradient over (1 - N.V)^0.6, from navy over violet to blue, and light inside that is strongest at the edges.
float3 hw_ice(HwView w, float3 colour)
{
    float away = 1.0 - w.nv;
    float at = hw_power(away, 0.6);
    float3 body = lerp(float3(0.0, 0.0086, 0.0273), float3(0.067, 0.013, 0.847), smoothstep(0.0, 0.5, at));
    body = lerp(body, float3(0.0, 0.15, 0.70), smoothstep(0.5, 1.0, at));
    float inside = hw_power(away, 2.4) + 0.3;
    float3 light = lerp(float3(0.033, 0.045, 0.127), float3(0.0, 0.305, 1.0), saturate(inside));
    float3 c = body * 0.75 + light * 0.7 + colour * float3(0.45, 0.55, 0.95) * (0.25 + 0.75 * smoothstep(-0.4, 0.8, w.key));
    c += w.shine * 0.5 + 0.16 * w.studio * float3(0.75, 0.70, 1.0);
    return hw_bright(c * HIGHWIRE_ICE) + w.edge * 0.5;
}

// Clothes and hardware: real metalness and roughness from GBuffer1/2 when bound.
float3 hw_clothes(uint2 px, HwView w, float3 colour, float gloss)
{
    float most = hw_top(colour);
    float vivid = saturate((most - min(colour.r, min(colour.g, colour.b))) / most);
    float grey = 1.0 - smoothstep(0.12, 0.30, vivid);
#ifdef CM_HAS_MATERIAL
    float metal = smoothstep(0.30, 0.65, cm_metalness(px));
    float mirror = lerp(0.45, 0.80, 1.0 - cm_roughness(px));
#else
    float metal = smoothstep(0.20, 0.42, most) * grey;
    float mirror = 0.65;
#endif
    colour *= 1.0 - 0.45 * smoothstep(0.03, 0.12, most) * (1.0 - metal) * (1.0 - smoothstep(0.30, 0.60, vivid)); // breast plate: the ramp keeps it dark
    float fuzz = 0.448 * (10.0 * saturate(0.355 * hw_power(1.0 - w.nv, 4.0)) + 1.0);
    float3 cloth = hw_matte(w, colour * 0.80 * lerp(1.0, saturate(fuzz + 0.35), 0.6));
    cloth += gloss * (0.018 * w.studio + 0.06 * w.shine);
    float3 steel = hw_metal(w, colour * 1.15, mirror);
    return lerp(cloth, steel, metal) + w.edge * lerp(0.15, 0.45, metal) * float3(0.92, 0.96, 1.0);
}

// ---- Super Levels -------------------------------------------------------------------------------------------------

// Parameters of the three materials (linear), Kinetic Rush, Neon Citrus, MEGA Wave
static const float3 HW_BASE[3] = {float3(0.034, 0.002, 0.036), float3(0.0015, 0.024, 0.026), float3(0.0170, 0.0100, 0.0075)};
static const float3 HW_BASE_EDGE[3] = {float3(0.032, 0.0, 0.216), float3(0.0, 0.807, 0.645), float3(0.80, 0.04, 0.192)};
static const float3 HW_LIT_EDGE[3] = {float3(0.144, 0.296, 1.0), float3(0.0, 0.287, 0.30), float3(0.0, 0.0, 0.0)};
static const float3 HW_LINE[3] = {float3(0.599, 0.0, 0.449), float3(0.057, 0.568, 0.253), float3(0.70, 0.4025, 0.105)};
static const float3 HW_LINE_CORE[3] = {float3(0.917, 0.315, 0.766), float3(0.354, 0.943, 0.579), float3(0.70, 0.4025, 0.105)};
static const float3 HW_SECOND[3] = {float3(0.351, 0.0, 0.384), float3(0.008, 0.080, 0.044), float3(0.70, 0.427, 0.154)};
static const float3 HW_SECOND_EDGE[3] = {float3(0.030, 0.117, 0.888), float3(0.0, 0.807, 0.336), float3(0.77, 0.0385, 0.185)};
static const float3 HW_ACCENT[3] = {float3(0.011, 0.202, 0.584), float3(0.0, 0.527, 0.823), float3(0.70, 0.402, 0.105)};
static const float3 HW_COAT[3] = {float3(0.010, 0.010, 0.010), float3(0.180, 0.264, 0.450), float3(0.010, 0.010, 0.010)};
static const float3 HW_COAT_LIT[3] = {float3(0.018, 0.0, 0.030), float3(0.087, 0.151, 0.024), float3(0.0086, 0.0028, 0.0009)};
static const float3 HW_TEETH[3] = {float3(0.16, 1.05, 1.90), float3(0.10, 1.90, 0.62), float3(2.60, 1.05, 0.05)}; // read off the recordings
static const float3 HW_EARS[3] = {float3(0.10, 0.30, 0.55), float3(0.30, 0.55, 0.38), float3(1.30, 0.16, 0.02)};
static const float3 HW_FUR[3] = {float3(1.10, 0.80, 1.25), float3(0.55, 1.25, 2.30), float3(1.75, 0.95, 0.95)};
static const float3 HW_SUIT_EXPONENT = float3(3.2, 3.0, 2.35);

struct HwTexel
{
    float suit, accent, second, coat, glow; // shares, sum 1
    float wire; // Fortnite's distance to the next wire, 0 on it
    float level; // cavities and relief
    float lit; // of the coat
    float fur; // glow of the secondary zone
    float2 turn; // cos, sin of the place in the noise
};

HwTexel hw_texel(float3 s)
{
    HwTexel t;
    float low = min(s.r, min(s.g, s.b));
    t.glow = smoothstep(0.78, 0.92, low);
    t.suit = smoothstep(0.50, 0.58, s.r) * (1.0 - t.glow);
    float rest = 1.0 - t.suit - t.glow;
    t.accent = smoothstep(0.10, 0.25, s.g - s.b) * rest;
    t.second = smoothstep(0.10, 0.25, s.b - s.g) * rest;
    t.coat = saturate(rest - t.accent - t.second);
    t.wire = HW_REACH * (1.0 - saturate((s.r - HW_SUIT) / (1.0 - HW_SUIT)));
    float strong = saturate((max(s.g, s.b) - HW_LOW) / (1.0 - HW_LOW));
    float grey = saturate(s.g / HW_PAINT);
    t.level = lerp(strong, grey, step(0.5, t.coat));
    t.lit = smoothstep(0.34, 0.40, s.g);
    t.fur = saturate((s.r - 0.10) / 0.28);
    t.turn = (s.gb - 0.4) / HW_SWING;
    return t;
}

float hw_phase(float2 turn)
{
    return frac(atan2(turn.y, turn.x) / 6.2831853);
}

// The texture has five or six bits for each of the two numbers: the mean of the neighbours in the suit smooths their steps.
float2 hw_turn(uint2 px, float2 here)
{
    float2 sum = here;
    float count = 1.0;
    int2 most = int2(int(RenderWidth) - 1, int(RenderHeight) - 1);
    [loop]
    for (int k = 0; k < 8; ++k)
    {
        int2 way = int2(k < 3 ? k - 1 : k < 5 ? k * 2 - 7 : k - 6, k < 3 ? -1 : k < 5 ? 0 : 1) * 2;
        int2 at = clamp(int2(px) + way, int2(0, 0), most);
        float3 s = hw_stored(uint2(at));
        float mine = step(HW_SUIT, s.r) * step(min(s.g, s.b), 0.72) * step(length(s.gb - 0.4), 0.42);
        uint profile = ProfileMask.Load(int3(at, 0));
        mine *= profile == TargetProfileId ? 1.0 : 0.0;
        sum += mine * (s.gb - 0.4) / HW_SWING;
        count += mine;
    }
    return sum / count;
}

// Lines across the screen; about two thirds of each one is lit. They fade to their mean where they get too fine to draw.
float hw_scan(uint2 px, float sceneD)
{
    float z = cm_linearize_depth(sceneD);
    float solved = asfloat(EnvState[18]);
    float pitch = HIGHWIRE_SCANLINES * sl_pixels_per_cm(solved > 0.0 ? solved : z);
    float at = frac((float(px.y) - 0.5 * float(RenderHeight)) / max(pitch, 1.0));
    float soft = clamp(1.0 / max(pitch, 1.0), 0.06, 0.5);
    float on = smoothstep(0.0, soft, at) * (1.0 - smoothstep(0.68, 0.68 + soft, at));
    return lerp(0.66, on, smoothstep(2.5, 4.5, pitch));
}

float hw_band(float phase, float from, float to, float soft)
{
    return smoothstep(from - soft, from + soft, phase) * (1.0 - smoothstep(to - soft, to + soft, phase));
}

// Kinetic Rush, Neon Citrus: a dark shiny suit, scan lines along its edges, and wires that light up in moving patches.
float3 hw_wired_suit(HwView w, HwTexel t, float2 turn, float scan, uint k, float exponent, out float3 shine)
{
    float nv = lerp(w.nv, 1.0, 0.06);
    float f = hw_power(1.0 - nv, exponent);
    float soft = 0.35 + 0.65 * scan;
    float3 base = lerp(HW_BASE[k], HW_BASE_EDGE[k], soft * f);
    float3 c = base * (0.45 + 0.8 * w.studio);
    c += (HW_BASE[k] * 2.5 + 0.015) * (0.35 * w.studio + w.shine);
    shine = (HW_LIT_EDGE[k] + 0.10) * (9.0 * f * soft);
    float when = CameraPosAndTime.w * HIGHWIRE_SPEED;
    float phase = hw_phase(turn);
    float wave = 0.5 + 0.5 * sin(6.2831853 * (2.6 * phase + 0.35 * when));
    float other = 0.5 + 0.5 * sin(6.2831853 * (1.0 * phase - 0.17 * when));
    float a = max(hw_power(saturate(wave * (0.80 + 0.20 * other) * 2.2 - 1.15), 1.2), 1e-3);
    float core = saturate(1.0 - t.wire / (0.30 * a));
    float glow = saturate(1.0 - t.wire / (0.55 * a));
    float3 lines = (glow * 0.5) * HW_LINE[k] + core * HW_LINE_CORE[k];
    shine += lines * (HIGHWIRE_WIRES * (1.0 + f));
    return c + shine;
}

// MEGA Wave: black with golden contour lines of the noise, wires inside some of the bands, crimson lines along the edges.
float3 hw_golden_suit(HwView w, HwTexel t, float2 turn, float scan, float exponent)
{
    float phase = frac(hw_phase(turn) + 0.05 * CameraPosAndTime.w * HIGHWIRE_SPEED);
    float soft = 0.004;
    float solid = hw_band(phase, 0.164, 0.180, soft) + hw_band(phase, 0.203, 0.211, soft) + hw_band(phase, 0.340, 0.367, soft)
        + hw_band(phase, 0.390, 0.398, soft) + hw_band(phase, 0.530, 0.547, soft) + hw_band(phase, 0.734, 0.757, soft) + hw_band(phase, 0.945, 0.969, soft);
    float wired = hw_band(phase, 0.180, 0.203, soft) + hw_band(phase, 0.757, 0.945, soft) * saturate((0.945 - phase) / 0.188);
    float mesh = saturate(1.0 - t.wire / max(0.25 * wired, 1e-3)) * step(0.01, wired);
    float gold = saturate(solid + mesh) * (0.35 + 0.65 * scan) * min(HIGHWIRE_WIRES, 1.0);
    float f = saturate((hw_power(1.0 - w.nv, exponent) - 0.05) / 0.95);
    float3 c = hw_matte(w, HW_BASE[2]) + 0.012 * w.studio;
    c += HW_BASE_EDGE[2] * (f * scan * (0.40 + 0.6 * w.studio));
    float3 metal = hw_metal(w, HW_LINE[2], 0.5) * 0.65 + HW_LINE[2] * 0.10;
    return lerp(c, metal, gold);
}

float3 hw_levels(uint2 px, float sceneD, HwView w, float3 stored, uint style, float head)
{
    uint k = style - 2u;
    HwTexel t = hw_texel(stored);
    float3 shine = 0.0; // what of `c` is light of its own
    float scan = hw_scan(px, sceneD);
    float exponent = HW_SUIT_EXPONENT[k] + (k < 2u ? 1.0 * head : 0.0);
    float3 c = 0.0;
    if (t.suit > 0.01)
    {
        float2 turn = hw_turn(px, t.turn);
        float3 suit = 0.0;
        float3 lines = 0.0;
        if (k == 2u)
        {
            suit = hw_golden_suit(w, t, turn, scan, exponent);
        }
        else
        {
            suit = hw_wired_suit(w, t, turn, scan, k, exponent, lines);
        }
        c += t.suit * suit;
        shine += t.suit * lines;
    }
    float away = 1.0 - w.nv;
    float cave = 1.0 - t.level;
    float rise = k == 0u ? smoothstep(0.0, 0.6, away) : k == 1u ? smoothstep(0.2, 0.8, away) : smoothstep(0.1, 1.0, hw_power(away, 1.2));
    float turned = max(k == 0u ? cave : cave * cave, rise);
    float3 second = lerp(HW_SECOND[k], HW_SECOND_EDGE[k], turned);
    float3 metal = hw_metal(w, second * ((0.55 + 0.65 * t.level) * (1.0 - 0.25 * t.fur)), k == 2u ? 0.8 : 0.45) * (k == 2u ? 0.85 : 1.25);
    float3 fur = HW_FUR[k] * (t.fur * (0.25 + 0.55 * hw_power(away, 0.5)));
    c += t.second * (metal + fur);
    shine += t.second * fur;
    float3 accent = hw_metal(w, HW_ACCENT[k] * (0.35 + 0.85 * t.level), 0.75) * 1.25;
    c += t.accent * accent;
    float3 coat = hw_matte(w, HW_COAT[k] * (0.4 + 0.8 * t.level) + HW_COAT_LIT[k] * (1.2 - t.level)) + 0.03 * w.studio + 0.05 * w.shine;
    float3 lamp = lerp(float3(0.10, 0.03, 0.62), HW_EARS[k], head) * HIGHWIRE_GLOW;
    float3 lamps = t.coat * t.lit * lamp * (0.7 + 0.5 * w.nv) + t.glow * HW_TEETH[k] * (0.75 + 0.45 * w.nv) * HIGHWIRE_GLOW;
    c += t.coat * (1.0 - t.lit) * coat + lamps;
    shine += lamps;
    c += w.edge * 0.10;
    cm_mark_added_glow(px, shine, c);
    return hw_bright(c);
}

#endif
