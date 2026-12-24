#include "/lib/settings.glsl"
#define CAUSTIC_MEAN 0.083
uniform mat4 gbufferModelView, gbufferModelViewInverse, gbufferProjection, gbufferProjectionInverse;
uniform mat4 gbufferPreviousModelView, gbufferPreviousProjection;
uniform mat4 shadowModelView, shadowProjection, shadowModelViewInverse;
uniform vec3 cameraPosition, previousCameraPosition, cameraPositionFract;
uniform ivec3 cameraPositionInt;
uniform vec3 sunPosition, shadowLightPosition, skyColor, fogColor;
uniform float viewWidth, viewHeight, rainStrength, frameTime, frameTimeCounter, far, near;
uniform int frameCounter, isEyeInWater, worldTime;
uniform ivec2 eyeBrightnessSmooth;
uniform bool hasSkylight;
const float PI = 3.14159265;
vec2 viewSize() { return vec2(viewWidth, viewHeight); }
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3 toLinear(vec3 c) { return pow(max(c, 0.0), vec3(2.2)); }
vec3 sunDir() { return normalize(mat3(gbufferModelViewInverse) * sunPosition); }
vec3 lightDir() { return normalize(mat3(gbufferModelViewInverse) * shadowLightPosition); }
vec2 octEncode(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 e = n.z >= 0.0 ? n.xy : (1.0 - abs(n.yx)) * mix(vec2(-1), vec2(1), greaterThanEqual(n.xy, vec2(0)));
    return e * 0.5 + 0.5;
}
vec3 octDecode(vec2 e) {
    e = e * 2.0 - 1.0;
    vec3 n = vec3(e, 1.0 - abs(e.x) - abs(e.y));
    if (n.z < 0.0) n.xy = (1.0 - abs(n.yx)) * mix(vec2(-1), vec2(1), greaterThanEqual(n.xy, vec2(0)));
    return normalize(n);
}
float halton(int i, int b) { float f = 1.0, r = 0.0; while (i > 0) { f /= float(b); r += f * float(i % b); i /= b; } return r; }
vec2 taaJitter() { int i = frameCounter % 8 + 1; return vec2(halton(i, 2), halton(i, 3)) - 0.5; }
// Returns camera-relative world ("scene") position from screen uv and depth.
vec3 scenePosition(vec2 uv, float depth) {
    vec2 j = taaJitter() / viewSize();
    vec4 v = gbufferProjectionInverse * vec4(vec3(uv - j, depth) * 2.0 - 1.0, 1.0);
    return (gbufferModelViewInverse * vec4(v.xyz / v.w, 1.0)).xyz;
}
uint rngState;
void seedRng(vec2 p) { rngState = uint(p.x) * 1973u + uint(p.y) * 9277u + uint(frameCounter % 4096) * 26699u + 1u; }
float rand() {
    rngState = rngState * 747796405u + 2891336453u;
    uint w = ((rngState >> ((rngState >> 28u) + 4u)) ^ rngState) * 277803737u;
    return float((w >> 22u) ^ w) / 4294967295.0;
}
vec3 cosineDir(vec3 n) {
    float z = rand() * 2.0 - 1.0, a = rand() * 2.0 * PI;
    return normalize(n + vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(a), sin(a)), z) * 0.999);
}
float ggxD(float nh, float a) { float a2 = a * a; float d = nh * nh * (a2 - 1.0) + 1.0; return a2 / (PI * d * d); }
vec3 fresnel(vec3 f0, float c) { return f0 + (1.0 - f0) * pow(clamp(1.0 - c, 0.0, 1.0), 5.0); }
