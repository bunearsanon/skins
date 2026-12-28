// Legs, mask and bear charm: pieces that never hide the others.
#include "kawaii.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (cm_is_my_pixel(tid.xy, sceneD))
    {
        kt_piece(tid.xy, sceneD, kt_albedo(tid.xy), kt_palette());
    }
}
