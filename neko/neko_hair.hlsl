// Hood down: collar, braids and the ears made of cable.
#define NK_HOOD
#include "neko.hlsli"

static const float3 NK_MAUVE = float3(0.90, 0.53, 1.0);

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
    NkSurface s = nk_surface(style, stored, 1.0);
    // Which part is hair shows in its colour: blond, blue (the texture's mark for mauve), grey blue, purple.
    float3 hue = s.colour / max(max(s.colour.r, s.colour.g), max(s.colour.b, 1e-4));
    bool hair = (style == GOLD && hue.b > 0.14 && hue.b < 0.45 && hue.r > 0.98) || (style == HOLO && hue.r < 0.65 && hue.g < 0.65)
             || (style == ICE && hue.r > 0.35 && hue.r < 0.68 && hue.b > 0.98) || (style == GALAXY && hue.r > 0.4 && hue.g < 0.5 && hue.b > 0.95 && max(s.colour.r, s.colour.b) > 0.12);
    if (style == HOLO && hair)
    {
        s.colour = s.colour.b * NK_MAUVE;
    }
    float3 c = nk_lit(tid.xy, style, w, s, hair);
    cm_mark_glow(tid.xy, smoothstep(0.0, 0.35, s.glow));
    nk_write(tid.xy, c);
}
