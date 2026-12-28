// Eye colour for a separate eyes piece, run after the built-in toon pass (`post_uber = true`).
// `matcap_tint` carries (hue shift 0..1, saturation 0..2, brightness 0.25..2); the avatar plugin sets it live
// through `register_profile`, and [0, 1, 1] in shader.toml leaves the drawn eyes as they are.
#include "larp_custom_materials.hlsli"

float3 rgb_to_hsv(float3 c)
{
    float4 K = float4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
    float4 p = lerp(float4(c.bg, K.wz), float4(c.gb, K.xy), step(c.b, c.g));
    float4 q = lerp(float4(p.xyw, c.r), float4(c.r, p.yzx), step(p.x, c.r));
    float d = q.x - min(q.w, q.y);
    return float3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-5)), d / (q.x + 1.0e-5), q.x);
}

float3 hsv_to_rgb(float3 c)
{
    float3 p = abs(frac(c.xxx + float3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
    return c.z * lerp(float3(1.0, 1.0, 1.0), saturate(p - 1.0), c.y);
}

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    uint2 px = tid.xy;
    if (!cm_is_my_pixel(px))
    {
        return;
    }
    float3 k = cm_profile().matcap_tint;
    if (k.x < 0.0005 && abs(k.y - 1.0) < 0.0005 && abs(k.z - 1.0) < 0.0005)
    {
        return;
    }
    float4 cur = cm_hdr_out_load(px);
    float lum = max(max(cur.r, cur.g), max(cur.b, 1.0e-5));
    float3 hsv = rgb_to_hsv(cur.rgb / lum);
    hsv.x = frac(hsv.x + k.x);
    hsv.y = saturate(hsv.y * k.y);
    float3 shifted = hsv_to_rgb(hsv) * lum * k.z;

    // Recolour the iris only. The eye whites pick up the colour of the lights, so go by the texture.
    float3 albedo = cm_albedo(px, max(cur.rgb, 0.0), cm_scene_white());
    float top = max(albedo.r, max(albedo.g, albedo.b));
    float sat = (top - min(albedo.r, min(albedo.g, albedo.b))) / max(top, 1.0e-4);
    float iris = smoothstep(0.12, 0.30, sat);
    HdrColorOut[px] = float4(max(lerp(cur.rgb, shifted, iris), 0.0), cur.a);
}
