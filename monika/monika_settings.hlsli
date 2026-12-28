// Everything meant to be tuned by hand. VODKA watches this file: save it and the running game takes it over.
#ifndef MONIKA_SETTINGS
#define MONIKA_SETTINGS

// Overall brightness and saturation, 1 as painted. Both were matched to a recording of the lobby in the offline preview;
// the game's own exposure is still to be judged.
static const float MONIKA_BRIGHTNESS = 1.0;
static const float MONIKA_SATURATION = 1.1;

// How close white comes to the brightest the screen can show. Higher makes light paints brighter and leaves the dark
// ones alone; bow and collar start to glow when it is too high.
static const float MONIKA_WHITE = 0.86;

// How deep her painted shade is: 1 as in Fortnite, 0 no shade at all.
static const float MONIKA_SHADE = 1.0;

// Width of the drawn outline, 1 as in Fortnite, 0 off. Never thinner than a pixel.
static const float MONIKA_OUTLINE = 1.0;

// The highlights: hair, gold buttons, the bronze sheen of the stockings, shoes.
static const float MONIKA_SHINE = 1.0;

#endif
