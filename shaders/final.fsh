#version 430 compatibility
#include "/lib/common.glsl"
uniform sampler2D colortex11;
in vec2 texcoord;
const bool colortex8Clear = false;
const bool colortex9Clear = false;
const bool colortex11Clear = false;
/*
const int colortex0Format = RGBA8;
const int colortex1Format = RGBA16;
const int colortex2Format = RGBA8;
const int colortex3Format = RGBA16;
const int colortex4Format = RGBA8;
const int colortex5Format = RG16;
const int colortex7Format = RGBA16F;
const int colortex8Format = RGBA16F;
const int colortex9Format = RGBA16F;
const int colortex10Format = RGBA16F;
const int colortex11Format = RGBA16F;
*/
// ACES fit (Stephen Hill).
vec3 aces(vec3 c) {
    const mat3 i = mat3(0.59719, 0.07600, 0.02840, 0.35458, 0.90834, 0.13383, 0.04823, 0.01566, 0.83777);
    const mat3 o = mat3(1.60475, -0.10208, -0.00327, -0.53108, 1.10813, -0.07276, -0.07367, -0.00605, 1.07602);
    vec3 v = i * c;
    v = (v * (v + 0.0245786) - 0.000090537) / (v * (0.983729 * v + 0.4329510) + 0.238081);
    return clamp(o * v, 0.0, 1.0);
}
vec3 kelvin(float k) {
    float t = k / 100.0;
    float r = t <= 66.0 ? 1.0 : 1.292936 * pow(t - 60.0, -0.133205);
    float g = t <= 66.0 ? 0.390082 * log(t) - 0.631841 : 1.129891 * pow(t - 60.0, -0.075515);
    float b = t >= 66.0 ? 1.0 : 0.543207 * log(t - 10.0) - 1.196254;
    return clamp(vec3(r, g, b), 0.0, 1.0);
}
void main() {
    float avg = texelFetch(colortex11, ivec2(0), 0).a;
    float exposure = clamp(0.28 / pow(max(avg, 1e-4), 0.75), 0.2, 7.0) * exp2(EXPOSURE_COMP);
    vec3 c = texture(colortex11, texcoord).rgb * exposure;
    c *= kelvin(6500.0) / kelvin(float(WHITE_BALANCE));
    c = pow(aces(c), vec3(1.0 / 2.2));
    c = clamp(mix(vec3(luma(c)), c, SATURATION), 0.0, 1.0);
    float dither = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    gl_FragColor = vec4(c + (dither - 0.5) / 255.0, 1.0);
}
