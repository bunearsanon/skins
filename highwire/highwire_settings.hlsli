// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef HIGHWIRE_SETTINGS
#define HIGHWIRE_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Brightness and
// saturation make up for the tone curve after this pass; matched to recordings of the lobby in the offline preview,
// the game's own exposure is still to be judged.
static const float HIGHWIRE_BRIGHTNESS = 1.6;
static const float HIGHWIRE_SATURATION = 1.1;

// Lobby light of Fortnite: white line along the outline, highlights, reflections. 0 leaves flat colours.
static const float HIGHWIRE_LIGHT = 1.0;

// Teeth and ears; ice pads and claws; wires, bands and edges of the Super Levels.
static const float HIGHWIRE_GLOW = 1.0;
static const float HIGHWIRE_ICE = 1.0;
static const float HIGHWIRE_WIRES = 1.0;

// Speed of the moving wires and bands, 0 stops them. Distance of the scan lines in cm.
static const float HIGHWIRE_SPEED = 1.0;
static const float HIGHWIRE_SCANLINES = 1.25;

#endif
