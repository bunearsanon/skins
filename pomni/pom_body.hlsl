// Suit, legs and shoes. Always worn, so it solves the camera.
#define SL_SOLVES_CAMERA
#include "pom.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    float3 paint = pom_paint(tid.xy); // read before the camera is solved: D3DCompile can draw black otherwise
    sl_solve_camera(gid.xy, gi, 0u);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    PomView w;
    pom_view(tid.xy, sceneD, w);
    w.edge *= 0.35; // the lobby lights hat and sleeves from behind, the legs and shoes hardly
    pom_out(tid.xy, pom_lit(paint, w, pom_skin(paint)));
}
