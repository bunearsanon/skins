// Face, neck, brows, lashes and mouth.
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
    pom_out(tid.xy, pom_lit(paint, w, pom_skin(paint)));
}
