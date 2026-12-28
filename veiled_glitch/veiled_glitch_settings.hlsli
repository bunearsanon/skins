// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef VEILED_GLITCH_SETTINGS
#define VEILED_GLITCH_SETTINGS

// Way the glow travels over the painted grid: +1 up the body (as in Fortnite), -1 down.
static const float VG_SCROLL_UP = 1.0;

// Overall brightness; at 1 an emissive value of 1 is as bright as a white surface in the current scene. 1.4 gives the
// brightness of a recording of the lobby in the offline preview; the game's own exposure is still to be judged.
static const float VG_BRIGHTNESS = 1.4;

// White line along the outline and highlights, as in Fortnite's lobby: 0 leaves only the glow.
static const float VG_LIGHT = 1.0;

// Flickering red and blue strips on the body (the always-on part of the particles): 0 switches them off.
static const float VG_STRIPS = 1.0;

#endif
