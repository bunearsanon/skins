// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef PERLICA_SETTINGS
#define PERLICA_SETTINGS

// Overall brightness and saturation, 1 as painted. Both were matched to the recording of the lobby in the offline preview;
// the game's own exposure is still to be judged.
static const float PERLICA_BRIGHTNESS = 1.0;
static const float PERLICA_SATURATION = 1.0;

// How close white comes to the brightest the screen can show. Skin and the white coat start to glow when it is too high.
static const float PERLICA_WHITE = 0.92;

// How deep her painted shade is: 1 as in Fortnite, 0 no shade at all.
static const float PERLICA_SHADE = 1.0;

// Width of the drawn outline, 1 as in Fortnite, 0 off.
static const float PERLICA_OUTLINE = 1.0;

// Highlights on hair, metal and leather.
static const float PERLICA_SHINE = 1.0;

// How dark the tights get towards their edges, 1 as in Fortnite, 0 one colour all over.
static const float PERLICA_TIGHTS = 1.0;

// Brightness of the eyes, 1 as painted.
static const float PERLICA_EYES = 0.90;

// Brightness of the yellow marks on the shoulder gear.
static const float PERLICA_GLOW = 1.6;

#endif
