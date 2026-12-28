// Fortnite's Character_MeowKnaw ("Spice") as custom materials (cs_5_1, `replace_uber`). Included by spice_*.hlsl.
// Sequin colours, sparkle, cloth fuzz, brightness ramp and the pulse of the face follow the compiled shaders of MI_MeowKnaw_Body
// and MI_MeowKnaw_FaceAcc with the values of those instances. The light on them is ours, matched to the lobby recording.
#ifndef SPICE
#define SPICE
#include "smooth_light.hlsli"
#include "spice_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- texture code, shared with prepare.py, which reads the numbers from here --------------------------------------
// Suit and tail, linear. Red: how much of the texel is gold. Green / red: the sequin's random number, from which both its
//   colour and its moment follow. Blue: relief and cavities times SHADE, on gold and cloth alike.
// Head. Up to PLAIN the painted colour. Red 1: the glow of eyes and mouth; green is the mask of the pulse, blue the red of the
//   emissive texture, whose green and blue follow from it. Weaker emission is painted in, divided by LIT, the light on it.
static const float SC_SHADE = 0.60;
static const float SC_PLAIN = 0.60;
static const float SC_LIT = 1.30;

float sc_power(float x, float e)
{
    return pow(max(x, 1e-4), e);
}

// Read this before `sc_view`: fetched after the camera is solved, Proton's D3DCompile returned black (seen on Sugar).
float3 sc_texel(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return cm_base_color(px);
#else
    return SavedAlbedo.Load(int3(px, 0)).rgb;
#endif
}

// ---- light --------------------------------------------------------------------------------------------------------

static const float3 SC_EDGE_LEFT = float3(-0.92, 0.22, 0.20);  // the strong one of this lobby, warm white
static const float3 SC_EDGE_RIGHT = float3(0.90, 0.20, -0.40);

struct ScView
{
    float3 n, v;
    float nv, key, nh, left, right, rim;
    float turned; // `left`, but not much more than the bare surface has: around the cut-out eyes the smooth normal leans into the hole
};

ScView sc_view(uint2 px, float sceneD)
{
    ScView w;
    w.n = normalize(sl_view_normal(px, sceneD));
    w.v = cm_view_dir(px, sceneD);
    w.nv = saturate(dot(w.n, w.v));
    w.key = dot(w.n, normalize(SL_KEY));
    w.nh = saturate(dot(w.n, normalize(normalize(SL_KEY) + w.v)));
    w.left = dot(w.n, normalize(SC_EDGE_LEFT));
    w.turned = min(w.left, dot(sl_depth_normal(px, sceneD), normalize(SC_EDGE_LEFT)) + 0.10);
    w.right = dot(w.n, normalize(SC_EDGE_RIGHT));
    float outline = sl_outline(px, sceneD, w.n);
    w.rim = smoothstep(0.55, 0.80, 1.0 - w.nv) * outline * (smoothstep(0.45, 0.80, w.left) + 0.35 * smoothstep(0.50, 0.85, w.right)) * SPICE_LIGHT;
    return w;
}

float3 sc_key(ScView w, float3 shadow, float3 lit)
{
    return lerp(float3(1.0, 1.0, 1.0), lerp(shadow, lit, smoothstep(-0.55, 0.75, w.key)), SPICE_LIGHT);
}

// ---- suit ---------------------------------------------------------------------------------------------------------

// FN_Character_Atlas, first row, green: the ramp over the view angle that Fortnite calls metal LUT.
float sc_ramp(ScView w)
{
    static const float RAMP[16] = { 0.25, 0.42, 0.84, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.58, 0.20, 0.055, 0.10, 0.64, 1.0, 1.0 };
    float x = w.nv * 15.0;
    uint i = min(uint(x), 14u);
    return lerp(RAMP[i], RAMP[i + 1u], x - float(i));
}

float sc_hash(float3 c)
{
    return frac(sin(dot(c, float3(12.9898, 78.233, 37.719))) * 43758.547);
}

float sc_noise(float3 p)
{
    float3 c = floor(p), f = p - c;
    f = f * f * (3.0 - 2.0 * f);
    float4 a = float4(sc_hash(c), sc_hash(c + float3(1, 0, 0)), sc_hash(c + float3(0, 1, 0)), sc_hash(c + float3(1, 1, 0)));
    float4 b = float4(sc_hash(c + float3(0, 0, 1)), sc_hash(c + float3(1, 0, 1)), sc_hash(c + float3(0, 1, 1)), sc_hash(c + float3(1, 1, 1)));
    float4 z = lerp(a, b, f.z);
    return lerp(lerp(z.x, z.y, f.x), lerp(z.z, z.w, f.x), f.y);
}

// Fortnite: noise(time + number)^4 * caustics^2 * 50 * SparkleColor. The noise is black or white and changes 64 times a second, which its
// anti-aliasing blurs to the mean of 0.47 with a slight shimmer; that is what is written here. The caustics are soft
// bands of 10 to 30 cm that wander over the UVs. Without UVs they hang on the way the surface faces, so they stay on the body.
float3 sc_sparkle(float number, float3 world)
{
    float t = CameraPosAndTime.w;
    float flake = 0.47 + 0.30 * sin(6.2831853 * (frac(1.3 * t) + 7.0 * number));
    float band = smoothstep(0.48, 0.90, sc_noise(world * 2.3 + float3(0.31, 0.17, 0.23) * t));
    return float3(1.0, 0.799, 0.509) * (1.7 * SPICE_SPARKLE * flake * band * band);
}

// Straight up to 0.5, then bends towards 1: highlights turn cream, the gold below keeps its hue.
float3 sc_shoulder(float3 x)
{
    return lerp(x, 1.0 - 0.5 * exp(1.0 - 2.0 * x), step(0.5, x));
}

float3 sc_gold(float number, float shade, float3 world, ScView w)
{
    // SequinFalloffColor01 and 02 over the number; SequinFresnel 0.1 makes the 0.9 (LIKELY), SequinBrightness 2.4 the 2.3.
    // 0.85: Fortnite's picture is softened by its anti-aliasing, measured against the recording.
    float t = (lerp(0.39, number, 0.85 * SPICE_SEQUINS) + 0.5) * 0.9;
    float3 base = saturate(lerp(float3(0.887, 0.597, 0.200), float3(0.227, 0.147, 0.0685), t) * 2.3);
    // Metal of roughness 0.73: wide lobes only
    float3 lobes = lerp(float3(0.24, 0.24, 0.26), float3(0.42, 0.42, 0.42), smoothstep(-0.6, 0.8, w.key));
    lobes += 0.22 * pow(w.nh, 6.0);
    lobes += float3(1.0, 0.98, 0.94) * (2.4 * smoothstep(0.45, 1.0, w.left) + 0.35 * smoothstep(0.35, 1.0, w.right));
    float3 c = base * float3(1.04, 0.97, 0.86) * shade * lerp(float3(0.5, 0.5, 0.5), lobes, SPICE_LIGHT); // tint: the lobby's warm light
    return sc_shoulder(c + sc_sparkle(number, world) * 0.25) + 0.4 * w.rim;
}

float3 sc_cloth(float shade, ScView w)
{
    float f = 1.0 - w.nv;
    float3 c = float3(0.0130, 0.0160, 0.0152) * shade;
    c *= 1.0 + 10.0 * saturate(0.62 * 0.5 * sc_power(f, 2.3));        // ClothFuzz: exponent 2.3, blend 0.5, mean of its texture 0.62
    c *= 1.0 + 0.2 * (sc_ramp(w) - 1.0);                               // MetalLutIntensity
    c *= sc_key(w, float3(0.42, 0.48, 0.66), float3(1.08, 1.13, 1.38)) * (1.0 - 0.55 * f * f);  // the lobby hardly lights what turns away
    c += (0.006 * pow(w.nh, 5.0) + 0.012 * smoothstep(0.50, 1.0, w.left) + 0.006 * smoothstep(0.40, 1.0, w.right)) * float3(0.95, 0.97, 1.0) * SPICE_LIGHT;
    return c + 0.03 * w.rim * float3(1.0, 0.98, 0.95);
}

float3 sc_suit(float3 lin, float3 world, ScView w)
{
    float gold = smoothstep(0.10, 0.90, lin.r);
    float number = saturate(lin.g / max(lin.r, 0.05));
    float shade = lin.b / SC_SHADE;
    return lerp(sc_cloth(shade, w), sc_gold(number, shade, world, w), gold);
}

// ---- head ---------------------------------------------------------------------------------------------------------

// Eyes and mouth: the emissive texture plus AdvancedEmissiveColor times a mask and 1.8 to 3.7, a sine of 5 seconds. Its colour is orange
// throughout; the yellow comes from Fortnite's tone curve, fitted here to the recording by the green channel.
float3 sc_glow(float mask, float e)
{
    float paint = sl_to_linear(max(0.06, 0.16 + 0.85 * (e - 0.4)).xxx).x;
    float pulse = 2.75 + 0.95 * SPICE_PULSE * sin(1.2566371 * CameraPosAndTime.w);
    float g = 2.4 * SPICE_GLOW * sc_power(paint + 0.11 * (1.0 - mask) + 0.455 * pulse * mask, 1.6);
    return 1.0 - exp(-float3(5.0 * g / (g + 0.6), g, 0.07 + 0.155 * g));
}

float3 sc_head(float3 lin, ScView w, out float glow)
{
    float3 stored = sl_to_stored(lin);
    glow = smoothstep(0.80, 0.94, stored.r);
    float3 base = sl_to_linear(saturate(stored / SC_PLAIN));
    float3 c = base * sc_key(w, float3(0.66, 0.70, 0.85), float3(1.50, 1.48, 1.70));
    c += base * (0.5 * sc_power(1.0 - w.nv, 3.0)) * SPICE_LIGHT;       // subsurface, fresnel exponent 3, strength 0.5
    c += saturate(2.0 * base.r) * (0.012 + 0.030 * pow(w.nh, 10.0) + 0.05 * pow(w.nh, 40.0) + 0.55 * sc_power(smoothstep(0.60, 1.0, w.turned), 2.0)) * SPICE_LIGHT;
    c += 0.6 * w.rim;
    return lerp(c, sc_glow(stored.g, stored.b), glow);
}

// ---- output -------------------------------------------------------------------------------------------------------

// What leaves this pass runs through a tone curve once more, which would turn orange and gold yellow. This undoes it.
void sc_write(uint2 px, float3 color)
{
    float3 c = -log(1.0 - clamp(color, 0.0, 0.95)) / 0.8;
    HdrColorOut[px] = float4(c * (SPICE_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
