// Paints and shading of front hair, bow and ponytail.
#define MK_HAS_PAINTS
static const float3 MK_PAINTS[24] = {
    float3(225, 158, 134), float3(178,  85,  99), float3( 87,  12,  27),
    float3(225, 158, 134), float3(178,  85,  99), float3( 87,  12,  27), // hair
    float3(255, 255, 255), float3(218, 223, 243), float3( 37,  48,  74), // bow
    float3(174,  88,  98), float3(164,  78,  92), float3( 87,  12,  27), // dark: between the strands of the fringe
    float3(225, 158, 134), float3(178,  85,  99), float3( 87,  12,  27), // (free)
    float3(225, 158, 134), float3(178,  85,  99), float3( 87,  12,  27), // band: where the highlight may be
    float3(188, 197, 240), float3(127, 143, 200), float3( 37,  48,  74), // fold: depth of the bow
    float3(225, 158, 134), float3(178,  85,  99), float3( 87,  12,  27), // (free)
};
#include "monika.hlsli"

static const float3 MK_HAIR_LINE = float3(54, 3, 8); // DFLine_Color; the outline has the paint's own

void mk_hair(uint2 px, float sceneD, float3 albedo)
{
    float top = mk_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 corner = mk_corner(albedo, top);
    MkPaint p = mk_paint(corner);
    float3 n = normalize(sl_view_normal(px, sceneD));
    float3 view = cm_view_dir(px, sceneD);
    float lit = mk_lit(n, mk_threshold(v), 0.5);
    float3 c = lerp(p.shade, p.lit, lit);
    float band = corner.r * corner.b * (1.0 - corner.g);
    float shine = mk_shine(n, view, 1.0, 0.4, 0.21, 0.72);
    c += band * 0.353 * shine * lerp(0.2, 1.0, lit) * float3(0.888, 0.539, 0.162);
    c = lerp(c, sl_to_linear(MK_HAIR_LINE / 255.0), mk_drawn(v));
    c = lerp(c, p.outline, mk_outline(px, sceneD, 0.10, 0.008));
    mk_write(px, c);
}
