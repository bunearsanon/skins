// Thighs, socks and shoes with their blue toecaps.
#define YR_HAS_PAINTS
static const float3 YR_PAINTS[24] = {
    float3(255, 255, 255), float3(193, 203, 239), float3( 38,  52,  76),
    float3( 99, 174, 214), float3( 61, 108, 141), float3( 38,  52,  76), // sole: end of the toecap, darker
    float3(255, 255, 255), float3(193, 203, 239), float3( 38,  52,  76), // (free)
    float3(252, 235, 219), float3(239, 142, 126), float3(109,  79,  90), // skin
    float3(255, 253, 255), float3(170, 186, 214), float3( 38,  52,  76), // shoe
    float3(140, 197, 228), float3( 90, 130, 159), float3( 38,  52,  76), // toe
    float3(255, 255, 255), float3(193, 203, 239), float3( 38,  52,  76), // (free)
    float3(255, 255, 255), float3(193, 203, 239), float3( 38,  52,  76), // sock
};
#include "yuri.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 albedo = yr_albedo(tid.xy);
    float top = yr_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    YrPaint p = yr_paint(yr_corner(albedo, top));
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float lit = yr_lit(n, 0.05 + 0.95 * yr_threshold(v), 0.34);
    float3 c = lerp(p.shade, p.lit, lit);
    c = lerp(c, p.outline, max(yr_drawn(v), yr_outline(tid.xy, sceneD, 0.15, 0.008)));
    yr_write(tid.xy, c);
}
