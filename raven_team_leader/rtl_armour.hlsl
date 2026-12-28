// Steel of arms and legs, claws and buckles, with the straps around it.
#include "raven_team_leader.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    bool cuddly = rl_cuddly();
    float3 stored = rl_stored(tid.xy);
    float gain = cuddly ? RL_GAIN_ARMOUR_CUDDLY : RL_GAIN_ARMOUR_RAVEN;
    float3 colour = rl_colour(stored, RL_PLAIN, gain);
    RlView w = rl_view(tid.xy, sceneD);
    float most = rl_top(colour);
    float strap = cuddly ? 1.0 - smoothstep(0.03, 0.08, most) : smoothstep(0.16, 0.42, (colour.r - colour.b) / most);
    float3 steel = rl_metal(w, colour, cuddly ? 0.35 : 1.0);
    float3 leather = rl_matte(w, colour, 0.8);
    float3 c = lerp(steel, leather, strap) + rl_rim(w) * 0.7;
    float glow = rl_glow(stored);
    c = rl_lit(w, c, colour, glow);
    cm_mark_glow(tid.xy, smoothstep(0.0, 0.3, glow));
    rl_write(tid.xy, c, cuddly);
}
