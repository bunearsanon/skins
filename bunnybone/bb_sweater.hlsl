// Knitted dress with glowing bones, belt and buckles, bandage and smoke at the neckline. The tears in the cuffs are plain dark. Always worn, so it solves the camera.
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
    float purple = smoothstep(0.06, 0.16, min(s.r, s.b) - s.g);
    float teal = bb_is_teal(t.base);
    float gold = smoothstep(0.35, 0.60, (s.r - s.b) / max(s.r, 0.05)) * (1.0 - purple);
    float black = 1.0 - smoothstep(0.22, 0.34, max(s.r, max(s.g, s.b)));
    float3 knit = bb_cloth(t.base, w, lerp(0.3, 0.75, purple), lerp(0.82, 1.32, purple));
    float3 belt = bb_plain(t.base, w, 1.0, 0.8);
    float3 c = lerp(knit, belt, black * (1.0 - purple));
    float3 buckle = bb_metal(t.base, w);
    c = lerp(c, buckle, gold);
    float3 bones = bb_glow(t.base, w);
    c = lerp(c, bones, teal);
    float3 body = bb_smoke(t.clouds, w);
    cm_mark_glow(tid.xy, teal * (1.0 - t.smoke));
    bb_write(tid.xy, lerp(c, body, t.smoke));
}
