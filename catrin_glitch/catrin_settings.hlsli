// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef CATRIN_SETTINGS
#define CATRIN_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Matched to a recording of
// the lobby in the offline preview, the game's own exposure is still to be judged.
static const float CATRIN_BRIGHTNESS = 1.6;

// Lobby light of Fortnite: line along the outline, highlights, shadow side. 0 leaves flat colours.
static const float CATRIN_LIGHT = 1.0;

// Depth of the colours: 1 leaves the painted ones; above it dark gets darker and colours stronger.
static const float CATRIN_CONTRAST = 1.24;

// How much lighter cloth gets where it turns away (1 = Fortnite's value).
static const float CATRIN_FUZZ = 1.0;

// Style "Emissive": light of the squares, and how fast they change (1 = Fortnite's: every square is back after 10 seconds).
static const float CATRIN_GLOW = 2.0;
static const float CATRIN_SPEED = 1.0;

#endif
