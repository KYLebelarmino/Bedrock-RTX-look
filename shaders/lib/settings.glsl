#define GI_SAMPLES 1          // [1 2 4]
#define GI_BOUNCES 2          // [1 2 3]
#define GI_STEPS 48           // [24 32 48 64 96]
#define HALF_RES_GI
#ifdef HALF_RES_GI
#define GI_SCALE 0.5
#else
#define GI_SCALE 1.0
#endif
#define REFLECTION_STEPS 80   // [32 48 80 128]
#define REFLECTION_BOUNCES 1  // [1 2]
#define ROUGH_REFLECTIONS
#define SHADOW_SAMPLES 8      // [4 8 16]
#define SUN_SIZE 1.0          // [0.25 0.5 1.0 2.0 3.0]
#define POM
#define POM_DEPTH 0.20        // [0.10 0.15 0.20 0.25]
#define CLOUDS
#define CLOUD_HEIGHT 192.0    // [96.0 128.0 192.0 256.0]
#define CLOUD_COVERAGE 0.45   // [0.30 0.45 0.60 0.75]
#define CLOUD_DENSITY 0.35    // [0.20 0.35 0.55]
#define FOG_DENSITY 1.0       // [0.0 0.5 1.0 1.5 2.0]
#define VL_STEPS 12           // [0 8 12 24]
#define EXPOSURE_COMP 0.0     // [-2.0 -1.0 -0.5 0.0 0.5 1.0 2.0]
#define SATURATION 1.05       // [0.8 0.9 1.0 1.05 1.15 1.25]
#define WHITE_BALANCE 6500    // [5000 5500 6000 6500 7000 7500]
#define WAVE_STRENGTH 0.12    // [0.04 0.08 0.12 0.20]
#define SKY_BRIGHTNESS 2.5    // [1.5 2.0 2.5 3.0 4.0]
const int shadowMapResolution = 2048;   // [1024 2048 3072 4096]
const float shadowDistance = 112.0;
const float shadowDistanceRenderMul = 1.0;
const float sunPathRotation = -35.0;
const float shadowIntervalSize = 2.0;
