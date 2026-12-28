// Head: shaded skin with a blush; eyes, lashes, brows and mouth as painted.
#include "monika.hlsli"

static const float3 MK_SKIN_LIT = float3(247, 223, 203);
static const float3 MK_SKIN_BLUSH = float3(241, 150, 139);
static const float3 MK_SKIN_SHADE = float3(216, 129, 117);
static const float3 MK_SKIN_LINE = float3(54, 3, 8);
static const float3 MK_SKIN_EDGE = float3(84, 22, 28); // Fortnite: (46, 4, 16), but softened over a pixel or two

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 albedo = mk_albedo(tid.xy);
    float top = mk_top(albedo);
    float v = sl_to_stored(top.xxx).x;
    float3 c = albedo;
    if (albedo.b >= top && albedo.g < 0.06 * top && v > 0.10)
    {
        float3 n = normalize(sl_view_normal(tid.xy, sceneD));
        float3 lit = lerp(sl_to_linear(MK_SKIN_LIT / 255.0), sl_to_linear(MK_SKIN_BLUSH / 255.0), saturate(albedo.r / top / 0.85));
        c = lerp(sl_to_linear(MK_SKIN_SHADE / 255.0), lit, mk_lit(n, 0.9 * mk_threshold(v), 0.25));
        c = lerp(c, sl_to_linear(MK_SKIN_LINE / 255.0), mk_drawn(v));
        c = lerp(c, sl_to_linear(MK_SKIN_EDGE / 255.0), mk_outline(tid.xy, sceneD, 0.15, 0.025));
    }
    else
    {
        // Measured on the recording: the green of the iris is a little calmer there than it is painted.
        c *= lerp(1.0, float3(1.0, 0.80, 1.35), smoothstep(0.08, 0.30, albedo.g - max(albedo.r, albedo.b)));
    }
    mk_write(tid.xy, c);
}
