// Shirt, arms, sleeves. Always worn and the largest piece, so it solves the camera for all.
#define KT_PIECE KT_TOP
#define SL_SOLVES_CAMERA
#include "teto.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    float3 stored = max(SavedAlbedo.Load(int3(tid.xy, 0)).rgb, 0.0); // first, see kt_pixel
    sl_solve_camera(gid.xy, gi, EnvState[19]);
    kt_pixel(tid.xy, stored);
}
