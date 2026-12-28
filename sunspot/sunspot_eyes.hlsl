// Eyes and brows, the same meshes for both faces.
#include "sunspot.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    bool cold = EnvState[19] == 2u;
    float3 stored = sl_to_stored(SavedAlbedo.Load(int3(tid.xy, 0)).rgb);
    float white = smoothstep(0.18, 0.62, stored.g);
    SpView w = sp_view(tid.xy, sceneD);
    float3 c = sp_matte(w, lerp(0.008, cold ? float3(0.80, 0.82, 0.80) : float3(0.74, 0.70, 0.60), white), 0.5);
    if (!cold)
    {
        c = lerp(c, sp_undo_tone(float3(0.93, 0.90, 0.78)) * (0.55 + 0.45 * w.nv), white * SUNSPOT_GLOW); // the whites glow too
        cm_mark_glow(tid.xy, white * SUNSPOT_GLOW);
    }
    sp_write(tid.xy, sp_saturate(c, cold));
}
