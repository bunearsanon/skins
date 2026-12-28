// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef ALASTOR_SETTINGS
#define ALASTOR_SETTINGS

// Overall brightness and saturation, 1 as painted. Matched to a recording of the lobby in the offline preview; the game's own
// exposure is still to be judged.
static const float ALASTOR_BRIGHTNESS = 1.0;
static const float ALASTOR_SATURATION = 1.04;

// How close white comes to the brightest the screen can show. The white of the lapels starts to glow when it is too high.
static const float ALASTOR_WHITE = 0.94;

// How deep the painted shade is: 1 as in Fortnite, 0 no shade at all.
static const float ALASTOR_SHADE = 1.0;

// Width of the drawn outline, 1 as in Fortnite, 0 off. Never thinner than a pixel.
static const float ALASTOR_OUTLINE = 1.0;

// Demon Form: the green light along the edges. The green that creeps up from hands, hair and hems is painted in the textures.
static const float ALASTOR_RIM = 1.0;

#endif
