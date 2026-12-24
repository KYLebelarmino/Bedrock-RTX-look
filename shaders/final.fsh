#version 430 compatibility
#include "/lib/common.glsl"
uniform sampler2D colortex11, lutTex;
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
vec3 aces(vec3 x) { return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0); }
vec3 kelvin(float k) {
    float t = k / 100.0;
    float r = t <= 66.0 ? 1.0 : 1.292936 * pow(t - 60.0, -0.133205);
    float g = t <= 66.0 ? 0.390082 * log(t) - 0.631841 : 1.129891 * pow(t - 60.0, -0.075515);
    float b = t >= 66.0 ? 1.0 : 0.543207 * log(t - 10.0) - 1.196254;
    return clamp(vec3(r, g, b), 0.0, 1.0);
}
vec3 applyLut(vec3 c) {
    float b = c.b * 15.0, s0 = floor(b), s1 = min(s0 + 1.0, 15.0);
    vec2 rg = (c.rg * 15.0 + 0.5) / vec2(256.0, 16.0);
    return mix(texture(lutTex, rg + vec2(s0 / 16.0, 0)).rgb, texture(lutTex, rg + vec2(s1 / 16.0, 0)).rgb, b - s0);
}
void main() {
    float avg = texelFetch(colortex11, ivec2(0), 0).a;
    // Partial adaptation, so night and caves stay darker than noon.
    float exposure = clamp(0.20 / pow(max(avg, 1e-4), 0.75), 0.15, 8.0) * exp2(EXPOSURE_COMP);
    vec3 c = texture(colortex11, texcoord).rgb * exposure;
    c *= kelvin(6500.0) / kelvin(float(WHITE_BALANCE));
    c = pow(aces(c), vec3(1.0 / 2.2));
    c = clamp(mix(vec3(luma(c)), c, SATURATION), 0.0, 1.0);
    c = mix(c, applyLut(c), LUT_STRENGTH);
    float dither = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    gl_FragColor = vec4(c + (dither - 0.5) / 255.0, 1.0);
}
