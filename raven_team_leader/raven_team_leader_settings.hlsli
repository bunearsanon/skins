// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef RAVEN_TEAM_LEADER_SETTINGS
#define RAVEN_TEAM_LEADER_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Brightness and
// saturation make up for the tone curve after this pass; matched to recordings of the lobby in the offline preview,
// the game's own exposure is still to be judged.
static const float RTL_BRIGHTNESS = 1.6;
static const float RTL_SATURATION_RAVEN = 1.35;
static const float RTL_SATURATION_CUDDLY = 1.3;

// Lobby light of Fortnite: white line along the outline, highlights, reflections. 0 leaves flat colours.
static const float RTL_LIGHT = 1.0;

// Glow of the heart, the claws' slits, and of eyes and mouth.
static const float RTL_GLOW = 1.0;
static const float RTL_FACE = 1.0;

#endif
