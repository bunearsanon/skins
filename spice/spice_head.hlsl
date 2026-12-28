// Pumpkin with ears and stem. Solves the camera too: in a close-up it may be alone.
#define SL_SOLVES_CAMERA
#include "spice.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 texel = sc_texel(tid.xy);
    ScView w = sc_view(tid.xy, sceneD);
    float glow;
    float3 c = sc_head(texel, w, glow);
    cm_mark_glow(tid.xy, glow);
    sc_write(tid.xy, c);
}
