// A grain hidden in the chest: worn with a menu entry, it writes the entry's number for the other pieces. A material runs over
// the whole picture as long as its mesh is drawn, seen or not. `rim_power` is the number plus 1.
#include "rosie.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    if (gid.x == 0u && gid.y == 0u && gi == 0u)
    {
        uint mask = ((1u << RO_SWITCH_BITS) - 1u) << RO_SWITCH_AT;
        EnvState[19] = (EnvState[19] & RO_WORD & ~mask) | (((ro_number() - 1u) << RO_SWITCH_AT) & mask);
    }
}
