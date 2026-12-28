// Arms and legs: bandages over smoke, two stickers. Always worn, so it solves the camera.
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
    float sticker = smoothstep(0.25, 0.40, (max(s.r, max(s.g, s.b)) - min(s.r, min(s.g, s.b))) / max(max(s.r, max(s.g, s.b)), 0.05));
    float3 cloth = bb_cloth(t.base, w, 0.3, 0.82);
    float3 shiny = bb_plain(t.base, w, 1.15, 0.8);
    float3 c = lerp(cloth, shiny, sticker);
    float3 body = bb_smoke(t.clouds, w);
    bb_write(tid.xy, lerp(c, body, t.smoke));
}
