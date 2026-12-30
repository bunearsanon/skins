// Body, tail, head, hair and eyelids: fur with Meow Skulls' Fortnite lobby rim lighting. Solves the camera.
#define SL_SOLVES_CAMERA
#include "laughy_llama.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    // One step at a time: with such calls nested in one expression D3DCompile (as run by Proton) wrote black.
    float3 stored = ll_stored(tid.xy);
    LlView w = ll_view(tid.xy, sceneD);
    float3 colour = sl_to_linear(stored);
    float3 lit = ll_fur_lit(tid.xy, w, colour);
    float3 c = ll_bright(lit * LL_EXPOSURE);
    ll_write(tid.xy, c);
}
