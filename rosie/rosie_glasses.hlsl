// Frame of the glasses: polished plastic.
#include "rosie.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (cm_is_my_pixel(tid.xy, sceneD))
    {
        RoTexel t = ro_texel(ro_stored(tid.xy));
        ro_write(tid.xy, ro_shade(tid.xy, sceneD, t, 0u, 0.8));
    }
}
