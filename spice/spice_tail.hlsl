// The tail. Too thin to solve the camera from; reads what suit and head found.
#include "spice.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 texel = sc_texel(tid.xy);
    float3 world = sl_world_normal(SavedNormal.Load(int3(tid.xy, 0)).rgb);
    ScView w = sc_view(tid.xy, sceneD);
    sc_write(tid.xy, sc_suit(texel, world, w));
}
