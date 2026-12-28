// Hair and ears (M_F_MED_Veiled_Glitch_FaceAcc): brighter towards the top.
#define VG_PART 1
#include "veiled_glitch.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    VeiledGlitchMaterial m = { 5.0, 35.0, 0.4, 0.4, float3(8.0, 2.099998, 6.180481) };
    VgSurface s = vg_surface(tid.xy, sceneD, VG_HAIR_Z0, VG_HAIR_DZ);
    float inside = 1.0 - smoothstep(0.04, 0.22, s.red);
    s.grid = saturate((s.red - VG_HAIR_WIRE_LOW - 0.01) / (VG_HAIR_WIRE_SPAN - 0.01));
    s.grid *= s.grid;
    float3 outer = vg_to_linear(vg_lut(float2(saturate(s.across) * 255.0 + 0.5, VG_PALETTE_Y)));
    float3 inner = vg_to_linear(vg_lut(float2((s.height - VG_HAIR_Z0) / VG_HAIR_DZ * 255.0 + 0.5, VG_INSIDES_Y)));
    float3 diffuse = lerp(outer, inner, inside);
    float3 n = vg_view_normal(tid.xy, sceneD), v = cm_view_dir(tid.xy, sceneD);
    float3 shine;
    float3 light = vg_emissive(m, 0.0, s.height, dot(n, v), cm_time(), diffuse, s.grid, shine);
    float3 c = vg_light(tid.xy, sceneD, n, v, diffuse, light);
    cm_mark_added_glow(tid.xy, shine, c);
    vg_write(tid.xy, c);
}
