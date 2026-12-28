// Paints and shading of her hair.
#define YR_HAS_PAINTS
static const float3 YR_PAINTS[24] = {
    float3(112,  78, 134), float3( 54,  40,  66), float3( 32,  12,  32),
    float3(142,  63, 170), float3( 90,  30, 107), float3( 32,  12,  32), // clip
    float3(112,  78, 134), float3( 54,  40,  66), float3( 32,  12,  32), // hair
    float3(134,  78, 126), float3(107,  55,  79), float3( 32,  12,  32), // tint: warm ends of the fringe and red depth of the hair
    float3(112,  78, 134), float3( 54,  40,  66), float3( 32,  12,  32), // (free)
    float3(112,  78, 134), float3( 54,  40,  66), float3( 32,  12,  32), // (free)
    float3(112,  78, 134), float3( 54,  40,  66), float3( 32,  12,  32), // band: where the highlight may be
    float3(112,  78, 134), float3( 54,  40,  66), float3( 32,  12,  32), // (free)
};
#include "yuri.hlsli"

// Front hair and the long hair down her back: the same paints and the same shading.
void yr_hair(uint2 px, float sceneD, float3 albedo)
{
    float top = yr_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 corner = yr_corner(albedo, top);
    YrPaint p = yr_paint(corner);
    float3 n = normalize(sl_view_normal(px, sceneD));
    float lit = yr_lit(n, 0.9 * yr_threshold(v), 0.78); // the softest shade of the four girls
    float3 c = lerp(p.shade, p.lit, lit);
    // Patches of sheen, painted by hand on the strands and all over the clip. None in the shade.
    float band = max(corner.b * corner.g, corner.r * (1.0 - corner.g));
    // The light of the lobby reaches them less than ours does: 0.38 and a paler tone were measured on the recording.
    c += band * lit * yr_shine(n, cm_view_dir(px, sceneD), 0.68, 0.2, 0.0, 0.0) * 0.38 * 4.0 * float3(0.250, 0.166, 0.110);
    c = min(c, 1.0);
    c = lerp(c, p.outline, max(yr_drawn(v), yr_outline(px, sceneD, 0.15, 0.008)));
    // Also measured: her purple is a little deeper there than it is painted, most of all in the shade.
    c = max(lerp(dot(c, float3(0.2126, 0.7152, 0.0722)), c, lerp(1.22, 1.08, lit)), 0.0);
    yr_write(px, c);
}
