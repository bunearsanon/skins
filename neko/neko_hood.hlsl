// Hood up: the hood, cat ears and the LED face.
#define NK_HOOD
#include "neko.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    uint style = nk_style();
    float3 stored = nk_stored(tid.xy);
    NkView w = nk_view(tid.xy, sceneD);
    if (style == GALAXY && nk_is_sky(stored))
    {
        float3 sky = nk_sky(tid.xy, stored, w);
        cm_mark_glow(tid.xy, 1.0);
        nk_write(tid.xy, sky);
        return;
    }
    if (nk_on_screen(stored))
    {
        float3 screen = nk_screen(style, w, tid.xy, sceneD, stored);
        cm_mark_glow(tid.xy, 1.0);
        nk_write(tid.xy, screen);
        return;
    }
    NkSurface s = nk_surface(style, stored, NK_HOOD_TOP);
    float3 c = nk_lit(tid.xy, style, w, s, false);
    cm_mark_glow(tid.xy, smoothstep(0.0, 0.35, s.glow));
    nk_write(tid.xy, c);
}
