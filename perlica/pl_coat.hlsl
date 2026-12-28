// Coat, hood, sleeves, shoulder gear. Always worn and the largest piece, so it solves the camera for all.
#define PL_PIECE PL_COAT
#define SL_SOLVES_CAMERA
#include "perlica.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    float3 stored = max(SavedAlbedo.Load(int3(tid.xy, 0)).rgb, 0.0); // first, see pl_pixel
    sl_solve_camera(gid.xy, gi, 0u);
    pl_pixel(tid.xy, stored);
}
