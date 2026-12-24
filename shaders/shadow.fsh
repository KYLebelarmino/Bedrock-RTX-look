#version 430 compatibility
#define VOXEL_ACCESS
#include "/lib/common.glsl"
#include "/lib/buffers.glsl"
uniform sampler2D gtexture;
in vec2 uv;
in vec4 color;
flat in int vIndex, bIndex, isTop, isWater;
flat in uint vType, vUv, vTint;
/* RENDERTARGETS: 0 */
void main() {
    if (vIndex >= 0) {
        uint now = frameStamp();
        voxels[vIndex].type = vType;
        if (isTop == 1) { voxels[vIndex].uvTop = vUv; voxels[vIndex].tintTop = vTint; }
        else { voxels[vIndex].uvSide = vUv; voxels[vIndex].tintSide = vTint; }
        voxels[vIndex].stamp = now;
        bricks[bIndex] = now;
    }
    vec4 c = texture(gtexture, uv) * vec4(color.rgb, 1.0);
    if (isWater == 1) { gl_FragData[0] = vec4(1, 1, 1, 0.0); return; }
    if (c.a < 0.1) discard;
    gl_FragData[0] = vec4(c.a > 0.99 ? vec3(1.0) : mix(vec3(1.0), c.rgb, sqrt(c.a)) * (1.0 - c.a * 0.3), 1.0);
}
