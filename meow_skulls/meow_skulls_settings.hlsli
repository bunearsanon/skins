// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef MEOW_SKULLS_SETTINGS
#define MEOW_SKULLS_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Matched to recordings of the
// lobby in the offline preview, the game's own exposure is still to be judged.
static const float MEOW_BRIGHTNESS = 1.6;
static const float MEOW_SATURATION = 1.0;

// Lobby light of Fortnite: line along the outline, highlights, reflections. 0 leaves flat colours.
static const float MEOW_LIGHT = 1.0;

// Eyes. Super Levels: triangle wires, glow along the edges, glow of the shirt's print.
static const float MEOW_EYES = 1.0;
static const float MEOW_WIRES = 1.0;
static const float MEOW_EDGES = 1.0;
static const float MEOW_PRINT = 1.0;

// Speed of the drifting colours, 0 stops them.
static const float MEOW_SPEED = 1.0;

#endif
