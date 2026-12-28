// Shoes with glowing soles, and the bandaged ankles in them. Always worn, so it solves the camera.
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
    float teal = bb_is_teal(t.base);
    float3 leather = bb_plain(t.base, w, 1.30, 0.8);
    float3 shine = 0.42 * bb_glow(t.base, w);
    float3 sole = 0.62 * bb_plain(t.base, w, 1.10, 0.8) + shine;
    float3 c = lerp(leather, sole, teal);
    float3 body = bb_smoke(t.clouds, w);
    cm_mark_added_glow(tid.xy, shine * (teal * (1.0 - t.smoke)), c);
    bb_write(tid.xy, lerp(c, body, t.smoke));
}
