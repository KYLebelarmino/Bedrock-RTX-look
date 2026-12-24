#version 430 compatibility
#include "/lib/common.glsl"
uniform sampler2D gtexture;
in vec2 uv, lm;
in vec4 color;
in vec3 scenePos;
in mat3 tbn;
flat in int blockId;
float waveHeight(vec2 p) {
    float t = frameTimeCounter;
    return 0.030 * sin(dot(p, vec2(0.9, 0.4)) * 1.7 + t * 1.4) + 0.018 * sin(dot(p, vec2(-0.5, 0.8)) * 3.1 + t * 2.1)
         + 0.008 * sin(dot(p, vec2(0.2, -1.0)) * 6.3 + t * 3.0);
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
            float h = waveHeight(p);
            n = normalize(vec3(h - waveHeight(p + vec2(0.1, 0)), 0.1, h - waveHeight(p + vec2(0, 0.1))));
            n.y *= sign(ng.y);
        }
    } else if (tex.a < 0.01) discard;
    gl_FragData[0] = vec4(octEncode(n), kind, lm.y);
    gl_FragData[1] = blockId == 1 ? vec4(color.rgb, 1.0) : tex;
}
