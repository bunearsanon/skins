// VODKA's built-in toon look with a smooth rim (`custom_hlsl`, replaces the built-in pass; same shader.toml values).
// The built-in pass has no camera matrices, so its rim uses normals from the depth buffer, and those are flat per
// triangle: up close the rim falls apart into facets. Everything else here is the built-in code.
// Copy smooth_light.hlsli into the pack too. With glowing parts: toon_smooth_rim_glow.hlsl.
#define SL_SOLVES_CAMERA
#include "smooth_light.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    uint word = EnvState[19];
    sl_solve_camera(group.xy, thread, word); // the word belongs to another avatar, if there is one
    uint2 px = tid.xy;
    float sceneD;
    if (!cm_is_my_pixel(px, sceneD))
    {
        return;
    }
    MaterialProfile p = cm_profile();
    float4 hdr = cm_hdr_in(px);
    float3 lit = max(hdr.rgb, 0.0);
    float white = cm_scene_white();
    MaterialProfile flat = p;
    flat.flags = p.flags & ~FLAG_USE_FRESNEL_RIM;
    float3 albedo;
    float light;
    float3 c = cm_eval_uber_toon(px, TargetProfileId, sceneD, flat, lit, white, albedo, light);
    if ((p.flags & FLAG_USE_FRESNEL_RIM) != 0u)
    {
        float3 n = sl_view_normal(px, sceneD), v = cm_view_dir(px, sceneD);
        float edge = pow(saturate(1.0 - abs(dot(n, v))), max(p.rim_power, 0.25));
        float amount = light / white;
        float3 chroma = clamp(cm_filter_irradiance(px, albedo) / max(light, 1e-4), 0.55, 1.65);
        chroma = lerp(1.0, chroma, lerp(0.35, 0.70, saturate(p.shadow_preserve)) * saturate(amount * 2.5));
        c += p.rim_color * lerp(1.0, chroma, 0.5) * (p.rim_intensity * edge * lerp(1.0, saturate(amount * 1.35), saturate(p.rim_light_mask)) * white);
    }
#ifdef TOON_GLOW
    // matcap_tint: lowest saturation, lowest brightness, intensity of what glows
    float top = max(albedo.r, max(albedo.g, albedo.b));
    float sat = (top - min(albedo.r, min(albedo.g, albedo.b))) / max(top, 1.0e-4);
    float glow = smoothstep(p.matcap_tint.x, p.matcap_tint.x + 0.15, sat) * smoothstep(p.matcap_tint.y, p.matcap_tint.y + 0.2, top);
    c = max(c, albedo * (white * p.matcap_tint.z * glow));
#endif
    HdrColorOut[px] = float4(max(c, 0.0), hdr.a);
}
