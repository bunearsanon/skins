// Hat, bells and hair. The hair is the only dark paint.
#include "pom.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 paint = pom_paint(tid.xy); // read first: D3DCompile can draw black otherwise
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    PomView w;
    pom_view(tid.xy, sceneD, w);
    float top = max(paint.r, max(paint.g, paint.b));
    float hair = 1.0 - smoothstep(0.07, 0.16, top);
    float3 c = pom_lit(paint, w, 0.0);
    // Half metal with a highlight stretched across the strands: broad, tinted, strongest at a slant
    float across = abs(w.n.y - 0.30);
    float band = exp(-across * across / 0.10) * smoothstep(0.1, 0.9, w.key);
    c *= 1.0 - 0.25 * hair;
    c += POM_SHINE * hair * (paint * 0.8 + 0.020) * (0.6 * band + 1.0 * pom_power(w.f, 3.0) * w.key);
    c += POM_RIM * hair * w.edge * 0.30;
    pom_out(tid.xy, c);
}
