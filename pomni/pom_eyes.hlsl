// Whites, pupils and lids: smooth as glass, with the lobby's lamp in them.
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
    float3 c = paint * (1.02 + 0.40 * w.key);
    float lamp = pom_power(w.nh, 420.0);
    c += POM_EYES * (0.90 * lamp + 0.05 * pom_power(w.nh, 30.0) + 0.02 * pom_power(w.f, 3.0));
    c += POM_RIM * w.edge * (paint * 0.8 + 0.1);
    pom_out(tid.xy, c);
}
