// Reactivity off: a grain hidden in the chest. A material runs over the whole picture as long as its mesh is drawn, seen or not.
#include "teto.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    kt_say(gid.xy, gi, 0u);
}
