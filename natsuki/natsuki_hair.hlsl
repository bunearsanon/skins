// Hair with its two loops, the ribbons that hold them, and the painted hair clip.
#define NK_HAS_PAINTS
static const float3 NK_PAINTS[24] = {
    float3(249, 187, 195), float3(195, 113, 148), float3(124,  28,  60),
    float3(252, 205, 195), float3(231, 150, 148), float3(124,  28,  60), // (tip with highlight)
    float3(218, 138, 168), float3(186,  94, 136), float3(124,  28,  60), // (dark with highlight)
    float3(249, 187, 195), float3(195, 113, 148), float3(124,  28,  60), // band: where the highlight may be
    float3(200,  20,  38), float3( 98,   9,  30), float3(132,  16,  46), // ribbon
    float3(252, 205, 195), float3(231, 150, 148), float3(124,  28,  60), // tip: ends of the strands, almost skin
    float3(218, 138, 168), float3(186,  94, 136), float3(124,  28,  60), // dark: depth between the strands
    float3(249, 187, 195), float3(195, 113, 148), float3(124,  28,  60), // hair
};
#include "natsuki.hlsli"

static const float3 NK_HAIR_LINE = float3(162, 0, 69); // DFLine_Color; the outline has the paint's own

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 albedo = nk_albedo(tid.xy);
    float top = nk_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 corner = nk_corner(albedo, top);
    NkPaint p = nk_paint(corner);
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float3 view = cm_view_dir(tid.xy, sceneD);
    // Her shade has a hard edge: 0.1 where the other three girls of the club have 0.5.
    float lit = nk_lit(n, 0.9 * nk_threshold(v), 0.1);
    float3 c = lerp(p.shade, p.lit, lit);
    float band = (1.0 - corner.b) * max(corner.r, corner.g);
    c = min(c + band * 0.16 * nk_shine(n, view, 1.0, 0.4, 0.21, 0.0) * lerp(0.2, 1.0, lit), 1.0);
    // A white rim, only where the light comes from. Most of it lies under the outline.
    float edge = pow(max(1.0 - saturate(dot(n, view)), 1e-4), 5.28);
    c = lerp(c, 1.0, saturate((edge - 0.28) / 0.15) * saturate(dot(n, normalize(NK_KEY))) * NATSUKI_SHINE);
    c = lerp(c, sl_to_linear(NK_HAIR_LINE / 255.0), nk_drawn(v));
    c = lerp(c, p.outline, nk_outline(tid.xy, sceneD, 0.15, 0.008));
    nk_write(tid.xy, c);
}
