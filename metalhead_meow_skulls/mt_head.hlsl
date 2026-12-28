// Head and mouths. Solves the camera too: in a close-up it may be alone.
#define SL_SOLVES_CAMERA
#include "metalhead.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 texel = mt_texel(tid.xy);
    MtView w = mt_view(tid.xy, sceneD);
    float3 stored = sl_to_stored(texel);
    float top = max(stored.r, max(stored.g, stored.b)), low = min(stored.r, min(stored.g, stored.b));
    // Lids and lashes are the only plain dark grey, the eyes the only thing this bright or this yellow. Neither is fuzzy.
    float eye = saturate(smoothstep(0.78, 0.88, top) + smoothstep(0.30, 0.45, stored.g - stored.b));
    float fuzzy = smoothstep(0.02, 0.05, top - low) * (1.0 - eye);
    float3 color = lerp(mt_plain(texel, w), mt_cloth(texel, w), fuzzy);
    mt_write(tid.xy, lerp(color, texel * mt_key(w, float3(0.72, 0.75, 0.88), float3(1.0, 1.0, 1.0)), eye));
}
