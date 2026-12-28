// The beanie: Fortnite gives it more fuzz than the shirt. From above it hides most of the figure, so it solves the camera.
#define SL_SOLVES_CAMERA
#include "meow_skulls.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    uint style = ms_style();
    sl_solve_camera(group.xy, thread, EnvState[19]);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    // One step at a time: with such calls nested in one expression D3DCompile (as run by Proton) wrote black.
    float3 stored = ms_stored(tid.xy);
    MsView w = ms_view(tid.xy, sceneD);
    float3 c = 0.0;
    if (style < 3u)
    {
        // Tint 0.3628, exponent 6, blend 1, intensity 0.6
        float3 knit = ms_fuzz(w, sl_to_linear(stored) * 0.3628, 6.0, 1.0, 0.9);
        c = ms_bright((ms_matte(w, knit) + float3(0.011, 0.012, 0.016) * ((0.5 + w.studio) * MEOW_LIGHT) + w.edge * 0.10) * MS_EXPOSURE);
    }
    else
    {
        c = ms_levels(tid.xy, w, stored, style);
    }
    ms_write(tid.xy, c);
}
