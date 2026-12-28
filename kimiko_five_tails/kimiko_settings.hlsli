// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef KIMIKO_SETTINGS
#define KIMIKO_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Matched to a recording of
// the lobby in the offline preview, the game's own exposure is still to be judged.
static const float KIMIKO_BRIGHTNESS = 1.72;

// Lobby light of Fortnite: line along the outline, highlights, shadow side. 0 leaves flat colours.
static const float KIMIKO_LIGHT = 1.0;

// How much lighter the fur gets where it turns away (1 = Fortnite's value).
static const float KIMIKO_FUZZ = 1.0;

// The violet shine on the hair and the steel blue one on the black parts of the boots (1 = Fortnite's value).
static const float KIMIKO_FILM = 1.0;

// Depth of the colours: 1 leaves the painted ones; above it dark gets darker and colours stronger. Matched to the recording.
static const float KIMIKO_CONTRAST = 1.2;

// Strength of the colours everywhere but on the hair: 1 leaves the painted ones. Matched to the recording.
static const float KIMIKO_SATURATION = 1.15;

#endif
