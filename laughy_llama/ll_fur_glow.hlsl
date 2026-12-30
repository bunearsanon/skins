// Head variants with self-lit accents (Xmas Reindeer nose, Courtneigh horn). Solves the camera.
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
    MaterialProfile p = cm_profile();
    float3 colour = sl_to_linear(stored);
    float3 lit = ll_fur_lit(tid.xy, w, colour);
    float glow = ll_glow_mask(colour, p.matcap_tint);
    float3 shine = colour * (p.matcap_tint.z * glow);
    float3 sum = lit + shine;
    cm_mark_added_glow(tid.xy, shine, sum);
    float3 c = ll_bright(sum * LL_EXPOSURE);
    ll_write(tid.xy, c);
}
