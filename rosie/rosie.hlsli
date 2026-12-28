// Fortnite's Character_SproutKeep_Farm (Rosie) for VODKA's custom materials (cs_5_1, `replace_uber`).
//
// Her body is a glowing jelly in two colours that run into each other, her clothes take two colours of their own. The formulas
// follow the compiled shader of M_SproutKeep_Slurp, the numbers are those of its instances. The lights are ours, as a custom
// material does not know the lobby's; they are matched to Epic's recording.
//
// A profile's `rim_power` in shader.toml is no rim: it says which piece of clothing it is, or which menu entry.
#ifndef ROSIE
#define ROSIE
#include "smooth_light.hlsli"
#include "rosie_settings.hlsli"
#include "rosie_colours.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

// ---- what is chosen in the menu ------------------------------------------------------------------------------------
// EnvState[19], the pack's own word, written by four hidden grains (rosie_switch.hlsli). All zero, the state before anything has
// written it, is the look she comes with.
#define RO_BITS_SPRITE 0u // 5 bits: number in RO_SPRITE
#define RO_BITS_MIX 5u    // 3 bits: 0 both colours, 1 only the first, 2 only the second, 3 swapped; +4 glow
#define RO_BITS_TOP 8u    // 4 bits: 0 original, else number in RO_TOP
#define RO_BITS_BOTTOM 12u // 4 bits
#define RO_WORD 0xFFFFu

uint ro_chosen(uint at, uint bits)
{
    return (EnvState[19] >> at) & ((1u << bits) - 1u);
}

uint ro_number()
{
    return uint(cm_profile().rim_power + 0.5);
}

// ---- texture code, shared with prepare.py, which reads the numbers from here ------------------------------------------
// Stored (sRGB) values. Three kinds of places, told apart by their channels, so that they also blend at the borders:
//   jelly       red 1, green up to SECOND: how far the first colour has gone to the second,
//               blue 0, or in the mouth up to 1: how deep
//   clothes     blue (colour 1) or green (colour 2) from LOW to 1: how bright; red up to WEAR: worn, whitish places; the third 0
//   as painted  every channel at least PLAIN
static const float RO_PLAIN = 0.34;
static const float RO_SECOND = 0.50;
static const float RO_LOW = 0.30;
static const float RO_WEAR = 0.30;
static const float RO_MOST = 1.25; // how bright a cloth can be, 1 = its colour

struct RoTexel
{
    float jelly, plain; // shares; the rest is cloth
    float second;       // of the jelly: 0 first colour, 1 second
    float deep;         // of the jelly: 1 inside the mouth
    float cloth2;       // of the cloth: the same
    float bright, wear;
    float3 paint;
};

// To be read before the camera is solved: after it D3DCompile's code reads black (sl_solve_camera).
float3 ro_stored(uint2 px)
{
#ifdef CM_HAS_MATERIAL
    return sl_to_stored(saturate(cm_base_color(px)));
#else
    return sl_to_stored(saturate(SavedAlbedo.Load(int3(px, 0)).rgb));
#endif
}

RoTexel ro_texel(float3 c)
{
    RoTexel t;
    t.plain = saturate((min(c.r, min(c.g, c.b)) - 0.03) / (RO_PLAIN - 0.05));
    float3 paint = saturate((c - RO_PLAIN) / (1.0 - RO_PLAIN));
    // Where a painted place meets cloth, the cloth's green or blue spills into it. No paint of hers is as green or as blue as that.
    paint = min(paint, float3(1.0, 1.08 * max(paint.r, paint.b) + 0.01, 1.7 * max(paint.r, paint.g) + 0.03));
    paint = lerp(min(paint.r, min(paint.g, paint.b)).xxx, paint, smoothstep(0.7, 1.0, t.plain));
    t.paint = sl_to_linear(paint);
    t.jelly = saturate((c.r - RO_WEAR - 0.06) / 0.5) * (1.0 - t.plain);
    t.second = saturate(c.g / max(c.r * RO_SECOND, 0.05));
    t.deep = saturate((c.b - 0.08) / 0.85) * smoothstep(0.90, 0.97, c.r); // where jelly meets cloth, red falls as blue rises
    float sum = c.g + c.b;
    t.cloth2 = smoothstep(0.3, 0.7, c.g / max(sum, 0.02));
    float b = saturate((sum - RO_LOW) / (1.0 - RO_LOW)), w = saturate(c.r / RO_WEAR);
    t.bright = b * b * RO_MOST;
    t.wear = w * w * (1.0 - t.jelly);
    return t;
}

// ---- light --------------------------------------------------------------------------------------------------------
// View space: +X right, +Y up, +Z towards the camera.

static const float3 RO_KEY = float3(-0.50, 0.58, 0.64);

float ro_shine(float3 n, float3 view, float3 light, float power)
{
    float3 h = normalize(normalize(light) + view);
    return pow(saturate(dot(n, h)), power);
}

float3 ro_jelly_colour(float second)
{
    uint sprite = min(ro_chosen(RO_BITS_SPRITE, 5u), ROSIE_SPRITES - 1u), mix = ro_chosen(RO_BITS_MIX, 3u) & 3u;
    float share = mix == 0u ? second : mix == 1u ? 0.0 : mix == 2u ? 1.0 : 1.0 - second;
    return lerp(RO_SPRITE[2u * sprite], RO_SPRITE[2u * sprite + 1u], share);
}

// Slurp: light that comes out of the body. It is dimmer where the surface throws the key light at the camera, brighter where it
// throws it away (`v460` of the compiled shader), and a clear coat lies on top.
float3 ro_jelly(uint2 px, float sceneD, float3 n, float3 view, float second, float deep)
{
    float3 base = ro_jelly_colour(second);
    float grey = dot(base, float3(0.2126, 0.7152, 0.0722));
    float3 colour = max(lerp(grey.xxx, base, ROSIE_JELLY_SATURATION), 0.0);
    float nv = saturate(dot(n, view));
    float thrown = dot(reflect(-normalize(RO_KEY), n), view);
    float away = max(0.256 - thrown, 0.0);
    away = saturate(away * away);
    float towards = saturate(thrown);
    float thin = 0.12 + 0.55 * pow(1.0 - nv, 3.0); // Fortnite bakes how thick the body is; the rim is always thin
    float3 c = colour * (1.0 + 0.5 * away) * lerp(lerp(0.5, 1.0, thin), 0.5, towards) * ROSIE_JELLY;
    float3 r = reflect(-view, n);
    float fresnel = 0.052 + 0.948 * pow(1.0 - nv, 5.0);
    float wet = 1.1 * ro_shine(n, view, RO_KEY, 420.0) + 0.16 * ro_shine(n, view, RO_KEY, 40.0)
              + 0.55 * ro_shine(n, view, float3(-0.95, 0.35, 0.10), 260.0) + 0.45 * ro_shine(n, view, float3(0.92, 0.30, 0.05), 260.0);
    c += (wet + 0.30 * fresnel * sl_studio(r)) * ROSIE_WET * (1.0 - deep);
    c *= lerp(1.0, (1.0 - ROSIE_MOUTH) * colour / max(max(colour.r, max(colour.g, colour.b)), 0.05), deep); // darker and richer, or an open mouth is as pink as the face
    if ((ro_chosen(RO_BITS_MIX, 3u) & 4u) != 0u) // IsInfinity: a glow that grows towards the rim, with a pale core
    {
        float top = max(base.r, max(base.g, base.b));
        float3 pure = base / max(top, 0.05);
        pure *= pure;
        float edge = (1.0 - nv) * (1.0 - nv);
        float3 shine = (pure * edge + lerp(pure, 1.0, 0.2) * saturate(edge * 1.5 - 0.25)) * 0.85 * ROSIE_GLOW;
        c += shine;
        cm_mark_added_glow(px, shine, c);
    }
    return c;
}

// The lobby's lights from behind, on cloth only. Her compiled materials have no rim and no fuzz: it is light, so all clothes get it.
// Read off the recording (linear, on the screen): next to the left outline white gains 0.15, plaid 0.10 to 0.37, black a little, over
// 5 to 10 mm; the right outline gains next to nothing. Nearly white, partly the cloth's own colour. The line itself is
// Sunspot's (smooth_light.hlsli), with the strong side on her left as recorded and a weaker one on the right.
float3 ro_rim_light(uint2 px, float sceneD, float3 n, float3 view, float3 albedo)
{
    float edge = smoothstep(0.50, 0.75, 1.0 - saturate(dot(n, view)));
    float behind = smoothstep(0.30, 0.62, dot(n, normalize(SL_BACK_LEFT))) + 0.60 * smoothstep(0.35, 0.68, dot(n, normalize(SL_BACK_RIGHT)));
    float top = max(albedo.r, max(albedo.g, albedo.b));
    float amount = lerp(0.22, 0.48, smoothstep(0.03, 0.22, top)) * ROSIE_RIM;
    float3 tint = lerp(float3(0.95, 0.97, 1.0), albedo / max(top, 0.05), 0.35 * smoothstep(0.03, 0.22, top));
    return tint * (edge * behind * sl_outline(px, sceneD, n) * amount);
}

float3 ro_cloth(float3 n, float3 view, float3 albedo, float gloss)
{
    float nv = saturate(dot(n, view));
    float key = saturate(dot(n, normalize(RO_KEY)) * 0.62 + 0.38);
    float3 light = float3(0.30, 0.32, 0.37) + 0.62 * key * float3(1.0, 0.985, 0.96) + 0.10 * saturate(dot(n, normalize(float3(0.9, 0.2, 0.1))));
    float3 c = albedo * light * ROSIE_CLOTH;
    // Fortnite's tone curve in the lobby: white is whiter and pink is pinker than the light alone makes them.
    float top = max(c.r, max(c.g, c.b));
    c *= (1.0 + 1.25 * top) / (1.0 + 1.4 * top * top);
    c = max(lerp(dot(c, float3(0.2126, 0.7152, 0.0722)).xxx, c, ROSIE_CLOTH_SATURATION), 0.0);
    float fresnel = 0.035 + 0.45 * pow(1.0 - nv, 4.0);
    c += (fresnel * lerp(0.10, 1.0, gloss) * sl_studio(reflect(-view, n)) + lerp(0.010, 0.5, gloss) * ro_shine(n, view, RO_KEY, lerp(9.0, 120.0, gloss))) * ROSIE_SHEEN;
    return c;
}

// `legs`: 0 for everything worn above the hips, else 1 shorts, 2 jeans, 3 leggings.
float3 ro_shade(uint2 px, float sceneD, RoTexel t, uint legs, float gloss)
{
    float3 n = normalize(sl_view_normal(px, sceneD));
    float3 view = cm_view_dir(px, sceneD);
    uint pair = ro_chosen(legs == 0u ? RO_BITS_TOP : RO_BITS_BOTTOM, 4u);
    float3 one, two;
    if (legs == 0u)
    {
        one = pair == 0u ? RO_OWN_TOP[0] : RO_TOP[2u * min(pair, ROSIE_PAIRS) - 2u];
        two = pair == 0u ? RO_OWN_TOP[1] : RO_TOP[2u * min(pair, ROSIE_PAIRS) - 1u];
    }
    else
    {
        uint own = 2u * min(legs - 1u, 2u);
        one = pair == 0u ? RO_OWN_BOTTOM[own] : RO_BOTTOM[2u * min(pair, ROSIE_PAIRS) - 2u];
        two = pair == 0u ? RO_OWN_BOTTOM[own + 1u] : RO_BOTTOM[2u * min(pair, ROSIE_PAIRS) - 1u];
    }
    float3 cloth = lerp(one, two, t.cloth2) * t.bright + t.wear;
    float3 albedo = lerp(cloth, t.paint, t.plain);
    float3 c = 0.0;
    if (t.jelly < 0.99)
    {
#ifdef CM_HAS_MATERIAL
        float pbrGloss = gloss > 0.0 ? gloss : saturate(1.0 - cm_roughness(px)) * 0.35;
#else
        float pbrGloss = gloss;
#endif
        c = ro_cloth(n, view, albedo, pbrGloss);
        if (gloss <= 0.0) // not the glasses
        {
            c += ro_rim_light(px, sceneD, n, view, albedo);
        }
    }
    if (t.jelly > 0.01)
    {
        c = lerp(c, ro_jelly(px, sceneD, n, view, t.second, t.deep), t.jelly);
    }
    return c;
}

// ---- lenses -------------------------------------------------------------------------------------------------------
// Fortnite's lenses are glass that lets 80 % through and adds a little of its own white. A custom material cannot be seen through,
// so there are no lenses: what lies inside the rim adds their film itself. Inside is where a piece with another material, a little
// nearer to the camera, is met to the left, right, above and below.

bool ro_is_rim(uint2 px, uint mine, float z, float2 way)
{
    int2 to = clamp(int2(round(float2(px) + way)), int2(0, 0), int2(RenderWidth - 1u, RenderHeight - 1u));
    uint other = ProfileMask.Load(int3(to, 0));
#ifdef RO_PREVIEW_GLASSES // the preview gives every piece a number of its own
    bool rim = other == RO_PREVIEW_GLASSES;
#else
    bool rim = other != 0u && other != mine;
#endif
    if (rim)
    {
        float near = z - cm_linearize_depth(SceneDepth.Load(int3(to, 0)));
        rim = near > 0.002 && near < 0.10;
    }
    return rim;
}

// Pixels to the rim, 0 if there is none within `reach`: in steps, then the last step again pixel by pixel.
float ro_rim(uint2 px, uint mine, float z, float2 way, float reach, float step)
{
    float found = 0.0;
    [loop]
    for (float at = step; at <= reach && found <= 0.0; at += step)
    {
        found = ro_is_rim(px, mine, z, way * at) ? at : 0.0;
    }
    if (found > 0.0)
    {
        [loop]
        for (uint i = 0u; i < 12u && float(i) < step && ro_is_rim(px, mine, z, way * (found - 1.0)); ++i)
        {
            found -= 1.0;
        }
    }
    return found;
}

float3 ro_lens(uint2 px, float sceneD, float3 c)
{
    float z = cm_linearize_depth(sceneD), cm = sl_pixels_per_cm(z);
    float step = max(0.38 * cm, 1.0), reach = 8.2 * cm;
    if (cm < 0.8 || ROSIE_LENS <= 0.0)
    {
        return c;
    }
    float left = ro_rim(px, TargetProfileId, z, float2(-1.0, 0.0), reach, step);
    if (left <= 0.0)
    {
        return c;
    }
    float right = ro_rim(px, TargetProfileId, z, float2(1.0, 0.0), reach, step);
    float up = right > 0.0 ? ro_rim(px, TargetProfileId, z, float2(0.0, -1.0), reach, step) : 0.0;
    float down = up > 0.0 ? ro_rim(px, TargetProfileId, z, float2(0.0, 1.0), reach, step) : 0.0;
    if (down <= 0.0)
    {
        return c;
    }
    // The middle of a chord lies over the middle of the circle: place on the lens, -1..1
    float2 at = 0.5 * float2(left - right, down - up), chord = 0.5 * float2(left + right, up + down);
    at /= float2(sqrt(chord.x * chord.x + at.y * at.y), sqrt(chord.y * chord.y + at.x * at.x));
    float edge = smoothstep(0.55, 1.0, length(at));
    float along = at.y - 0.22 * at.x; // the streak of light in the recording, low on the glass
    float streak = smoothstep(0.12, 0.0, abs(along + 0.52)) * smoothstep(-0.45, 0.0, at.x) * smoothstep(0.75, 0.30, at.x);
    return c * 0.94 + (0.125 + 0.07 * edge + 0.40 * streak) * ROSIE_LENS;
}

// The inverse of 1 - exp(-0.8 x), the curve of the offline preview, as in the other Fortnite packs: what is worked out here is what
// the screen shows. The game's own curve is still to be compared.
void ro_write(uint2 px, float3 color)
{
    color = max(color, 0.0);
    float3 over = max(color - 1.0, 0.0);
    color = -log(1.0 - min(color, 0.95)) / 0.8 + 0.5 * over;
    HdrColorOut[px] = float4(color * (ROSIE_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}

#endif
