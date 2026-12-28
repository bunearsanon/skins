// Fur, straps and the heart. Always worn, so it solves the camera.
#define SL_SOLVES_CAMERA
#include "raven_team_leader.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 group : SV_GroupID, uint thread : SV_GroupIndex)
{
    bool cuddly = rl_cuddly();
    sl_solve_camera(group.xy, thread, cuddly ? 2u : 1u);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    // One step at a time: with such calls nested in one expression D3DCompile (as run by Proton) wrote black.
    float3 stored = rl_stored(tid.xy);
    float gain = cuddly ? RL_GAIN_BODY_CUDDLY : RL_GAIN_BODY_RAVEN;
    float3 colour = rl_colour(stored, RL_PLAIN, gain);
    colour *= cuddly ? 1.0 : float3(0.97, 0.94, 1.12); // measured against the recordings
    RlView w = rl_view(tid.xy, sceneD);
    float most = rl_top(colour), vivid = rl_vivid(colour);
    // Straps are brown in one style (all fur leans to blue) and nearly black in the other (all fur is bright).
    float strap = cuddly ? (1.0 - smoothstep(0.05, 0.12, most)) * (1.0 - smoothstep(0.35, 0.6, vivid)) : smoothstep(0.08, 0.32, (colour.r - colour.b) / most);
    float3 fur = cuddly ? rl_fuzz(w, colour, 0.5672, 2.8649, 0.5047) : rl_fuzz(w, colour, 0.3328, 1.0746, 1.3569);
    float3 c = rl_matte(w, lerp(lerp(colour, fur, cuddly ? 0.70 : 0.85), colour, strap), 0.15 + 0.7 * strap);
    if (cuddly)
    {
        // The purple cloth under the armour is silk.
        float purple = smoothstep(0.75, 0.95, colour.b / max(colour.r, 1e-3)) * smoothstep(0.5, 0.75, vivid);
        float3 silk = rl_silk(w, colour, 2.0, float3(0.2558, 0.1967, 0.2917), 0.9655);
        float3 shiny = rl_matte(w, silk, 0.8);
        c = lerp(c, shiny, purple);
    }
    c += rl_rim(w) * 0.55;
    float glow = rl_glow(stored);
    c = rl_lit(w, c, colour, glow);
    cm_mark_glow(tid.xy, smoothstep(0.0, 0.3, glow));
    rl_write(tid.xy, c, cuddly);
}
