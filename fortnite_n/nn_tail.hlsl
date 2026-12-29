// The tail: hose, metal, and the vial. In Fortnite noise drifts through the liquid at half a tile per second and stains it from yellow
// to orange. A custom material knows no place on the body, so the texture holds two patterns of the same kind (red and green, 0 to 0.62,
// under full blue) and the shader turns from one to the other and on to their opposites.
#include "fnn.hlsli"

float nn_wet(float3 stored)
{
    return smoothstep(0.14, 0.34, stored.b - 0.5 * (stored.r + stored.g));
}

float3 nn_liquid(float3 stored, NnView w)
{
    float2 at = saturate(stored.rg / 0.62) - 0.5;
    float turn = frac(cm_time() * FNN_FLOW / 6.2831853) * 6.2831853;
    float blot = 0.5 + at.x * cos(turn) + at.y * sin(turn);
    float s = smoothstep(0.57, 0.68, blot);
    float3 base = float3(0.768, 0.768, 0.0947) - s * float3(0.0598, 0.4134, 0.0467);
    float3 glow = float3(0.2689, 0.2689, 0.0331) - s * float3(0.0209, 0.1447, 0.0164);
    float3 c = (base * w.light * 0.62 + glow) * float3(1.0, 1.0, 1.25);
    return c * FNN_LIQUID + FNN_SHINE * (0.02 + 0.30 * nn_power(w.f, 4.0)) * w.studio;
}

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
    float wet = nn_wet(stored);
    float3 s = stored;
    s.b = min(s.b, max(s.r, s.g)); // on the way to the vial's edge the blue of the code is no paint
#ifdef CM_HAS_MATERIAL
    float metal = smoothstep(0.30, 0.65, cm_metalness(tid.xy)) * (1.0 - wet);
#else
    float metal = smoothstep(0.035, 0.09, s.g - s.r) * (1.0 - wet);
#endif
    float shine = smoothstep(0.30, 0.45, s.r - s.b) * smoothstep(0.55, 0.75, s.r); // strip on the blade
    s.g = min(s.g, s.r);
    s = lerp(s.ggg, s, smoothstep(0.24, 0.36, s.g)); // black rubber
    float3 paint = nn_calm(sl_to_linear(s));
    float3 c = paint * w.light + FNN_SHINE * (0.012 + 0.14 * nn_power(w.f, 3.0)) * w.studio; // rubber
    c = lerp(c, nn_metal(paint, w, 0.0), metal);
    c += FNN_RIM * w.edge * (paint * 0.9 + 0.045);
    float3 dry = nn_expose(c * (1.0 - wet), paint * shine * 0.8, 0.0);
    float3 vial = nn_liquid(stored, w);
    vial = -log(1.0 - min(vial * 0.92, 0.97)) / 0.8;
    cm_mark_glow(tid.xy, lerp(0.45 * shine, 0.35, wet)); // the parts of the strip and of the liquid that are light
    nn_out(tid.xy, lerp(dry, vial, wet));
}
