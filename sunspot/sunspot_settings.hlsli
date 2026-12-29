// Everything meant to be tuned by hand. The plugin watches this file: save it and the running game takes it over.
#ifndef SUNSPOT_SETTINGS
#define SUNSPOT_SETTINGS

// Overall brightness; at 1 a white surface in full light is as bright as one in the current scene. Brightness and
// saturation make up for the tone curve after this pass; matched to recordings of the lobby in the offline preview,
// the game's own exposure is still to be judged.
static const float SUNSPOT_BRIGHTNESS = 1.6;
static const float SUNSPOT_SATURATION_SUN = 1.12;
static const float SUNSPOT_SATURATION_COLD = 1.1;

// Lobby light of Fortnite: white line along the outline, highlights, sheen. 0 leaves flat colours.
static const float SUNSPOT_LIGHT = 1.0;

// Sunspot's face, spikes and fingers; Cold Fusion's ice.
static const float SUNSPOT_GLOW = 1.0;
static const float SUNSPOT_ICE = 1.0;

// Hand fire (Sunspot) and hand frost (Cold Fusion) VFX: brightness, animation speed, and soft bloom halo.
static const float SUNSPOT_FIRE_GLOW = 1.0;
static const float SUNSPOT_FIRE_SPEED = 1.0;
static const float SUNSPOT_FIRE_HALO = 0.55;

#endif
