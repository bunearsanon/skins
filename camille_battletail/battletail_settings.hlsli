// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef BATTLETAIL_SETTINGS
#define BATTLETAIL_SETTINGS

// Overall brightness, 1 = as in the recording of Fortnite's lobby. Matched in the offline preview; the game's own exposure is
// still to be judged.
static const float BATTLETAIL_BRIGHTNESS = 1.0;

// Lobby light of Fortnite: bright line along the outline, highlights, shadow side. 0 leaves flat colours.
static const float BATTLETAIL_LIGHT = 1.0;

// Bright edge of fur, paws and pink skin where they turn away (1 = Fortnite's `Rim`, `ClothFuzz` and skin).
static const float BATTLETAIL_FUZZ = 1.0;

// Light of the red eyes.
static const float BATTLETAIL_EYES = 1.0;

#endif
