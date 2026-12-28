// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef WOLFIE_SETTINGS
#define WOLFIE_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Matched to a recording of
// the lobby in the offline preview, the game's own exposure is still to be judged.
static const float WOLFIE_BRIGHTNESS = 1.6;

// Lobby light of Fortnite: line along the outline, highlights, shadow side. 0 leaves flat colours.
static const float WOLFIE_LIGHT = 1.0;

// How much lighter fur, hair and cloth get where they turn away (1 = Fortnite's value).
static const float WOLFIE_FUZZ = 1.0;

// Depth of the colours: 1 leaves the painted ones; above it dark gets darker and colours stronger. Matched to the recording.
static const float WOLFIE_CONTRAST = 1.2;

// Glasses: how much of the eyes behind them shows. 1 = Fortnite's value, 0 = opaque.
static const float WOLFIE_GLASS_CLEAR = 1.0;

#endif
