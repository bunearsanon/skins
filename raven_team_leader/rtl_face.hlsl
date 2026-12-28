// The black inside of the hood, and the eyes and mouths that glow in it. The same for both styles.
#include "raven_team_leader.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float3 stored = rl_stored(tid.xy);
    float3 colour = rl_colour(stored, RL_PLAIN, 1.0);
    float glow = smoothstep(0.35, 0.60, rl_top(stored));
    float white = smoothstep(0.35, 0.9, colour.g);
    // White faces, magenta bevels: 0.62 / 0.02 / 0.62 as painted, with a little of the bloom around them.
    float3 light = lerp(float3(1.25, 0.24, 1.10), float3(1.9, 1.75, 1.9), white) * RTL_FACE;
    float3 c = lerp(colour * 0.12, light, glow);
    cm_mark_glow(tid.xy, glow);
    rl_write(tid.xy, c, true);
}
