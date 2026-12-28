// Style Reactive: the notes and staves around her. They shine by themselves, and their being worn tells the other pieces to glow.
// Texture: red is a phase, along a string or a note's own; green tells strings from notes.
#include "teto.hlsli"

[numthreads(8, 8, 1)]
void main(uint3 tid : SV_DispatchThreadID, uint3 gid : SV_GroupID, uint gi : SV_GroupIndex)
{
    float3 stored = max(SavedAlbedo.Load(int3(tid.xy, 0)).rgb, 0.0);
    kt_say(gid.xy, gi, 1u);
    float sceneD;
    if (!cm_is_my_pixel(tid.xy, sceneD))
    {
        return;
    }
    float phase = saturate(sl_to_stored(stored).r);
    bool strand = stored.g > 0.5;
    float3 n = normalize(sl_view_normal(tid.xy, sceneD));
    float face = saturate(dot(n, kt_view(tid.xy)));
    // A light that runs along the string; notes swell one after the other.
    float run = frac(phase - 0.35 * cm_time());
    float level = strand ? 0.30 + 0.70 * smoothstep(0.55, 1.0, run) * (1.0 - smoothstep(0.985, 1.0, run)) : 0.60 + 0.40 * kt_beat(phase);
    // ColorFromCurve of the particles: nearly white in the middle, pink towards the edge
    float3 color = lerp(float3(1.0, 0.10, 0.20), float3(1.0, 0.62, 0.68), smoothstep(0.35, 0.95, face) * level);
    cm_mark_glow(tid.xy, 1.0);
    HdrColorOut[tid.xy] = float4(color * (level * TETO_NOTES * TETO_BRIGHTNESS * cm_scene_white()), cm_hdr_in(tid.xy).a);
}
