// Sleeves, shorts, belt, shoes, claws; hat and collar. Solves the camera: the hat may be all there is in a close-up.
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
    float3 stored = sl_to_stored(texel);
    float metal = mt_is_metal(stored);
    float level = sl_to_linear(max(stored.r, stored.b).xxx).r;
    float lens = smoothstep(0.30, 0.55, stored.g - max(stored.r, stored.b));
    float3 plain = mt_plain(texel, w) + mt_ink(texel, w);
    float3 color = lerp(plain, mt_metal(level, w), metal);
    mt_write(tid.xy, lerp(color, mt_lens(stored.g, w), lens));
}
