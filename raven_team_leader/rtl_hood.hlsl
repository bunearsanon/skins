// Hood and scarf (cloth with a silk edge) and the ears (fur).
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
    float gain = cuddly ? RL_GAIN_HOOD_CUDDLY : RL_GAIN_HOOD_RAVEN;
    float v = rl_top(stored);
    float ear = smoothstep(RL_CLOTH + 0.02, RL_FUR - 0.02, v);
    float level = lerp(v / RL_CLOTH, (v - RL_FUR) / (1.0 - RL_FUR), step(0.5, ear));
    float3 colour = sl_to_linear(stored / v * saturate(level) / gain);
    colour *= lerp(cuddly ? float3(0.95, 1.10, 0.74) : float3(0.95, 0.88, 0.95), 1.0, ear); // measured against the recordings
    RlView w = rl_view(tid.xy, sceneD);
    float3 fuzz = rl_fuzz(w, colour, 0.3389, 3.9897, 1.8248);
    float3 base = lerp(colour, fuzz, 0.55);
    float3 silk = cuddly ? rl_silk(w, base, 1.15, float3(0.0594, 0.0462, 0.0885), 1.9401) : rl_silk(w, base, 1.05, float3(0.0849, 0.2535, 0.3906) * 0.30, 2.2117);
    float3 c = rl_matte(w, lerp(lerp(base, silk, 0.7), base, ear), 0.25);
    c += rl_rim(w) * 0.55;
    rl_write(tid.xy, c, cuddly);
}
