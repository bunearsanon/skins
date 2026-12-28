// The painted emissive texture: her eye (`emissive mult` 4), the inside of the heart-shaped hole and the line around it (1).
// The texture here is a picture, a quarter as bright as the light it stands for.
#define VG_PART 2
#include "veiled_glitch.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    cm_mark_glow(tid.xy, 1.0);
    vg_write(tid.xy, SavedAlbedo.Load(int3(tid.xy, 0)).rgb * (4.0 * saturate(dot(vg_view_normal(tid.xy, sceneD), cm_view_dir(tid.xy, sceneD)))));
}
