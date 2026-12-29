// Head, ears, neck: bandages over smoke, two silver rings, one eye. Solves the camera: in a close-up it may be alone.
#define SL_SOLVES_CAMERA
#include "bunnybone.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    float3 stored = bb_stored(tid.xy);
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    BbTexel t = bb_decode(stored);
    BbView w = bb_view(tid.xy, sceneD);
    float3 s = sl_to_stored(t.base);
    float3 c = bb_cloth(t.base, w, 0.3, 0.82);
#ifdef CM_HAS_MATERIAL
    float silver = smoothstep(0.30, 0.65, cm_metalness(tid.xy)) * (1.0 - t.smoke);
#else
    float silver = smoothstep(0.02, 0.10, stored.b - stored.r) * (1.0 - t.smoke);
#endif
    float3 rings = bb_metal(t.base.rrr, w);
    c = lerp(c, rings, silver);
    // Nothing else on the head is this orange. It shines by itself, `EmissiveFresnelPower` 5 darkens the border.
    float eye = smoothstep(0.30, 0.45, s.r - s.b);
    float3 shine = saturate(t.base * float3(1.25, 1.12, 0.80) * (0.72 + 0.40 * bb_power(w.nv, 5.0)) * BUNNYBONE_GLOW);
    c = lerp(c, shine, eye);
    float3 body = bb_smoke(t.clouds, w);
    cm_mark_glow(tid.xy, eye * (1.0 - t.smoke));
    bb_write(tid.xy, lerp(c, body, t.smoke));
}
