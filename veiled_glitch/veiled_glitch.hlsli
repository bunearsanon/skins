// The glowing skin of Fortnite's F_MED_Veiled_Glitch for VODKA's custom materials (cs_5_1, `replace_uber`).
// Ported from the reference shaders. Included by
// veiled_glitch_{body,hair,glow}.hlsl, which set VG_PART and the material numbers.
//
// A custom material sees the finished G-buffer: no UVs, no undeformed position, no camera matrices. So:
// - the diffuse texture of body and hair is not a picture but data (`vg_surface`), written by prepare.py;
// - colours, noise and curve sit in one 256x256 picture, bound as the profile's matcap (`vg_lut`);
// - the camera's rotation is solved from the picture itself (`vg_solve_camera`), for N.V with smooth normals.
#include "larp_custom_materials.hlsli"
#include "veiled_glitch_settings.hlsli"

#ifndef CM_HAS_GLOW // plugins that cannot tell glow from paint
void cm_mark_glow(uint2 px, float share) {}
void cm_mark_added_glow(uint2 px, float3 glow, float3 sum) {}
#endif

#define VG_BODY 0
#define VG_HAIR 1
#define VG_GLOW 2

// ---- layout shared with prepare.py, which reads the numbers from here -------------------------------------------
// Stored (sRGB-coded) texture values: R root of the grid mask, G height, B body: x or a column of its own; hair: palette place.
// A filtered edge runs through every value between its two sides, so each channel holds one thing and what lies between two
// values has to be right as well. Only the hair's R holds two: 0 is one of the dark green insides, which have no wires.
static const float VG_GRID_SPAN = 0.80;     // R of a full wire
static const float VG_HAIR_WIRE_LOW = 0.26; // R of hair without a wire
static const float VG_HAIR_WIRE_SPAN = 0.66;
static const float VG_G_LOW = 0.05;         // G at the lowest height
static const float VG_G_SPAN = 0.92;
static const float VG_BODY_Z0 = 0.0;        // cm
static const float VG_BODY_DZ = 170.0;
static const float VG_HAIR_Z0 = 60.0;
static const float VG_HAIR_DZ = 128.0;
static const float VG_X_LOW = 0.03;         // B at x = -VG_X_MAX
static const float VG_X_SPAN = 0.70;
static const float VG_X_MAX = 61.0;         // cm; B above this range names a part whose colour differs at the same place
// Picture, in texels: the soft noise and below it the digital one, both repeating with a border of one texel; the
// colour table at the right; three curves of 256.
static const float VG_NOISE_SIZE = 126.0;
static const float VG_BITS_Y = 130.0;
static const float VG_BITS_SIZE = 64.0;
static const float VG_TABLE_X = 128.0;
static const float VG_TABLE_W = 128.0;
static const float VG_TABLE_H = 170.0;
static const float VG_PALETTE_Y = 244.0;    // middle of three equal rows
static const float VG_SIDE_Y = 247.0;
static const float VG_GRADIENT_Y = 250.0;
static const float VG_INSIDES_Y = 253.0;    // colour of the hair's insides by height

float3 vg_lut(float2 texel)
{
    return MatcapArray.SampleLevel(LinearClamp, float3(texel / 256.0, float(cm_profile().matcap_tex_slot)), 0.0).rgb;
}

float3 vg_to_linear(float3 c)
{
    return lerp(c / 12.92, pow(max((c + 0.055) / 1.055, 1e-5), 2.4), step(0.04045, c));
}

float3 vg_to_stored(float3 c)
{
    return lerp(c * 12.92, 1.055 * pow(max(c, 1e-5), 1.0 / 2.4) - 0.055, step(0.0031308, c));
}

float3 vg_perlin(float2 uv)
{
    return vg_lut(frac(uv) * VG_NOISE_SIZE + 1.0);
}

float3 vg_gradient(float t)
{
    // Averaged over 0.12 of the curve: it has a spike 0.03 wide, which the rounding of the height would draw as a ragged line.
    float3 sum = 0.0;
    [unroll]
    for (int i = -3; i <= 3; ++i)
    {
        sum += (4.0 - abs(float(i))) * vg_to_linear(vg_lut(float2(saturate(t + 0.02 * float(i)) * 255.0 + 0.5, VG_GRADIENT_Y)));
    }
    return sum / 16.0;
}

// ---- camera -----------------------------------------------------------------------------------------------------
// EnvState[17..19] survive from frame to frame and nothing else uses them:
// 17 world -> view rotation, 18 distance of the body in metres (0 = not solved), 19 its box on screen, 4 x 8 bit.

float vg_box(uint k)
{
    return float((EnvState[19] >> (8u * k)) & 255u) / 255.0;
}

float4 vg_camera_unpack(uint v)
{
    float3 s = (float3(uint3(v, v >> 10u, v >> 20u) & 1023u) / 1023.0 * 2.0 - 1.0) * 0.7072;
    float r = sqrt(saturate(1.0 - dot(s, s)));
    uint k = v >> 30u;
    return k == 0u ? float4(r, s) : k == 1u ? float4(s.x, r, s.yz) : k == 2u ? float4(s.xy, r, s.z) : float4(s, r);
}

float3 vg_turn(float4 q, float3 v)
{
    return v + 2.0 * cross(q.yzw, cross(q.yzw, v) + q.x * v); // q = (w, x, y, z)
}

float vg_slope(uint2 px, int2 step, float here)
{
    int2 most = int2(RenderWidth - 1u, RenderHeight - 1u);
    float a = here - cm_linearize_depth(SceneDepth.Load(int3(clamp(int2(px) - step, int2(0, 0), most), 0)));
    float b = cm_linearize_depth(SceneDepth.Load(int3(clamp(int2(px) + step, int2(0, 0), most), 0))) - here;
    return abs(a) < abs(b) ? a : b;
}

// View-space normal from depth: +X right, +Y up, +Z towards the camera. `cm_reconstruct_depth_normal` of the header
// says the same but returns X and Y mirrored (seen in the version of 2026-12-22), which would mirror the camera.
float3 vg_depth_normal(uint2 px, float sceneD)
{
    float z = cm_linearize_depth(sceneD);
    float2 texel = 2.0 * tan(0.5 * max(FovY, 0.35)) * z * float2(max(Aspect, 0.5) / float(RenderWidth), 1.0 / float(RenderHeight));
    // The surface through the pixel, corrected for the ray not being parallel to the view axis.
    float2 ndc = (float2(px) + 0.5) / float2(RenderWidth, RenderHeight) * float2(2.0, -2.0) + float2(-1.0, 1.0);
    float2 ray = ndc * tan(0.5 * max(FovY, 0.35)) * float2(max(Aspect, 0.5), 1.0);
    float dzx = vg_slope(px, int2(1, 0), z), dzy = vg_slope(px, int2(0, 1), z);
    float3 right = float3(texel.x + ray.x * dzx, ray.y * dzx, -dzx);
    float3 down = float3(ray.x * dzy, -texel.y + ray.y * dzy, -dzy);
    return normalize(cross(down, right));
}

// World normal of the G-buffer. `cm_decode_rage9_normal` hands out x and y swapped, which mirrors it (read in the running
// game on 2026-12-23: it fits the depth normals to 0.82-0.89 as decoded there, to 0.99 swapped back).
float3 vg_world_normal(float3 stored)
{
    return cm_decode_rage9_normal(stored).yxz;
}

// Normal in view space (+X right, +Y up, +Z towards the camera): the smooth one of the mesh once the camera is known.
float3 vg_view_normal(uint2 px, float sceneD)
{
    float4 n = SavedNormal.Load(int3(px, 0));
    if (asfloat(EnvState[18]) > 0.0 && n.a > 0.5)
    {
        return vg_turn(vg_camera_unpack(EnvState[17]), vg_world_normal(n.rgb));
    }
    return vg_depth_normal(px, sceneD);
}

#if VG_PART == VG_BODY

uint vg_camera_pack(float4 q)
{
    float4 a = abs(q);
    uint k = a.x >= max(a.y, max(a.z, a.w)) ? 0u : a.y >= max(a.z, a.w) ? 1u : a.z >= a.w ? 2u : 3u;
    float r = k == 0u ? q.x : k == 1u ? q.y : k == 2u ? q.z : q.w;
    float3 s = k == 0u ? q.yzw : k == 1u ? q.xzw : k == 2u ? q.xyw : q.xyz;
    uint3 u = uint3(saturate((r < 0.0 ? -s : s) / 0.7072 * 0.5 + 0.5) * 1023.0 + 0.5);
    return u.x | (u.y << 10u) | (u.z << 20u) | (k << 30u);
}

groupshared float3 gs_row0[64];
groupshared float3 gs_row1[64];
groupshared float3 gs_row2[64];
groupshared float4 gs_sum[64];  // samples, own samples, sum of their distances
groupshared float4 gs_box[64];

// The same normals are known in world space (G-buffer) and in view space (from depth); the rotation between the two
// is the camera's. The first thread group fits it over 64x64 points of the picture (Davenport's q-method).
void vg_solve_camera(uint2 group, uint thread)
{
    bool first = group.x == 0u && group.y == 0u;
    float3 r0 = 0.0, r1 = 0.0, r2 = 0.0;
    float4 sum = 0.0, box = float4(1.0, 1.0, 0.0, 0.0);
    if (first)
    {
        [loop]
        for (uint k = 0u; k < 64u; ++k)
        {
            uint i = thread + 64u * k;
            float2 at = (float2(i & 63u, i >> 6u) + 0.5) / 64.0;
            uint2 px = uint2(at * float2(RenderWidth, RenderHeight));
            uint pid = ProfileMask.Load(int3(px, 0));
            float4 stored = SavedNormal.Load(int3(px, 0));
            float d;
            if (pid == 0u || stored.a < 0.5 || !cm_is_unoccluded(px, d))
            {
                continue;
            }
            if (pid == TargetProfileId)
            {
                sum.y += 1.0;
                sum.z += cm_linearize_depth(d);
                box = float4(min(box.xy, at), max(box.zw, at));
            }
            float3 view = vg_depth_normal(px, d);
            uint2 most = uint2(RenderWidth - 1u, RenderHeight - 1u);
            if (view.z < 0.4 || ProfileMask.Load(int3(min(px + 2u, most), 0)) != pid || ProfileMask.Load(int3(max(px, 2u) - 2u, 0)) != pid)
            {
                continue; // at an outline the depth says nothing about the surface
            }
            float3 world = vg_world_normal(stored.rgb);
            sum.x += 1.0;
            r0 += view.x * world;
            r1 += view.y * world;
            r2 += view.z * world;
        }
    }
    gs_row0[thread] = r0;
    gs_row1[thread] = r1;
    gs_row2[thread] = r2;
    gs_sum[thread] = sum;
    gs_box[thread] = box;
    GroupMemoryBarrierWithGroupSync();
    if (!first || thread != 0u)
    {
        return;
    }
    [loop]
    for (uint t = 1u; t < 64u; ++t)
    {
        r0 += gs_row0[t];
        r1 += gs_row1[t];
        r2 += gs_row2[t];
        sum += gs_sum[t];
        box = float4(min(box.xy, gs_box[t].xy), max(box.zw, gs_box[t].zw));
    }
    float tr = r0.x + r1.y + r2.z;
    float4 q = float4(1.0, 0.1, 0.1, 0.1);
    float best = 0.0;
    [loop]
    for (uint n = 0u; n < 32u; ++n)
    {
        q = normalize(q);
        float4 kq = float4(
            tr * q.x + (r2.y - r1.z) * q.y + (r0.z - r2.x) * q.z + (r1.x - r0.y) * q.w,
            (r2.y - r1.z) * q.x + (2.0 * r0.x - tr) * q.y + (r0.y + r1.x) * q.z + (r0.z + r2.x) * q.w,
            (r0.z - r2.x) * q.x + (r0.y + r1.x) * q.y + (2.0 * r1.y - tr) * q.z + (r1.z + r2.y) * q.w,
            (r1.x - r0.y) * q.x + (r0.z + r2.x) * q.y + (r1.z + r2.y) * q.z + (2.0 * r2.z - tr) * q.w);
        best = dot(q, kq);
        q = kq + sum.x * q;
    }
    // Too few points, or normals that no rotation brings together: keep the last camera. Normals from depth are flat per
    // triangle, so dropping to them for a frame flickers; they only serve until the first solution.
    bool solved = sum.x >= 16.0 && sum.y >= 1.0 && best > 0.85 * sum.x;
    uint4 edge = uint4(saturate(box) * 255.0 + 0.5);
    if (solved)
    {
        EnvState[17] = vg_camera_pack(normalize(q));
        EnvState[18] = asuint(sum.z / sum.y);
    }
    EnvState[19] = edge.x | (edge.y << 8u) | (edge.z << 16u) | (edge.w << 24u);
}

#endif

float vg_pixels_per_cm(float distance)
{
    return float(RenderHeight) / (2.0 * tan(0.5 * max(FovY, 0.35)) * max(distance, 0.1) * 100.0);
}

// ---- surface data -----------------------------------------------------------------------------------------------

struct VgSurface
{
    float red;      // stored R
    float grid;     // FX.g: the painted wires
    float height;   // of the undeformed character, cm
    float across;   // stored B
};

float3 vg_stored(uint2 px)
{
    return vg_to_stored(SavedAlbedo.Load(int3(px, 0)).rgb);
}

// Made for BC1, five or six bits per 4x4 block, where `encode-dtex --data` spreads the rounding over neighbouring blocks.
// BC7 needs it less, but eight bits still make steps: height and x are the average over a few centimetres. Pairs of opposite pixels keep it in place. The wires
// are sharp and come from the pixel itself.
VgSurface vg_surface(uint2 px, float sceneD, float z0, float dz)
{
    float3 mid = vg_stored(px);
    float distance = cm_linearize_depth(sceneD);
    float reach = clamp(3.0 * vg_pixels_per_cm(distance), 1.5, 48.0);
    float2 sum = mid.gb;
    float count = 1.0;
    [loop]
    for (uint i = 0u; i < 16u; ++i)
    {
        float s, c;
        sincos(2.4 * float(i), s, c);
        int2 off = int2(round(float2(c, s) * reach * sqrt((float(i) + 0.5) / 16.0)));
        int2 a = int2(px) + off, b = int2(px) - off;
        if (all(off == 0) || any(min(a, b) < 0) || any(max(a, b) >= int2(RenderWidth, RenderHeight))
            || ProfileMask.Load(int3(a, 0)) != TargetProfileId || ProfileMask.Load(int3(b, 0)) != TargetProfileId)
        {
            continue;
        }
        float2 va = vg_stored(uint2(a)).gb, vb = vg_stored(uint2(b)).gb;
        // Another part of the body in front or behind, or across a seam.
        if (all(max(abs(va - mid.gb), abs(vb - mid.gb)) < float2(0.05, 0.06)))
        {
            sum += va + vb;
            count += 2.0;
        }
    }
    sum /= count;
    VgSurface s;
    s.red = mid.r;
    s.grid = saturate(mid.r / VG_GRID_SPAN);
    s.grid *= s.grid;
    s.height = z0 + dz * saturate((sum.x - VG_G_LOW) / VG_G_SPAN);
    s.across = sum.y;
    return s;
}

// ---- the skin ---------------------------------------------------------------------------------------------------

struct VeiledGlitchMaterial
{
    float  emissiveBottom, emissiveTop; // brightness at the feet and at 150 cm
    float  gridFresnelPower;
    float  bodyFresnelPower;
    float3 gridColor;
};

// `VeiledGlitchEmissive` of the reference with the scroll direction as a setting. `u` is the horizontal place in cm:
// the reference blends a front (x) and a side (y) projection, here there is room for x only.
float3 vg_emissive(VeiledGlitchMaterial m, float u, float z, float nv, float time, float3 diffuse, float gridMask, out float3 shine)
{
    float edge = max(abs(1.0 - max(0.0, nv)), 1e-4);

    // Slow noise, 155 cm per tile, 0.1 tiles/s
    float3 n1 = vg_perlin(float2(u / 155.0, z / 155.0 - VG_SCROLL_UP * frac(0.1 * time)));

    // Lava lamp: a second read, 200 cm per tile, bent by up to 55 cm, 0.15 tiles/s
    float3 n2 = vg_perlin(float2(u + 55.0 * n1.x, z + 55.0 * n1.z) / 200.0 - float2(0.0, VG_SCROLL_UP * frac(0.15 * time)));
    float gain = n1.y + 0.5;
    float wave = max(0.0, n2.x * gain - n1.y * n1.y * n1.y * n1.y);
    float3 lava = vg_gradient(saturate(sin(6.283185 * wave * wave * wave)));
    float amount = max(0.0, n2.y * gain * 0.8);
    amount = saturate(amount * amount * amount * amount);

    // Falloff towards the silhouette, and the height ramp
    float ramp = lerp(m.emissiveBottom, m.emissiveTop, clamp(z / 150.0, 0.15, 0.95));
    float strength = clamp(1.0 - pow(edge, m.bodyFresnelPower), 0.05, 99.0) * ramp;
    float3 color = lerp(0.45 * diffuse, lava, amount) * strength;

    // The grid: contrast 3 turns the noise into areas that open and close over the wires
    float reveal = saturate(n1.z * 7.0 - 3.0);
    float3 wires = m.gridColor * (reveal * gridMask * saturate(1.0 - pow(edge, m.gridFresnelPower)));
    // Lava and wires stay lit in a dark room. The rest is emissive in Fortnite too, but it is her colour, so it takes the room's light.
    shine = lava * (amount * strength) + wires;
    return color + wires;
}

// 1 within 8 mm of an outline: walking that far the way the surface turns away leads to something behind it.
// Without this an arm that points at the camera would be white all over.
float vg_outline(uint2 px, float sceneD, float3 n)
{
    float z = cm_linearize_depth(sceneD);
    float2 way = float2(n.x, -n.y) / max(length(n.xy), 1e-3) * clamp(0.8 * vg_pixels_per_cm(z), 1.0, 20.0);
    int2 to = clamp(int2(round(float2(px) + way)), int2(0, 0), int2(RenderWidth - 1u, RenderHeight - 1u));
    float d = SceneDepth.Load(int3(to, 0));
    return !cm_is_geometry_depth(d) || cm_linearize_depth(d) > z + 0.03 ? 1.0 : 0.0;
}

// ---- light ------------------------------------------------------------------------------------------------------
// The glow alone looks flat. In Fortnite the skin is also lit, glossy and seen against lights from behind (measured in a
// recording of the lobby): a white line with a hard edge along the outline, stronger on one side, and a soft highlight
// from the upper left. The lights hang on the camera, because the game's own are not handed to a custom material.
float3 vg_light(uint2 px, float sceneD, float3 n, float3 v, float3 diffuse, float3 glow)
{
    const float3 key = normalize(float3(-0.40, 0.55, 0.73));
    const float3 backRight = normalize(float3(0.86, 0.25, -0.45));
    const float3 backLeft = normalize(float3(-0.90, 0.10, -0.42));
    float nh = saturate(dot(n, normalize(key + v)));
    float soft = smoothstep(0.0, 0.8, dot(n, key));
    float gloss = 0.07 * pow(nh, 12.0) + 0.22 * smoothstep(0.25, 0.95, pow(nh, 70.0));
    float edge = smoothstep(0.60, 0.76, 1.0 - saturate(dot(n, v))) * vg_outline(px, sceneD, n);
    float rim = edge * (1.2 * smoothstep(0.35, 0.60, dot(n, backRight)) + 0.55 * smoothstep(0.45, 0.70, dot(n, backLeft)));
    float3 lit = glow * (0.85 + 0.45 * soft) + diffuse * (0.6 * soft);
    lit = max(lerp(dot(lit, float3(0.2126, 0.7152, 0.0722)), lit, 1.15), 0.0);
    return lerp(glow, lit + gloss * float3(1.0, 0.85, 1.0) + rim * float3(0.97, 0.94, 1.0), VG_LIGHT);
}

void vg_write(uint2 px, float3 color)
{
    HdrColorOut[px] = float4(max(color, 0.0) * (VG_BRIGHTNESS * cm_scene_white()), cm_hdr_in(px).a);
}
