// Belts, satchel, shoulder straps, gloves and halter: cloth/leather + metallic buckles via gear_mat_dtex.txt.
#include "laughy_llama.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    // One step at a time: with such calls nested in one expression D3DCompile (as run by Proton) wrote black.
    float3 stored = ll_stored(tid.xy);
    LlView w = ll_view(tid.xy, sceneD);
    float3 colour = sl_to_linear(stored);
    float3 lit = ll_gear_lit(tid.xy, w, colour, 0.5);
    float3 c = ll_bright(lit * LL_EXPOSURE);
    ll_write(tid.xy, c);
}
