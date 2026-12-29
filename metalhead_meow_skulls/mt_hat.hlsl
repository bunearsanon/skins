// Bucket hat with rings and red sunglasses. Solves the camera: the hat may be all there is in a close-up.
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
    float metal = mt_is_metal(tid.xy);
    float level = max(texel.r, max(texel.g, texel.b));
    // Sunglasses lenses are the only red surface on the hat/FaceAcc diffuse texture (no green marker needed).
    float lens = smoothstep(0.18, 0.36, stored.r - max(stored.g, stored.b));
    float lensLevel = clamp(stored.r * 1.15, 0.4, 1.0);
    float3 plain = mt_plain(texel, w) + mt_ink(texel, w);
    float3 color = lerp(plain, mt_metal(level, w), metal);
    mt_write(tid.xy, lerp(color, mt_lens(lensLevel, w), lens));
}
