// Soft 3D cartoon (`custom_hlsl`; copy smooth_light.hlsli into the pack too): the clean, rounded look of a rendered toy, without lines and
// without hard shadow bands. One wrapped key light from above, a paler sheen, and soft light from behind along the outline.
// The lights hang on the camera, and the screen shows about the colours of the texture in any weather.
//
// matcap_tint: depth of the shade 0..1, light from behind, sheen
// For avatars with parts that a shape folds over there are two more: toon_soft_own.hlsl and toon_soft_folding.hlsl.
#ifndef TS_FOLDING
#define SL_SOLVES_CAMERA
#endif
#include "smooth_light.hlsli"

static const float3 TS_KEY = float3(-0.26, 0.80, 0.54);   // from above, as the show lights them
static const float3 TS_PALE = float3(0.92, 0.80, 0.94);   // what the paint fades to where it faces up
static const float3 TS_SHADE = float3(0.40, 0.30, 0.42);  // paint on the side away from the light, never black
static const float TS_LIT = 1.10;

#ifdef TS_FOLDING
float4 ts_near(uint2 px, int2 step, float z)
{
    uint2 at = uint2(clamp(int2(px) + step, int2(0, 0), int2(RenderWidth - 1u, RenderHeight - 1u)));
    float d = SceneDepth.Load(int3(at, 0));
    float there = cm_is_geometry_depth(d) && abs(cm_linearize_depth(d) - z) < 0.03 ? 1.0 : 0.0;
    return float4(sl_depth_normal(at, d), 1.0) * there;
}

// A shape moves the points of a mesh and not its normals. Where the two no longer fit, the normal comes from the depth.
float3 ts_folded_normal(uint2 px, float sceneD, float3 n)
{
    float z = cm_linearize_depth(sceneD);
    int r = int(clamp(0.8 * sl_pixels_per_cm(z), 1.0, 8.0)); // 8 mm around, which hides the edges of the triangles
    // Written out: D3DCompile gave wrong normals for the same thing as a loop.
    float4 sum = float4(sl_depth_normal(px, sceneD), 1.0);
    sum += ts_near(px, int2(r, 0), z) + ts_near(px, int2(-r, 0), z) + ts_near(px, int2(0, r), z) + ts_near(px, int2(0, -r), z);
    sum += ts_near(px, int2(r, r), z) + ts_near(px, int2(-r, r), z) + ts_near(px, int2(r, -r), z) + ts_near(px, int2(-r, -r), z);
    float3 seen = normalize(sum.xyz);
    return normalize(lerp(seen, n, smoothstep(0.55, 0.90, dot(n, seen))));
}
#endif

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    uint2 px = tid.xy;
    float3 paint = saturate(SavedAlbedo.Load(int3(px, 0)).rgb); // linear already. Read first: D3DCompile can draw black otherwise
#ifndef TS_FOLDING
    uint word = EnvState[19];
    sl_solve_camera(group.xy, thread, word); // the word belongs to another avatar, if there is one
#endif
    float sceneD;
    if (!cm_is_my_pixel(px, sceneD))
    {
        return;
    }
    MaterialProfile p = cm_profile();
    float3 n = normalize(sl_view_normal(px, sceneD));
#ifdef TS_FOLDING
    n = ts_folded_normal(px, sceneD, n);
#endif
    float3 v = normalize(cm_view_dir(px, sceneD));
    float3 key = normalize(TS_KEY);
    float f = 1.0 - saturate(dot(n, v));
    float nh = saturate(dot(n, normalize(key + v)));

    float wrap = saturate(dot(n, key) * 0.6 + 0.4);
    float light = smoothstep(0.0, 0.95, wrap);
    float3 c = paint * lerp(1.0, lerp(TS_SHADE, TS_LIT.xxx, light), saturate(p.matcap_tint.x));

    float top = max(paint.r, max(paint.g, paint.b));
    c = lerp(c, TS_PALE, 0.17 * p.matcap_tint.x * smoothstep(0.15, 1.0, n.y) * smoothstep(0.02, 0.2, top));

    float left = smoothstep(0.42, 0.98, dot(n, normalize(float3(-0.93, 0.30, -0.05)))) * smoothstep(0.36, 0.98, f);
    float right = smoothstep(0.62, 1.0, dot(n, normalize(float3(0.95, 0.20, -0.22)))) * smoothstep(0.55, 0.95, f);
    c += p.matcap_tint.y * (left + 0.5 * right) * (paint * 0.8 + 0.22);

    c += p.matcap_tint.z * wrap * (0.05 * pow(max(nh, 1e-4), 10.0) + 0.05 * pow(max(nh, 1e-4), 60.0)) * (0.35 + paint);

    // The inverse of the tone curve, so that the screen shows about these colours
    c = -log(1.0 - min(max(c, 0.0) * 0.92, 0.97)) / 0.8;
    HdrColorOut[px] = float4(c * cm_scene_white(), cm_hdr_in(px).a);
}
