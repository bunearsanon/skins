// Hair and hat.
#include "fnuzi.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float3 stored = fu_texel(tid.xy); // read first: D3DCompile can draw black otherwise
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    fu_draw(tid.xy, sceneD, stored, smoothstep(0.03, 0.10, stored.b - stored.g), 0.0);
}
