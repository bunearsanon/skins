// Skirt and the strap on its left.
#define KT_PIECE KT_SKIRT
#include "teto.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    kt_pixel(tid.xy, max(SavedAlbedo.Load(int3(tid.xy, 0)).rgb, 0.0));
}
