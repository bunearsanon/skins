// Three silver rings. Can be taken off, so it does not solve the camera but reads what the others found.
#include "battletail.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 stored = bt_stored(tid.xy);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    BtView w = bt_view(tid.xy, sceneD);
    float3 c = bt_metal(sl_to_linear(stored), w);
    bt_write(tid.xy, c);
}
