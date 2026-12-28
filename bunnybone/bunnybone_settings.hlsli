// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef BUNNYBONE_SETTINGS
#define BUNNYBONE_SETTINGS

// Overall brightness, 1 = as in the recording of Fortnite's lobby. Matched in the offline preview; the game's own exposure is
// still to be judged.
static const float BUNNYBONE_BRIGHTNESS = 1.0;

// Lobby light of Fortnite: bright line along the outline, highlights, shadow side. 0 leaves flat colours.
static const float BUNNYBONE_LIGHT = 1.0;

// Soft light edge of bandages and knitwear (1 = Fortnite's cloth fuzz).
static const float BUNNYBONE_FUZZ = 1.0;

// Light of the bones on the dress, the soles, the pumpkin's leaves, and the eye.
static const float BUNNYBONE_GLOW = 1.0;

// How fast the smoke on her body changes. 1 is there and back in eight seconds, 0 stands still.
static const float BUNNYBONE_SMOKE = 1.0;

#endif
