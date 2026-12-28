// Colours of Fortnite's Character_SproutKeep_Farm, linear, as her style channels hold them. The order is that of the menu.
#ifndef ROSIE_COLOURS
#define ROSIE_COLOURS

// "Base Primary Color" and "Base Secondary Color": each Sprite has one of each.
#define ROSIE_SPRITES 21u
static const float3 RO_SPRITE[2 * ROSIE_SPRITES] = {
    float3(1.000, 0.220, 0.571), float3(1.000, 0.220, 0.571), // Bubblegum
    float3(0.659, 0.667, 0.708), float3(0.023, 0.098, 0.335), // Nox
    float3(0.431, 0.987, 0.697), float3(0.653, 0.042, 0.018), // Stitchup
    float3(0.923, 0.339, 0.057), float3(0.260, 0.099, 0.031), // Fixem
    float3(0.947, 0.794, 0.053), float3(0.115, 0.052, 0.029), // Burdie
    float3(0.209, 0.159, 0.347), float3(0.831, 0.209, 0.347), // Zp
    float3(0.845, 0.197, 0.026), float3(0.147, 0.213, 0.063), // Pepp
    float3(0.696, 0.456, 0.263), float3(0.405, 0.154, 0.075), // Durrry
    float3(0.515, 0.413, 0.434), float3(0.178, 0.188, 0.037), // Rksh
    float3(0.134, 0.104, 0.147), float3(0.233, 0.182, 0.248), // Maddival
    float3(0.865, 0.437, 0.117), float3(0.060, 0.060, 0.096), // Sk
    float3(0.275, 0.242, 0.141), float3(0.084, 0.091, 0.050), // Cammo
    float3(0.307, 0.337, 0.405), float3(0.054, 0.044, 0.107), // Dirk
    float3(0.571, 0.672, 0.855), float3(0.356, 0.445, 0.604), // Snowbud
    float3(0.133, 0.708, 0.973), float3(0.855, 0.296, 0.638), // Fin
    float3(0.817, 0.752, 0.722), float3(0.713, 0.176, 0.122), // MG
    float3(0.796, 0.216, 0.399), float3(0.763, 0.116, 0.109), // V
    float3(0.366, 0.198, 0.708), float3(0.930, 0.768, 0.991), // Specks
    float3(0.212, 0.162, 0.485), float3(0.392, 0.292, 0.730), // Chiri
    float3(0.250, 0.407, 0.258), float3(0.095, 0.202, 0.105), // Go L
    float3(0.546, 0.413, 1.000), float3(0.546, 0.839, 0.716), // Glitch
};

// What the clothes have on in "Original", first and second colour. The tops differ by a hair in Fortnite (the vest is 0.07, the
// black of the cap 0.03); one pair serves them all.
static const float3 RO_OWN_TOP[2] = { float3(0.950, 0.950, 0.950), float3(0.060, 0.056, 0.062) };
static const float3 RO_OWN_BOTTOM[6] = {
    float3(0.082, 0.073, 0.092), float3(0.840, 0.215, 0.450), // shorts, plaid shirt (0.8, 0.24, 0.4 in the instance; turned to what the recording shows)
    float3(0.025, 0.025, 0.032), float3(0.880, 0.880, 0.900), // jeans
    float3(0.033, 0.033, 0.033), float3(0.491, 0.491, 0.491), // leggings, stripe
};

// Pairs out of Fortnite's 21 swatches for clothes, from 1 on; 0 is "Original".
#define ROSIE_PAIRS 8u
static const float3 RO_TOP[2 * ROSIE_PAIRS] = {
    float3(0.033, 0.033, 0.033), float3(0.144, 0.144, 0.144), // Black, Dark Grey
    float3(0.552, 0.125, 0.296), float3(0.723, 0.723, 0.723), // Pink, White
    float3(0.058, 0.091, 0.366), float3(0.019, 0.025, 0.060), // Royal Blue, Navy
    float3(0.116, 0.305, 0.270), float3(0.631, 0.533, 0.337), // Seafoam, Cream
    float3(0.631, 0.533, 0.337), float3(0.072, 0.034, 0.027), // Cream, Dark Brown
    float3(0.638, 0.456, 0.074), float3(0.053, 0.056, 0.086), // Yellow, Slate
    float3(0.262, 0.030, 0.023), float3(0.033, 0.033, 0.033), // Red, Black
    float3(0.352, 0.205, 0.468), float3(0.053, 0.056, 0.086), // Purple, Slate
};
static const float3 RO_BOTTOM[2 * ROSIE_PAIRS] = {
    float3(0.033, 0.033, 0.033), float3(0.491, 0.491, 0.491), // Black, Light Grey
    float3(0.723, 0.723, 0.723), float3(0.552, 0.125, 0.296), // White, Pink
    float3(0.019, 0.025, 0.060), float3(0.058, 0.091, 0.366), // Navy, Royal Blue
    float3(0.144, 0.144, 0.144), float3(0.116, 0.305, 0.270), // Dark Grey, Seafoam
    float3(0.053, 0.058, 0.026), float3(0.429, 0.258, 0.080), // Dark Olive, Ochre
    float3(0.072, 0.034, 0.027), float3(0.638, 0.456, 0.074), // Dark Brown, Yellow
    float3(0.033, 0.033, 0.033), float3(0.262, 0.030, 0.023), // Black, Red
    float3(0.053, 0.056, 0.086), float3(0.352, 0.205, 0.468), // Slate, Purple
};

#endif
