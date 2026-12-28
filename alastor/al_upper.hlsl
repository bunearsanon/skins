// Coat, sleeves, gloves, shirt and bow tie. Always worn and the largest piece, so it solves the camera for all.
#define AL_PIECE AL_UPPER
#define SL_SOLVES_CAMERA
#include "alastor.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    // Read before the camera is solved: compiled the other way round D3DCompile drew the piece black.
    float3 albedo = al_albedo(tid.xy);
    sl_solve_camera(gid.xy, gi, 0u);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    al_draw(tid.xy, albedo, sceneD, 4.5);
}
