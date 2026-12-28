// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef METALHEAD_SETTINGS
#define METALHEAD_SETTINGS

// Overall brightness, 1 = as in the recording of Fortnite's lobby. Matched in the offline preview; the game's own exposure is
// still to be judged.
static const float METALHEAD_BRIGHTNESS = 1.0;

// Lobby light of Fortnite: bright line along the outline, highlights, sheen. 0 leaves flat colours.
static const float METALHEAD_LIGHT = 1.0;

// Soft light edge of fur and shirt (Fortnite's cloth fuzz).
static const float METALHEAD_FUZZ = 1.0;

// Sunglasses: how much the orange film shows when the lenses are seen from the side.
static const float METALHEAD_FILM = 1.0;

#endif
