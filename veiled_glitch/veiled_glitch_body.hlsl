// Body and face (M_F_MED_Veiled_Glitch_{Body,Head}): brighter towards the feet. Also solves the camera for the other
// parts and draws the strips.
#define VG_PART 0
#include "veiled_glitch.hlsli"

float vg_hash(float3 p)
{
    p = frac(p * float3(0.1031, 0.1130, 0.1369));
    p += dot(p, p.yzx + 33.33);
    return frac((p.x + p.y) * p.z);
}

float vg_side_mask(float u)
{
    return vg_to_linear(vg_lut(float2(saturate(u) * 255.0 + 0.5, VG_SIDE_Y))).g;
}

// `VeiledGlitchStrip` of the reference, for one of its three copies. The emitter never sets a random number: it is 0,
// so every strip has the first tint. rgb is the colour, a how much of the skin it covers.
float4 vg_strip(float2 uv, float time, float4 particle)
{
    const float3 tint = float3(9.279661, 0.0, 20.0);
    // Digital noise, nearest texel: the edge jumps by up to 2.5 % of the strip
    float2 at = floor(frac(uv * 0.01 + 0.5 * time) * VG_BITS_SIZE) + 1.5;
    float2 wobble = 0.025 * vg_lut(float2(at.x, VG_BITS_Y + at.y)).rg;
    return float4(tint * particle.rgb * 1.68, saturate(vg_side_mask(uv.x + wobble.x) * vg_side_mask(uv.y) * particle.a));
}

// Digital_Bits: strips that live 0.05-0.2 s, start on a random visible point of the body and stretch as they die.
// The sprites are three copies of each particle, pushed apart. Real particles need the game's particle system or bones;
// this draws them on the picture instead, so they start only where the body is seen.
float3 vg_strips(uint2 px, uint pid, float sceneD, float3 color)
{
    float distance = asfloat(EnvState[18]);
    if (VG_STRIPS <= 0.0 || distance <= 0.0 || (pid != 0u && pid != TargetProfileId))
    {
        return color;
    }
    float scale = exp2(round(log2(vg_pixels_per_cm(distance)) * 4.0) / 4.0); // in steps, or the cells would slide
    float2 at = (float2(px) + 0.5) / float2(RenderWidth, RenderHeight);
    float2 margin = float2(8.0, 20.0) * scale / float2(RenderWidth, RenderHeight) + 1.0 / 64.0;
    if (at.x < vg_box(0u) - margin.x || at.y < vg_box(1u) - margin.y || at.x > vg_box(2u) + margin.x || at.y > vg_box(3u) + margin.y)
    {
        return color;
    }
    float time = cm_time();
    float burst = frac(time);                               // half a second of strips, half a second of rest
    float rate = saturate(1.0 - 4.0 * burst * burst);
    float shell = 260.0 * burst;                            // cm from the chest; the strips sweep over the body with it
    float2 cell = float2(8.0, 16.0) * scale;
    float2 home = floor((float2(px) + 0.5) / cell);
    float mine = pid == 0u ? 1e9 : cm_linearize_depth(sceneD);
    if (pid == 0u && cm_is_geometry_depth(sceneD))
    {
        mine = cm_linearize_depth(sceneD);
    }
    [loop]
    for (int dy = -1; dy <= 1; ++dy)
    {
        float2 c = home + float2(0.0, dy);
        float life = lerp(0.05, 0.20, vg_hash(float3(c, 1.0)));
        float clock = time / life + vg_hash(float3(c, 2.0));
        float turn = floor(clock) % 977.0, age = frac(clock);
        float random = vg_hash(float3(c, 3.0 + turn));
        if (random > 0.8 * rate)
        {
            continue;
        }
        float a = vg_hash(float3(c, 5.0 + turn)), b = vg_hash(float3(c, 11.0 + turn)), e = vg_hash(float3(c, 17.0 + turn));
        float2 centre = (c + float2(0.35 + 0.3 * a, b)) * cell;
        int2 root = int2(centre);
        if (any(root < 0) || any(root >= int2(RenderWidth, RenderHeight)) || ProfileMask.Load(int3(root, 0)) != TargetProfileId)
        {
            continue;
        }
        float rootD;
        if (!cm_is_unoccluded(uint2(root), rootD) || mine < cm_linearize_depth(rootD) - 0.15)
        {
            continue;
        }
        float height = VG_BODY_Z0 + VG_BODY_DZ * saturate((vg_stored(uint2(root)).g - VG_G_LOW) / VG_G_SPAN);
        if (abs(abs(height - 128.0) - shell) > 30.0)
        {
            continue;
        }
        // Size curves of the emitter: the width swells to 2.3 and closes, the height grows to 7.8.
        float2 size = float2(lerp(1.0, 2.0, a) * 2.33 * sin(3.14159 * pow(1.0 - 0.86 * age, 2.0)),
                             lerp(0.8, 4.0, e) * 7.8 * age * age * age) * scale;
        float2 drawn = max(size, 1.5);                      // thinner than a pixel: that much fainter instead
        float cover = saturate(size.x / drawn.x) * saturate(size.y / drawn.y);
        // Pivots of the three sprites
        const float2 pivot[3] = { float2(1.0, 1.05), float2(0.2, 1.0), float2(0.88, 0.9) };
        // Red, blue and green particle. The tint has no green, so the third is nearly black and darkens, as in the game.
        const float4 tone[3] = { float4(0.1, 0.0, 0.0, 0.5), float4(0.0, 0.00772276, 0.1, 0.5), float4(0.0029171, 0.1, 0.0, 0.5) };
        [unroll]
        for (uint k = 0u; k < 3u; ++k)
        {
            float2 uv = (float2(px) + 0.5 - centre) / drawn + pivot[k];
            if (all(uv > 0.0) && all(uv < 1.0))
            {
                float4 s = vg_strip(uv, time, tone[k]);
                color = lerp(color, s.rgb * (VG_BRIGHTNESS * cm_scene_white()), saturate(s.a * cover * VG_STRIPS));
            }
        }
    }
    return color;
}

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    vg_solve_camera(group.xy, thread);
    uint2 px = tid.xy;
    if (px.x >= RenderWidth || px.y >= RenderHeight)
    {
        return;
    }
    uint pid = ProfileMask.Load(int3(px, 0));
    float sceneD = SceneDepth.Load(int3(px, 0));
    float4 hdr = cm_hdr_in(px);
    float3 before = hdr.rgb;
    bool own = cm_is_my_pixel(px);
    float3 shine = 0.0;
    if (own)
    {
        VeiledGlitchMaterial m = { 10.0, 1.5, 0.2, 0.25, float3(8.0, 2.099998, 6.180481) };
        VgSurface s = vg_surface(px, sceneD, VG_BODY_Z0, VG_BODY_DZ);
        float across = saturate(s.across);
        float x = clamp((across - VG_X_LOW) / VG_X_SPAN * 2.0 - 1.0, -1.0, 1.0) * VG_X_MAX;
        x = across > VG_X_LOW + VG_X_SPAN + 0.02 ? 0.0 : x;
        float2 cell = float2(VG_TABLE_X + 0.5 + across * (VG_TABLE_W - 1.0), 0.5 + (s.height - VG_BODY_Z0) / VG_BODY_DZ * (VG_TABLE_H - 1.0));
        float3 diffuse = vg_to_linear(vg_lut(cell));
        float3 n = vg_view_normal(px, sceneD), v = cm_view_dir(px, sceneD);
        float3 light = vg_emissive(m, x, s.height, dot(n, v), cm_time(), diffuse, s.grid, shine);
        before = vg_light(px, sceneD, n, v, diffuse, light);
        before *= VG_BRIGHTNESS * cm_scene_white();
        shine *= VG_BRIGHTNESS * cm_scene_white();
    }
    float3 after = vg_strips(px, own ? pid : (pid == 0u ? 0u : 256u), sceneD, before);
    if (own)
    {
        cm_mark_added_glow(px, shine + max(after - before, 0.0), after); // the strips are light too
    }
    if (own || any(after != before))
    {
        HdrColorOut[px] = float4(max(after, 0.0), hdr.a);
    }
}
