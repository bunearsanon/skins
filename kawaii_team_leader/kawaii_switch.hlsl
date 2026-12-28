// A grain hidden in the chest: worn with a menu entry, it writes the entry's number for the other pieces. A material runs
// over the whole picture as long as its mesh is drawn, seen or not. `rim_power`: 1-3 Cel, Outlined Gradient, Gradient;
// 11 Super Level off, 12 on.
#include "kawaii.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    if (gid.x == 0u && gid.y == 0u && gi == 0u)
    {
        uint number = kt_palette(), word = EnvState[19] & 31u;
        EnvState[19] = number > 10u ? (word & ~16u) | ((number - 11u) << 4u) : (word & ~12u) | ((number - 1u) << 2u);
    }
}
