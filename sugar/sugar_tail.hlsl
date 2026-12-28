// The tail. Too thin to solve the camera from; reads what body and head found.
#include "sugar.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 texel = sg_texel(tid.xy);
    SgView w = sg_view(tid.xy, sceneD);
    sg_write(tid.xy, sg_clothes(tid.xy, texel, w));
}
