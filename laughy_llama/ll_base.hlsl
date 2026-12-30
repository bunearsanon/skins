// Base mesh: eyes, brows, lashes, lid lines, tongue, tooth and hooves.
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
#ifdef CM_HAS_MATERIAL
    float metal = smoothstep(0.35, 0.65, cm_metalness(tid.xy));
    float mirror = lerp(0.45, 0.85, 1.0 - cm_roughness(tid.xy));
#else
    float metal = 0.0;
    float mirror = 0.65;
#endif
    float3 colour = sl_to_linear(stored);
    // Eyes glow gently with their own colour (0.45) on top of matte key light + subtle specular highlight, matching ms_base.
    float3 shine = colour * (0.45 * LL_EYES);
    float3 lit = ll_matte(w, colour * 0.75) + shine + w.shine * 0.15;
    float3 eyes = ll_bright(lit * LL_EXPOSURE);
    float3 steel = ll_bright((ll_metal(w, colour, mirror) * 1.25 + w.edge * 0.45) * LL_EXPOSURE);
    float3 c = lerp(eyes, steel, metal);
    cm_mark_added_glow(tid.xy, lerp(shine, 0.0, metal), lerp(lit, 1.0, metal));
    ll_write(tid.xy, c);
}
