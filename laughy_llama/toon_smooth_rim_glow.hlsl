// toon_smooth_rim.hlsl, and bright, strongly coloured parts light themselves. The built-in emission goes by brightness
// alone, which would light up a white face along with the coloured eyes.
// `matcap_tint` carries (lowest saturation, lowest brightness, intensity) of the parts that glow, in linear albedo.
// Copy toon_smooth_rim.hlsl and smooth_light.hlsli into the pack too.
#define TOON_GLOW
#include "toon_smooth_rim.hlsl"
