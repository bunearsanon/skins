// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef SPICE_SETTINGS
#define SPICE_SETTINGS

// Overall brightness, 1 = as in recordings of Fortnite's lobby. Matched in the offline preview; the game's own exposure is
// still to be judged.
static const float SPICE_BRIGHTNESS = 1.0;

// Lobby light of Fortnite: bright edge on the left, highlights, sheen. 0 leaves flat colours.
static const float SPICE_LIGHT = 1.0;

// Gold sequins: contrast between them (0 = plain gold), and the bands of sparkle that travel over them.
static const float SPICE_SEQUINS = 1.0;
static const float SPICE_SPARKLE = 1.0;

// Eyes and mouth: brightness, and how much they swell and fade (0 = steady; Fortnite's period is 5 seconds).
static const float SPICE_GLOW = 1.0;
static const float SPICE_PULSE = 1.0;

#endif
