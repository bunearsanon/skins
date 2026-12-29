// Sleeves, shorts, belt, shoes, claws, and collar. Solves the camera: a piece may be alone in a close-up.
#define SL_SOLVES_CAMERA
#include "metalhead.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 texel = mt_texel(tid.xy);
    MtView w = mt_view(tid.xy, sceneD);
    float metal = mt_is_metal(tid.xy);
    float level = max(texel.r, max(texel.g, texel.b));
    float3 plain = mt_plain(texel, w) + mt_ink(texel, w);
    mt_write(tid.xy, lerp(plain, mt_metal(level, w), metal));
}
