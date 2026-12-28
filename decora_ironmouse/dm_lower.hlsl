// Legs, stockings, leg warmers, sandals.
#define DM_PIECE DM_LOWER
#include "decora.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    dm_pixel(tid.xy, max(SavedAlbedo.Load(int3(tid.xy, 0)).rgb, 0.0));
}
