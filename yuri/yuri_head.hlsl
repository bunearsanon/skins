// Head: shaded skin with a blush; eyes, lashes, brows and mouth as painted.
#include "yuri.hlsli"

static const float3 YR_SKIN_LIT = float3(247, 225, 208);
static const float3 YR_SKIN_BLUSH = float3(255, 211, 181);
static const float3 YR_SKIN_EAR = float3(241, 148, 140);
static const float3 YR_SKIN_WHITE = float3(251, 250, 248);
static const float3 YR_SKIN_SHADE = float3(239, 142, 126);
static const float3 YR_SKIN_LINE = float3(46, 4, 16);
static const float3 YR_SKIN_EDGE = float3(78, 22, 30); // Fortnite: (46, 4, 16), but softened over a pixel or two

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
    float3 c = albedo;
    if (albedo.g >= top && v > 0.10)
    {
        float3 n = normalize(sl_view_normal(tid.xy, sceneD));
        float white = min(albedo.r, albedo.b) / top;
        float2 tint = saturate((albedo.rb / top - white) / 0.85);
        float3 lit = sl_to_linear(YR_SKIN_LIT / 255.0);
        lit += tint.x * (sl_to_linear(YR_SKIN_BLUSH / 255.0) - lit) + tint.y * (sl_to_linear(YR_SKIN_EAR / 255.0) - lit);
        float3 skin = lerp(sl_to_linear(YR_SKIN_SHADE / 255.0), lit, yr_lit(n, 0.9 * yr_threshold(v), 0.25));
        skin = lerp(skin, sl_to_linear(YR_SKIN_LINE / 255.0), yr_drawn(v));
        skin = lerp(skin, sl_to_linear(YR_SKIN_EDGE / 255.0), yr_outline(tid.xy, sceneD, 0.15, 0.025));
        c = lerp(skin, top.xxx, white); // the white of the eye, and greys that happen to be a trace green
    }
    yr_write(tid.xy, c);
}
