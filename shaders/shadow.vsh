#version 430 compatibility
#define VOXEL_ACCESS
#include "/lib/common.glsl"
#include "/lib/buffers.glsl"
#include "/lib/shadow.glsl"
in vec4 mc_Entity;
in vec2 mc_midTexCoord;
in vec4 at_midBlock;
uniform int renderStage;
uniform ivec2 atlasSize;
out vec2 uv;
out vec4 color;
flat out int vIndex, bIndex, isTop, isWater;
flat out uint vType, vUv, vTint;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    color = gl_Color;
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    vec3 scene = (shadowModelViewInverse * view).xyz;
    int id = int(mc_Entity.x) - 10000;
    if (id < 0 || id > 255) id = 0;
    isWater = id == 1 ? 1 : 0;
    vIndex = -1; bIndex = 0; isTop = 0; vType = 0u; vUv = 0u; vTint = 0u;
    bool terrain = renderStage == MC_RENDER_STAGE_TERRAIN_SOLID || renderStage == MC_RENDER_STAGE_TERRAIN_CUTOUT
        || renderStage == MC_RENDER_STAGE_TERRAIN_CUTOUT_MIPPED || renderStage == MC_RENDER_STAGE_TERRAIN_TRANSLUCENT;
    if (terrain && id != 1 && id != 4) {
        vec3 rel = floor(scene + at_midBlock.xyz / 64.0 + cameraPositionFract);
        ivec3 cell = ivec3(rel);
        if (all(greaterThanEqual(cell, -VOXEL_SIZE / 2)) && all(lessThan(cell, VOXEL_SIZE / 2))) {
            ivec3 world = cell + cameraPositionInt;
            vIndex = voxelIndex(world);
            bIndex = brickIndex(world);
            vec3 n = normalize(mat3(shadowModelViewInverse) * (gl_NormalMatrix * gl_Normal));
            isTop = abs(n.y) > 0.7 ? 1 : 0;
            vec2 mid = (gl_TextureMatrix[0] * vec4(mc_midTexCoord, 0, 1)).xy;
            float halfTexels = abs(uv.x - mid.x) * float(atlasSize.x);
            vType = uint(id) | (uint(clamp(halfTexels + 0.5, 1.0, 1024.0)) << 8u);
            vUv = packUnorm2x16(mid);
            vTint = packUnorm4x8(vec4(gl_Color.rgb, 1.0));
        }
    }
    gl_Position = gl_ProjectionMatrix * view;
    gl_Position.xyz = distortShadow(gl_Position.xyz);
}
