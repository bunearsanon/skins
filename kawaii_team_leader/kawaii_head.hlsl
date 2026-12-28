// Head: skin with a blush, whiskers, lashes, brows, mouth and eyes. One texture for all styles; Dark Kawaii has other eyes
// and brows, and the Super Level paints all of it by region.
#include "kawaii.hlsli"

static const float3 KT_HEAD_INK = float3(0.0065, 0.0025, 0.0035);

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 albedo = kt_albedo(tid.xy);
    float top = kt_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 corner = kt_corner(albedo, top);
    uint palette = kt_style() == 1u ? 2u : 1u;
    KtPaint p = kt_paint(corner, palette);
    // Eyes are lit from within: the iris runs from its dark (`lit` of the table) to its light end by the value.
    float iris = corner.z * (1.0 - corner.x) * (1.0 - corner.y), heart = corner.z * corner.x * (1.0 - corner.y);
    float eye = saturate(iris + heart), run = saturate((v - KT_FLOOR) / (1.0 - KT_FLOOR));
    float3 inner = lerp(p.lit, p.shade, iris * run);
    p.lit = lerp(p.lit, inner, eye);
    p.shade = lerp(p.shade, inner, eye);
    bool comic = kt_comic();
    if (comic)
    {
        kt_comic_paint(p);
        kt_comic_pattern(tid.xy, sceneD, p);
        p.lit = lerp(p.lit, p.lit * (0.45 + 1.1 * run), iris);
    }
    p.ink = comic ? 0.0 : KT_HEAD_INK;
    p.solid = 1.0;
    p.curve = lerp(float2(0.02, 0.0), float2(0.08, 0.0), eye);
    float threshold = lerp(kt_threshold(v), KT_SPAN, eye);
    float3 c = kt_shade(tid.xy, sceneD, p, threshold, kt_drawn(v), comic);
    if (eye > 0.5)
    {
        c = lerp(p.lit, p.ink, kt_drawn(v));
    }
    kt_write(tid.xy, c);
}
