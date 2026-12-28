// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef SUGAR_SETTINGS
#define SUGAR_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Matched to recordings of
// the lobby in the offline preview, the game's own exposure is still to be judged.
static const float SUGAR_BRIGHTNESS = 1.6;

// Lobby light of Fortnite: line along the outline, highlights, sheen. 0 leaves flat colours.
static const float SUGAR_LIGHT = 1.0;

// Glitter: brightness of a flake, and how fast they come and go (1 = Fortnite's 2.5 seconds).
static const float SUGAR_GLITTER = 1.0;
static const float SUGAR_GLITTER_SPEED = 1.0;

// Eyes and mouth of the pumpkin, and how much the candle inside flickers (0 = steady). The flicker hardly shows, as in
// Fortnite, because the glow is so bright that it is close to white.
static const float SUGAR_CANDLE = 1.0;
static const float SUGAR_FLICKER = 1.0;

#endif
