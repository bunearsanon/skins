// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef DECORA_SETTINGS
#define DECORA_SETTINGS

// Overall brightness and saturation, 1 as painted. Both were matched to recordings of the lobby in the offline preview;
// the game's own exposure is still to be judged.
static const float DECORA_BRIGHTNESS = 1.0;
static const float DECORA_SATURATION = 1.0;

// How close white comes to the brightest the screen can show. Skin and white cloth start to glow when it is too high.
static const float DECORA_WHITE = 0.92;

// How deep her painted shade is: 1 as in Fortnite, 0 no shade at all.
static const float DECORA_SHADE = 1.0;

// Width of the drawn outline, 1 as in Fortnite, 0 off.
static const float DECORA_OUTLINE = 1.0;

// Highlights on hair, pins and metal, and the light edge of the white stockings.
static const float DECORA_SHINE = 1.0;

#endif
