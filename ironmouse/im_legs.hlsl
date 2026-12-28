// Shorts, stockings and shoes.
#define IM_TABLE IM_BODY
#define IM_ROWS IM_BODY_ROWS
#include "ironmouse.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    im_body(tid.xy, max(SavedAlbedo.Load(int3(tid.xy, 0)).rgb, 0.0));
}
