// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef NEKO_SETTINGS
#define NEKO_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Brightness and
// saturation make up for the tone curve after this pass; matched to recordings of the lobby in the offline preview,
// the game's own exposure is still to be judged.
static const float NEKO_BRIGHTNESS = 1.6;
static const float NEKO_SATURATION = 1.2;

// Lobby light of Fortnite: white line along the outline, highlights, reflections. 0 leaves flat colours.
static const float NEKO_LIGHT = 1.0;

// Glow of the lit parts: tail, stripes, triangles, cable ears.
static const float NEKO_GLOW = 1.0;

// The LED face: brightness, seconds between two blinks of its own (0: only the plugin's, as every
// other expression), strength of the scan lines and of the glitch.
static const float NEKO_SCREEN = 1.0;
static const float NEKO_BLINK_EVERY = 0.0;
static const float NEKO_SCANLINES = 0.16;
static const float NEKO_GLITCH = 1.0;

// P.E.A.R.L: strength of the oil film, 1 as in Fortnite.
static const float NEKO_OIL = 1.0;

// O.R.I.O.N: brightness of the sky (matched to recordings in the offline preview); pace of the drifting
// nebula and of the twinkling stars, 1 as in Fortnite, 0 still.
static const float NEKO_SKY = 0.6;
static const float NEKO_DRIFT = 1.0;
static const float NEKO_TWINKLE = 1.0;

#endif
