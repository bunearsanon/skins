// Front hair with its painted highlight, and the bow.
#include "monika_hair.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    mk_hair(tid.xy, sceneD, mk_albedo(tid.xy));
}
