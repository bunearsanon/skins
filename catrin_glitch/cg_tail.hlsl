// The tail. Too thin to solve the camera from; reads what the others found.
#include "catrin.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 stored = cg_texel(tid.xy);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    CgView w = cg_view(tid.xy, sceneD);
    float3 c = cg_all(w, stored, 0.4, 0.5, 0.0);
    cg_write(tid.xy, c);
}
