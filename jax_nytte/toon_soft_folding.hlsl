// toon_soft.hlsl for parts that a shape folds over, like Jax's ears: it repairs their normals and leaves the camera to
// toon_soft_own.hlsl, which the rest of the avatar has to use. Copy toon_soft.hlsl and smooth_light.hlsli into the pack too.
#define TS_FOLDING
#include "toon_soft.hlsl"
