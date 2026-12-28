// Visor with the frames of the face, lower face and neck.
#include "fnn.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 stored = nn_texel(tid.xy); // read first: D3DCompile can draw black otherwise
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    NnView w;
    nn_view(tid.xy, sceneD, w);
    float3 paint = sl_to_linear(stored);
    float3 eyes = lerp(paint, float3(1.0, 1.0, 0.57), 0.8 * smoothstep(0.30, 0.62, dot(paint, NN_LUMA)));
    paint = nn_calm(paint);
    float luma = dot(paint, NN_LUMA);
    float glow = smoothstep(0.06, 0.16, min(stored.r, stored.g) - stored.b);
    float shell = smoothstep(0.20, 0.42, luma) * (1.0 - glow);
    float visor = (1.0 - smoothstep(0.02, 0.10, luma)) * (1.0 - glow);

    float3 c = paint * w.light * (1.0 - glow);
    c += nn_lacquer(w, shell);
    // The lobby's upright lamp in the glass: a narrow streak above, a short one below it
    float across = w.r.x + 0.40;
    float streak = exp(-across * across / 0.0040) * (smoothstep(0.24, 0.34, w.r.y) * (1.0 - smoothstep(0.55, 0.72, w.r.y))
        + 0.7 * smoothstep(-0.16, -0.10, w.r.y) * (1.0 - smoothstep(-0.05, 0.0, w.r.y)));
    c += FNN_SHINE * visor * ((0.007 + 0.30 * nn_power(w.f, 4.0)) * w.studio + 0.55 * streak);
    c += FNN_RIM * w.edge * (paint * 0.9 + 0.045) * (1.0 - glow);
    cm_mark_glow(tid.xy, glow);
    nn_out(tid.xy, nn_expose(c, eyes * glow * FNN_GLOW, visor));
}
