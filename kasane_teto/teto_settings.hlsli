// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef TETO_SETTINGS
#define TETO_SETTINGS

// Overall brightness and saturation, 1 as painted. Both were matched to the recording of the lobby in the offline preview;
// the game's own exposure is still to be judged.
static const float TETO_BRIGHTNESS = 1.0;
static const float TETO_SATURATION = 1.0;

// How close white comes to the brightest the screen can show. Skin starts to glow when it is too high.
static const float TETO_WHITE = 0.92;

// How deep her painted shade is: 1 as in Fortnite, 0 no shade at all.
static const float TETO_SHADE = 1.0;

// Width of the drawn outline, 1 as in Fortnite, 0 off.
static const float TETO_OUTLINE = 1.0;

// Highlights on hair and boots.
static const float TETO_SHINE = 1.0;

// Style Reactive: how much hair and pink trims light up on the beat, how much stays between beats (0..1), beats per second,
// and how bright notes and staves are.
static const float TETO_GLOW = 1.0;
static const float TETO_GLOW_REST = 0.18;
static const float TETO_BEAT = 0.75;
static const float TETO_NOTES = 2.2;

#endif
