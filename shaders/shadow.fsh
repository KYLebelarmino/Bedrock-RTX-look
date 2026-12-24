#version 430 compatibility
#define VOXEL_ACCESS
#include "/lib/common.glsl"
#include "/lib/buffers.glsl"
uniform sampler2D gtexture;
in vec2 uv;
in vec4 color;
flat in int voxelOn, blockId, isTop;
flat in ivec3 worldBlock;
flat in uint vType, vUv, vTint;
/* RENDERTARGETS: 0 */
void main() {
    ivec3 cell = worldBlock - cameraPositionInt;
    if (voxelOn == 1 && all(greaterThanEqual(cell, -VOXEL_SIZE / 2)) && all(lessThan(cell, VOXEL_SIZE / 2))) {
        int i = voxelIndex(worldBlock);
        voxels[i].type = vType;
        if (isTop == 1) { voxels[i].uvTop = vUv; voxels[i].tintTop = vTint; }
        else { voxels[i].uvSide = vUv; voxels[i].tintSide = vTint; }
        voxels[i].stamp = frameStamp();
        bricks[brickIndex(worldBlock)] = frameStamp();
    }
    if (blockId == 1) { gl_FragData[0] = vec4(1, 1, 1, 0); return; }
    vec4 c = texture(gtexture, uv) * vec4(color.rgb, 1.0);
    if (c.a < 0.1) discard;
    gl_FragData[0] = vec4(c.a > 0.99 ? vec3(1.0) : mix(vec3(1.0), c.rgb, sqrt(c.a)) * (1.0 - c.a * 0.3), 1.0);
}
