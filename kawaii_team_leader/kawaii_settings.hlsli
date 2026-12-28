// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef KAWAII_SETTINGS
#define KAWAII_SETTINGS

// Overall brightness and saturation, 1 as painted. Matched to Epic's recording in the offline preview; the game's own
// exposure is still to be judged.
static const float KAWAII_BRIGHTNESS = 1.0;
static const float KAWAII_SATURATION = 1.0;

// How close white comes to the brightest the screen can show.
static const float KAWAII_WHITE = 0.97;

// How deep the painted shade is: 1 as in Fortnite, 0 no shade at all.
static const float KAWAII_SHADE = 1.0;

// Width of the drawn outline, 1 as in Fortnite, 0 off. Never thinner than a pixel.
static const float KAWAII_OUTLINE = 1.0;

// Highlight on the hair, buckles, and the two-coloured light along the edges.
static const float KAWAII_GLOSS = 1.0;
static const float KAWAII_RIM = 1.0;

// Glowing trim of the Dark style, 1 = twice as bright as its paint.
static const float KAWAII_GLOW = 0.6;

// Dots and hatching of the Super Level look, 0 off.
static const float KAWAII_COMIC = 1.0;

#endif
