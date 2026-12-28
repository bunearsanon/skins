// The long hair down her back.
#include "yuri_hair.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    yr_hair(tid.xy, sceneD, yr_albedo(tid.xy));
}
