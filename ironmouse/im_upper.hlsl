// Hoodie, bodice, collar and hands. Always worn and the largest piece, so it solves the camera for all.
#define IM_TABLE IM_BODY
#define IM_ROWS IM_BODY_ROWS
#define SL_SOLVES_CAMERA
#include "ironmouse.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    float3 stored = max(SavedAlbedo.Load(int3(tid.xy, 0)).rgb, 0.0); // first, see im_body
    sl_solve_camera(gid.xy, gi, 0u);
    im_body(tid.xy, stored);
}
