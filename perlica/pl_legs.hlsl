// Tights, shoes and what is strapped to the legs.
#define PL_PIECE PL_LEGS
#include "perlica.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    pl_pixel(tid.xy, max(SavedAlbedo.Load(int3(tid.xy, 0)).rgb, 0.0));
}
