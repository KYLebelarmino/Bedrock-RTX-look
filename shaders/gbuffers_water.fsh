#version 430 compatibility
#include "/lib/common.glsl"
uniform sampler2D gtexture;
in vec2 uv, lm;
in vec4 color;
in vec3 scenePos;
in mat3 tbn;
flat in int blockId;
uniform sampler2D waterTex;
vec3 waterNormal(vec2 p) {
    float t = frameTimeCounter;
    vec2 a = texture(waterTex, p / 9.0 + t * vec2(0.020, 0.012)).xy * 2.0 - 1.0;
    vec2 b = texture(waterTex, p / 4.0 - t * vec2(0.015, 0.028)).xy * 2.0 - 1.0;
    vec2 n = (a + b) * WAVE_STRENGTH;
    return normalize(vec3(n.x, 1.0, n.y));
}
/* RENDERTARGETS: 3,4 */
void main() {
    vec3 ng = tbn[2] * (gl_FrontFacing ? 1.0 : -1.0);
    vec4 tex = texture(gtexture, uv) * color;
    vec3 n = ng;
    float kind = 0.5;
    if (blockId == 1) {
        kind = 1.0;
        if (abs(ng.y) > 0.9) {
            vec2 p = (scenePos + cameraPosition).xz;
            n = waterNormal(p);
            n.y *= sign(ng.y);
        }
    } else if (tex.a < 0.01) discard;
    gl_FragData[0] = vec4(octEncode(n), kind, lm.y);
    gl_FragData[1] = blockId == 1 ? vec4(color.rgb, 1.0) : tex;
}
