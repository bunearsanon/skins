// Orange silk bow. Too small to solve the camera from; reads what the others found.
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
    float3 s = sl_to_stored(t.base);
    float heart = smoothstep(-0.02, 0.06, s.b - s.g);
    float3 silk = bb_silk(t.base, w);
    // Crimson in the recording, both the rim and the middle; the pale blue ring between them keeps its colour.
    float red = smoothstep(0.15, 0.35, s.r - s.g);
    float3 enamel = bb_plain(lerp(t.base, 0.50 * bb_rich(t.base, 1.8), red), w, 1.15, 0.35);
    bb_write(tid.xy, lerp(silk, enamel, heart));
}
