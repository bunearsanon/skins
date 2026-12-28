// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef HWH_SETTINGS
#define HWH_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Brightness and
// saturation make up for the tone curve after this pass; matched to recordings of the lobby in the offline preview,
// the game's own exposure is still to be judged.
static const float HIGHWIRE_BRIGHTNESS = 1.6;
static const float HIGHWIRE_SATURATION = 1.1;

// Lobby light of Fortnite: white line along the outline, highlights, reflections. 0 leaves flat colours.
static const float HIGHWIRE_LIGHT = 1.0;

// Skin in full light; cloth of the two plain styles.
static const float HIGHWIRE_SKIN = 1.35;
static const float HIGHWIRE_CLOTH = 0.60;
static const float HIGHWIRE_CLOTH_PINK = 1.10;

// Signs in the goggles; hair of the Super Levels; wires and bands.
static const float HIGHWIRE_GLOW = 1.0;
static const float HIGHWIRE_HAIR = 1.0;
static const float HIGHWIRE_WIRES = 1.0;

// Speed of the moving wires and bands, 0 stops them. Distance of the scan lines in cm.
static const float HIGHWIRE_SPEED = 1.0;
static const float HIGHWIRE_SCANLINES = 1.25;

#endif
