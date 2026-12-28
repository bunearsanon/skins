// Upper body, and hair, hood or helmet. One of them is always on screen, so both solve the camera for all pieces. The upper
// body also says which style is worn: head and eyes have one texture for all three.
#define SL_SOLVES_CAMERA
#include "kawaii.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    // Read the texel before the camera is solved: after it, Proton's D3DCompile makes a shader that reads black.
    float3 albedo = kt_albedo(tid.xy);
    uint palette = kt_palette();
    uint word = EnvState[19] & 31u;
    if (palette >= KT_UPPER && palette < KT_UPPER + 3u)
    {
        word = (word & ~3u) | (palette - KT_UPPER);
    }
    sl_solve_camera(gid.xy, gi, word);
    float sceneD;
    if (cm_is_my_pixel(tid.xy, sceneD))
    {
        kt_piece(tid.xy, sceneD, albedo, palette);
    }
}
