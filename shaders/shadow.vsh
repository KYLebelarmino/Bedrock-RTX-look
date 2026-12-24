#version 430 compatibility
// No storage buffers declared here: some mobile GPUs allow none in vertex shaders.
#include "/lib/common.glsl"
#include "/lib/distort.glsl"
in vec4 mc_Entity;
in vec2 mc_midTexCoord;
in vec4 at_midBlock;
uniform int renderStage;
uniform ivec2 atlasSize;
out vec2 uv;
out vec4 color;
flat out int voxelOn, blockId, isTop;
flat out ivec3 worldBlock;
flat out uint vType, vUv, vTint;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    color = gl_Color;
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    vec3 scene = (shadowModelViewInverse * view).xyz;
    int id = int(mc_Entity.x) - 10000;
    blockId = (id < 0 || id > 255) ? 0 : id;
    bool terrain = renderStage == MC_RENDER_STAGE_TERRAIN_SOLID || renderStage == MC_RENDER_STAGE_TERRAIN_CUTOUT
        || renderStage == MC_RENDER_STAGE_TERRAIN_CUTOUT_MIPPED || renderStage == MC_RENDER_STAGE_TERRAIN_TRANSLUCENT;
    voxelOn = (terrain && blockId != 1 && blockId != 4) ? 1 : 0;
    worldBlock = ivec3(floor(scene + at_midBlock.xyz / 64.0 + cameraPositionFract)) + cameraPositionInt;
    vec3 n = normalize(mat3(shadowModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    isTop = abs(n.y) > 0.7 ? 1 : 0;
    vec2 mid = (gl_TextureMatrix[0] * vec4(mc_midTexCoord, 0, 1)).xy;
    float halfTexels = abs(uv.x - mid.x) * float(atlasSize.x);
    vType = uint(blockId) | (uint(clamp(halfTexels + 0.5, 1.0, 1024.0)) << 8u);
    vUv = packUnorm2x16(mid);
    vTint = packUnorm4x8(vec4(gl_Color.rgb, 1.0));
    gl_Position = gl_ProjectionMatrix * view;
    gl_Position.xyz = distortShadow(gl_Position.xyz);
}
