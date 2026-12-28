// Hair, ears and antlers; the monocle; the tentacles of Demon Form.
#define AL_PIECE AL_HAIR
#include "alastor.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 albedo = al_albedo(tid.xy);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    al_draw(tid.xy, albedo, sceneD, 5.0);
}
