#include "/lib/common.glsl"
in vec4 mc_Entity;
in vec4 at_tangent;
in vec2 mc_midTexCoord;
out vec2 uv, lm;
out vec4 color;
out vec3 scenePos;
out mat3 tbn;
flat out int blockId;
flat out vec2 midUv, halfUv;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy * 1.0667 - 0.0333, 0.0, 1.0);
    color = gl_Color;
    blockId = int(mc_Entity.x) - 10000;
    midUv = (gl_TextureMatrix[0] * vec4(mc_midTexCoord, 0, 1)).xy;
    halfUv = abs(uv - midUv);
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    mat3 toWorld = mat3(gbufferModelViewInverse);
    vec3 n = normalize(toWorld * (gl_NormalMatrix * gl_Normal));
    vec3 t = toWorld * (gl_NormalMatrix * at_tangent.xyz);
    t = dot(t, t) > 0.0 ? normalize(t) : vec3(1, 0, 0);
    tbn = mat3(t, normalize(cross(t, n)) * (at_tangent.w < 0.0 ? -1.0 : 1.0), n);
    scenePos = (gbufferModelViewInverse * view).xyz;
    gl_Position = gl_ProjectionMatrix * view;
    gl_Position.xy += taaJitter() * 2.0 / viewSize() * gl_Position.w;
}
