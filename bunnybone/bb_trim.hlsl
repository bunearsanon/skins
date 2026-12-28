// Skull clip, pumpkin and bunny: painted plastic. Too small to solve the camera from; reads what the others found.
#include "bunnybone.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 stored = bb_stored(tid.xy);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    BbTexel t = bb_decode(stored);
    BbView w = bb_view(tid.xy, sceneD);
    float teal = bb_is_teal(t.base);
    float3 s = sl_to_stored(t.base);
    float pink = smoothstep(0.02, 0.10, s.b - s.g) * smoothstep(0.10, 0.25, s.r - s.g);
    float3 plastic = bb_plain(t.base * lerp(1.0, 0.66, pink), w, 1.0, 1.3);
    float3 leaves = bb_glow(t.base, w);
    cm_mark_glow(tid.xy, teal);
    bb_write(tid.xy, lerp(plastic, leaves, teal));
}
