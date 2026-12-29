// Animated hand fire (Sunspot, style 1) and swirling hand frost (Cold Fusion, style 2) with soft additive HDR bloom.
// Placed last in shader.toml so the screen-space bloom halo layers cleanly over the shaded gloves, fingers and world.
// Texture data map (encoded --data): R = u (tongue phase 0..1), G = v (base 0 -> tip 1), B = grain (>0.9 = floating mote).
#include "sunspot.hlsli"

float sp_hash21(float2 p)
{
    p = frac(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return frac(p.x * p.y);
}

// Smooth periodic value noise along X (period `px`) so flame tongues wrap cleanly around U without a seam.
float sp_noise_wrap(float2 p, float periodX)
{
    float2 i = floor(p);
    float2 f = frac(p);
    f = f * f * (3.0 - 2.0 * f);
    float x0 = i.x - periodX * floor(i.x / periodX);
    float x1 = (i.x + 1.0) - periodX * floor((i.x + 1.0) / periodX);
    float a = sp_hash21(float2(x0, i.y));
    float b = sp_hash21(float2(x1, i.y));
    float c = sp_hash21(float2(x0, i.y + 1.0));
    float d = sp_hash21(float2(x1, i.y + 1.0));
    return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
}

float sp_fbm(float2 p, float periodX)
{
    float v = 0.0;
    float a = 0.55;
    v += a * sp_noise_wrap(p, periodX);
    p *= 2.0;
    periodX *= 2.0;
    a *= 0.5;
    v += a * sp_noise_wrap(p + float2(1.7, 3.1), periodX);
    p *= 2.0;
    periodX *= 2.0;
    a *= 0.5;
    v += a * sp_noise_wrap(p + float2(4.3, 1.9), periodX);
    return v;
}

float3 sp_fire_ramp(float heat)
{
    float3 redEdge = float3(0.96, 0.14, 0.02);
    float3 orange = float3(1.00, 0.46, 0.04);
    float3 yellow = float3(1.00, 0.86, 0.14);
    float3 core = float3(1.00, 0.98, 0.80);
    float3 c = lerp(redEdge, orange, smoothstep(0.0, 0.30, heat));
    c = lerp(c, yellow, smoothstep(0.28, 0.64, heat));
    c = lerp(c, core, smoothstep(0.62, 0.96, heat));
    return c;
}

float3 sp_frost_ramp(float frost)
{
    float3 deepBlue = float3(0.14, 0.54, 1.00);
    float3 iceCyan = float3(0.50, 0.90, 1.00);
    float3 core = float3(0.94, 0.99, 1.00);
    float3 c = lerp(deepBlue, iceCyan, smoothstep(0.0, 0.42, frost));
    c = lerp(c, core, smoothstep(0.40, 0.92, frost));
    return c;
}

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    if (tid.x >= RenderWidth || tid.y >= RenderHeight)
    {
        return;
    }

    bool cold = sp_cold();
    float t = cm_time() * SUNSPOT_FIRE_SPEED;
    float sceneD = 0.0;

    if (cm_is_my_pixel(tid.xy, sceneD))
    {
#ifdef CM_HAS_MATERIAL
        float3 stored = sl_to_stored(cm_base_color(tid.xy));
#else
        float3 stored = sl_to_stored(SavedAlbedo.Load(int3(tid.xy, 0)).rgb);
#endif
        float u = stored.r;
        float v = stored.g;
        bool isMote = stored.b > 0.90;
        SpView w = sp_view(tid.xy, sceneD);

        float3 color;
        if (cold)
        {
            float n1 = sp_fbm(float2(u * 6.0 + sin(t * 0.9 + v * 3.0) * 0.35, v * 3.5 - t * 1.15), 6.0);
            float n2 = sp_fbm(float2(u * 12.0 - t * 0.45, v * 5.0 - t * 1.85), 12.0);
            float swirl = 0.65 * n1 + 0.35 * n2;
            float pulse = 0.92 + 0.08 * sin(t * 4.2 + u * 6.2831853);
            if (isMote)
            {
                float tw = 0.55 + 0.45 * sin(t * 5.0 + u * 12.56637);
                color = lerp(float3(0.45, 0.88, 1.0), float3(0.95, 0.99, 1.0), tw) * (1.8 * tw * SUNSPOT_FIRE_GLOW);
            }
            else
            {
                float frost = saturate((0.92 - 0.58 * v) + 0.36 * (swirl - 0.5) + 0.38 * w.nv);
                color = sp_frost_ramp(frost) * (2.3 * pulse * SUNSPOT_FIRE_GLOW * lerp(0.75, 1.25, w.nv));
            }
        }
        else
        {
            float n1 = sp_fbm(float2(u * 6.0 + sin(t * 1.8 + v * 4.0) * 0.25, v * 3.8 - t * 2.4), 6.0);
            float n2 = sp_fbm(float2(u * 12.0 + t * 0.6, v * 6.0 - t * 3.8), 12.0);
            float turb = 0.65 * n1 + 0.35 * n2;
            float flicker = 0.90 + 0.09 * sin(t * 9.5 + u * 6.2831853) + 0.05 * sin(t * 16.3 + v * 7.5);
            if (isMote)
            {
                float tw = 0.50 + 0.50 * sin(t * 7.5 + u * 12.56637);
                color = lerp(float3(1.0, 0.38, 0.05), float3(1.0, 0.92, 0.45), tw) * (2.2 * tw * SUNSPOT_FIRE_GLOW);
            }
            else
            {
                float heat = saturate((1.06 - 0.78 * v) + 0.42 * (turb - 0.5) + 0.34 * w.nv);
                color = sp_fire_ramp(heat) * (2.9 * flicker * SUNSPOT_FIRE_GLOW * lerp(0.72, 1.28, w.nv));
            }
        }

        float3 outCol = sp_undo_tone(sp_tone(color));
        cm_mark_glow(tid.xy, 1.0);
        sp_write(tid.xy, outCol);
        return;
    }

    // Soft additive HDR bloom halo around the palm flames (over dark gloves, fingers, and world background).
    if (SUNSPOT_FIRE_HALO <= 0.001)
    {
        return;
    }

    float dist = asfloat(EnvState[18]);
    if (dist <= 0.05)
    {
        dist = 2.0;
    }
    float radPx = clamp(2.8 * sl_pixels_per_cm(dist), 4.0, 26.0);
    int2 maxPx = int2(RenderWidth - 1u, RenderHeight - 1u);
    float centerD = SceneDepth.Load(int3(tid.xy, 0));
    float centerLin = cm_is_geometry_depth(centerD) ? cm_linearize_depth(centerD) : 1e6;

    static const float2 Dirs[8] = {
        float2( 1.0,  0.0), float2(-1.0,  0.0), float2( 0.0,  1.0), float2( 0.0, -1.0),
        float2( 0.7071,  0.7071), float2(-0.7071,  0.7071),
        float2( 0.7071, -0.7071), float2(-0.7071, -0.7071)
    };

    float acc = 0.0;
    [unroll]
    for (int r = 0; r < 2; ++r)
    {
        float radius = (r == 0) ? (radPx * 0.42) : radPx;
        float weight = (r == 0) ? 1.0 : 0.42;
        [unroll]
        for (int i = 0; i < 8; ++i)
        {
            int2 q = clamp(int2(round(float2(tid.xy) + Dirs[i] * radius)), int2(0, 0), maxPx);
            if (ProfileMask.Load(int3(q, 0)) != TargetProfileId)
            {
                continue;
            }
            float qD;
            if (!cm_is_unoccluded(uint2(q), qD))
            {
                continue;
            }
            if (centerLin + 0.08 >= cm_linearize_depth(qD))
            {
                acc += weight;
            }
        }
    }

    if (acc <= 0.0)
    {
        return;
    }

    float halo = saturate(acc / 5.2);
    float soft = halo * halo * (3.0 - 2.0 * halo);
    float flicker = cold
        ? (0.94 + 0.06 * sin(t * 4.5 + float(tid.x + tid.y) * 0.015))
        : (0.92 + 0.08 * sin(t * 10.5 + float(tid.x - tid.y) * 0.02));
    // Sunspot: warm fiery orange near the flame fading into Fortnite's soft orange-magenta outer glow.
    // Cold Fusion: bright ice-cyan near the frost fading into cool frost-blue.
    float3 haloCol = cold
        ? lerp(float3(0.14, 0.50, 0.98), float3(0.45, 0.88, 1.00), soft)
        : lerp(float3(0.92, 0.20, 0.34), float3(1.00, 0.44, 0.06), soft);

    float4 cur = cm_hdr_out_load(tid.xy);
    float3 addHdr = haloCol * (soft * flicker * SUNSPOT_FIRE_HALO * SUNSPOT_FIRE_GLOW * SUNSPOT_BRIGHTNESS * cm_scene_white());
    float3 sumHdr = cur.rgb + addHdr;
    cm_mark_added_glow(tid.xy, addHdr, sumHdr);
    HdrColorOut[tid.xy] = float4(sumHdr, cur.a);
}
