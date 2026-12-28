// Head, hair, torso and legs. All of them solve the camera: in first person only arms or legs may be on screen.
#define SL_SOLVES_CAMERA
#include "rosie.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    float3 stored = ro_stored(tid.xy); // before the camera, see there
    uint word = EnvState[19] & RO_WORD;
    sl_solve_camera(gid.xy, gi, word);
    float sceneD;
    if (cm_is_my_pixel(tid.xy, sceneD))
    {
        RoTexel t = ro_texel(stored);
        ro_write(tid.xy, ro_lens(tid.xy, sceneD, ro_shade(tid.xy, sceneD, t, ro_number() - 1u, 0.0)));
    }
}
