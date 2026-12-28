// Smooth normals, camera and studio light for VODKA custom materials (cs_5_1). Copy it into the pack next to the shader.
//
// A custom material gets no camera matrices and none of the game's lights. Lights that hang on the camera need only the
// smooth normal in view space: `sl_view_normal`. The world -> view rotation behind it is solved from the picture by
// `sl_solve_camera`, called by a material of the pack that is always on screen and defines SL_SOLVES_CAMERA. The others
// read the result, which is a frame old at worst. When several solve it they find the same rotation.
//
// EnvState[17..19] survive from frame to frame: 17 rotation, 18 distance of that piece in metres (0 = not solved),
// 19 a word of the pack's own. Two avatars that use the word cannot be worn at the same time.
#ifndef SMOOTH_LIGHT
#define SMOOTH_LIGHT
#include "larp_custom_materials.hlsli"

float3 sl_to_linear(float3 c)
{
    return lerp(c / 12.92, pow(max((c + 0.055) / 1.055, 1e-5), 2.4), step(0.04045, c));
}

float3 sl_to_stored(float3 c)
{
    return lerp(c * 12.92, 1.055 * pow(max(c, 1e-5), 1.0 / 2.4) - 0.055, step(0.0031308, c));
}

float4 sl_camera_unpack(uint v)
{
    float3 s = (float3(uint3(v, v >> 10u, v >> 20u) & 1023u) / 1023.0 * 2.0 - 1.0) * 0.7072;
    float r = sqrt(saturate(1.0 - dot(s, s)));
    uint k = v >> 30u;
    return k == 0u ? float4(r, s) : k == 1u ? float4(s.x, r, s.yz) : k == 2u ? float4(s.xy, r, s.z) : float4(s, r);
}

float3 sl_turn(float4 q, float3 v)
{
    return v + 2.0 * cross(q.yzw, cross(q.yzw, v) + q.x * v); // q = (w, x, y, z)
}

float sl_slope(uint2 px, int2 step, float here)
{
    int2 most = int2(RenderWidth - 1u, RenderHeight - 1u);
    float a = here - cm_linearize_depth(SceneDepth.Load(int3(clamp(int2(px) - step, int2(0, 0), most), 0)));
    float b = cm_linearize_depth(SceneDepth.Load(int3(clamp(int2(px) + step, int2(0, 0), most), 0))) - here;
    return abs(a) < abs(b) ? a : b;
}

// View-space normal from depth: +X right, +Y up, +Z towards the camera. `cm_reconstruct_depth_normal` of the header
// says the same but returns X and Y mirrored (seen in the version of 2026-12-22), which would mirror the camera.
float3 sl_depth_normal(uint2 px, float sceneD)
{
    float z = cm_linearize_depth(sceneD);
    float2 texel = 2.0 * tan(0.5 * max(FovY, 0.35)) * z * float2(max(Aspect, 0.5) / float(RenderWidth), 1.0 / float(RenderHeight));
    // The surface through the pixel, corrected for the ray not being parallel to the view axis.
    float2 ndc = (float2(px) + 0.5) / float2(RenderWidth, RenderHeight) * float2(2.0, -2.0) + float2(-1.0, 1.0);
    float2 ray = ndc * tan(0.5 * max(FovY, 0.35)) * float2(max(Aspect, 0.5), 1.0);
    float dzx = sl_slope(px, int2(1, 0), z), dzy = sl_slope(px, int2(0, 1), z);
    float3 right = float3(texel.x + ray.x * dzx, ray.y * dzx, -dzx);
    float3 down = float3(ray.x * dzy, -texel.y + ray.y * dzy, -dzy);
    return normalize(cross(down, right));
}

// World normal of the G-buffer. `cm_decode_rage9_normal` hands out x and y swapped, which mirrors it (read in the running
// game on 2026-12-23: it fits the depth normals to 0.82-0.89 as decoded there, to 0.99 swapped back).
float3 sl_world_normal(float3 stored)
{
    return cm_decode_rage9_normal(stored).yxz;
}

// Normal in view space (+X right, +Y up, +Z towards the camera): the smooth one of the mesh once the camera is known.
float3 sl_view_normal(uint2 px, float sceneD)
{
    float4 n = SavedNormal.Load(int3(px, 0));
    if (asfloat(EnvState[18]) > 0.0 && n.a > 0.5)
    {
        return sl_turn(sl_camera_unpack(EnvState[17]), sl_world_normal(n.rgb));
    }
    return sl_depth_normal(px, sceneD);
}

#ifdef SL_SOLVES_CAMERA

uint sl_camera_pack(float4 q)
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
groupshared float4 gs_box[64];  // left, top, right, bottom of the figure, 0..1

// The same normals are known in world space (G-buffer) and in view space (from depth); the rotation between the two
// is the camera's. The first thread group finds the figure on 64x64 points of the picture, then fits the rotation over
// 64x64 points of the box around it (Davenport's q-method). Without the box a small or distant figure has too few points.
// `word` is free for the pack: kept in EnvState[19], where its other pieces can read it.
// SL_OWN_POINTS counts only the material that solves. For avatars with another material whose shapes fold parts over: their
// normals stay those of the unfolded mesh, and from about 15 % of such points on nothing is solved any more.
void sl_solve_camera(uint2 group, uint thread, uint word)
{
    bool first = group.x == 0u && group.y == 0u;
    float3 r0 = 0.0, r1 = 0.0, r2 = 0.0;
    float4 sum = 0.0, box = float4(1.0, 1.0, 0.0, 0.0);
    if (first)
    {
        [loop]
        for (uint c = 0u; c < 64u; ++c)
        {
            uint i = thread + 64u * c;
            float2 at = (float2(i & 63u, i >> 6u) + 0.5) / 64.0;
            uint2 px = uint2(at * float2(RenderWidth, RenderHeight));
            if (ProfileMask.Load(int3(px, 0)) != 0u && cm_is_unoccluded(px))
            {
                box = float4(min(box.xy, at), max(box.zw, at));
            }
        }
    }
    gs_box[thread] = box;
    GroupMemoryBarrierWithGroupSync();
    [loop]
    for (uint b = 0u; b < 64u; ++b)
    {
        box = float4(min(box.xy, gs_box[b].xy), max(box.zw, gs_box[b].zw));
    }
    if (first && box.x <= box.z)
    {
        box = saturate(box + float4(-1.0, -1.0, 1.0, 1.0) / 64.0);
        [loop]
        for (uint k = 0u; k < 64u; ++k)
        {
            uint i = thread + 64u * k;
            float2 at = lerp(box.xy, box.zw, (float2(i & 63u, i >> 6u) + 0.5) / 64.0);
            uint2 px = uint2(at * float2(RenderWidth, RenderHeight));
            uint pid = ProfileMask.Load(int3(px, 0));
            float4 stored = SavedNormal.Load(int3(px, 0));
            float d;
#ifdef SL_OWN_POINTS
            if (pid != TargetProfileId)
            {
                continue;
            }
#endif
            if (pid == 0u || stored.a < 0.5 || !cm_is_unoccluded(px, d))
            {
                continue;
            }
            if (pid == TargetProfileId)
            {
                sum.y += 1.0;
                sum.z += cm_linearize_depth(d);
            }
            float3 view = sl_depth_normal(px, d);
            uint2 most = uint2(RenderWidth - 1u, RenderHeight - 1u);
            if (view.z < 0.4 || ProfileMask.Load(int3(min(px + 2u, most), 0)) != pid || ProfileMask.Load(int3(max(px, 2u) - 2u, 0)) != pid)
            {
                continue; // at an outline the depth says nothing about the surface
            }
            float3 world = sl_world_normal(stored.rgb);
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
    if (solved)
    {
        EnvState[17] = sl_camera_pack(normalize(q));
        EnvState[18] = asuint(sum.z / sum.y);
    }
    EnvState[19] = word;
}

#endif

float sl_pixels_per_cm(float distance)
{
    return float(RenderHeight) / (2.0 * tan(0.5 * max(FovY, 0.35)) * max(distance, 0.1) * 100.0);
}

// 1 within 8 mm of an outline: walking that far the way the surface turns away leads to something behind it.
// Without this an arm that points at the camera would be white all over.
float sl_outline(uint2 px, float sceneD, float3 n)
{
    float z = cm_linearize_depth(sceneD);
    float2 way = float2(n.x, -n.y) / max(length(n.xy), 1e-3) * clamp(0.8 * sl_pixels_per_cm(z), 1.0, 20.0);
    int2 to = clamp(int2(round(float2(px) + way)), int2(0, 0), int2(RenderWidth - 1u, RenderHeight - 1u));
    float d = SceneDepth.Load(int3(to, 0));
    return !cm_is_geometry_depth(d) || cm_linearize_depth(d) > z + 0.03 ? 1.0 : 0.0;
}

// ---- light that hangs on the camera -------------------------------------------------------------------------------
// Directions in view space: +X right, +Y up, +Z towards the camera. A starting point: soft key from the upper left, two
// lights from behind for the line along the outline, and a painted studio for metal to mirror.

static const float3 SL_KEY = float3(-0.42, 0.62, 0.66);
static const float3 SL_BACK_RIGHT = float3(0.86, 0.25, -0.45);
static const float3 SL_BACK_LEFT = float3(-0.90, 0.10, -0.42);

// How much of the lights from behind reaches a surface that faces `n`. Multiply with a rim, e.g.
// smoothstep(0.58, 0.76, 1.0 - nv) * sl_outline(px, sceneD, n) * sl_back_light(n).
float sl_back_light(float3 n)
{
    return smoothstep(0.30, 0.60, dot(n, normalize(SL_BACK_RIGHT))) + 0.55 * smoothstep(0.40, 0.70, dot(n, normalize(SL_BACK_LEFT)));
}

// Brightness of the studio a mirror would show, r = reflect(-view, normal): a big soft light upper left, strips right and
// low left, dark between. Without the dark parts gold looks like yellow plastic.
float sl_studio(float3 r)
{
    float s = 0.05 + 0.16 * smoothstep(-0.5, 0.9, r.y);
    s += 1.35 * smoothstep(0.62, 0.92, dot(r, normalize(float3(-0.48, 0.52, 0.70))));
    s += 0.80 * smoothstep(0.70, 0.93, dot(r, normalize(float3(0.82, 0.12, 0.45))));
    s += 0.45 * smoothstep(0.72, 0.95, dot(r, normalize(float3(-0.62, -0.55, 0.55))));
    s += 0.30 * smoothstep(0.75, 0.97, dot(r, normalize(float3(0.20, -0.70, 0.68))));
    return s;
}

#endif
