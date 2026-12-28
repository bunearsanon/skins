// Hoodie, vest, legs, shoes and tail. Always worn, so it solves the camera and tells the head the style.
#define SL_SOLVES_CAMERA
#include "neko.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    sl_solve_camera(group.xy, thread, nk_style());
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    // One step at a time: with these calls nested in one expression D3DCompile (as run by Proton) wrote black.
    float3 stored = nk_stored(tid.xy);
    uint style = nk_style();
    NkView w = nk_view(tid.xy, sceneD);
    if (style == GALAXY && nk_is_sky(stored))
    {
        float3 sky = nk_sky(tid.xy, stored, w);
        cm_mark_glow(tid.xy, 1.0);
        nk_write(tid.xy, sky);
        return;
    }
    NkSurface s = nk_surface(style, stored, 1.0);
    float3 c = nk_lit(tid.xy, style, w, s, false);
    cm_mark_glow(tid.xy, smoothstep(0.0, 0.35, s.glow));
    nk_write(tid.xy, c);
}
