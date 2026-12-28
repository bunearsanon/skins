// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef IRONMOUSE_SETTINGS
#define IRONMOUSE_SETTINGS

// Overall brightness and saturation, 1 as painted. Both were matched to a recording of the lobby in the offline preview;
// the game's own exposure is still to be judged.
static const float IRONMOUSE_BRIGHTNESS = 1.0;
static const float IRONMOUSE_SATURATION = 1.0;

// How close white comes to the brightest the screen can show. Skin and frills start to glow when it is too high.
static const float IRONMOUSE_WHITE = 0.92;

// How deep her painted shade is: 1 as in Fortnite, 0 no shade at all.
static const float IRONMOUSE_SHADE = 1.0;

// Width of the drawn outline, 1 as in Fortnite, 0 off.
static const float IRONMOUSE_OUTLINE = 1.0;

// Highlights on hair, shoes and metal.
static const float IRONMOUSE_SHINE = 1.0;

#endif
