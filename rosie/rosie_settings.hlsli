// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef ROSIE_SETTINGS
#define ROSIE_SETTINGS

// Overall brightness, 1 as matched to Epic's recording in the offline preview; the game's own exposure is still to be judged.
static const float ROSIE_BRIGHTNESS = 1.0;

// The jelly: brightness, saturation, and how strong its wet highlights are.
static const float ROSIE_JELLY = 1.18;
static const float ROSIE_JELLY_SATURATION = 1.27;
static const float ROSIE_WET = 1.0;

// How dark the inside of her mouth is: 0 nearly like her skin, 1 black.
static const float ROSIE_MOUTH = 0.65;

// Light, saturation and sheen of the clothes.
static const float ROSIE_CLOTH = 1.0;
static const float ROSIE_CLOTH_SATURATION = 1.35;
static const float ROSIE_SHEEN = 1.0;

// Light from behind along the outline of the clothes; skin, hair and glasses have none of it. 0 for none, 1 is a little more than
// the strongest places of Epic's recording.
static const float ROSIE_RIM = 1.0;

// The film of the lenses over what is behind them, 0 for a frame without glass.
static const float ROSIE_LENS = 1.0;

// Strength of the Slurp Glow entries of the Mix page (Fortnite's "Reactivity").
static const float ROSIE_GLOW = 1.0;

#endif
