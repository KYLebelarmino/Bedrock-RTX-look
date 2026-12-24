#version 430 compatibility
#define VOXEL_ACCESS readonly
#include "/lib/common.glsl"
#include "/lib/buffers.glsl"
#include "/lib/sky.glsl"
#include "/lib/clouds.glsl"
#include "/lib/shadow.glsl"
#include "/lib/trace.glsl"
uniform sampler2D depthtex0, colortex1, colortex2, colortex5;
in vec2 texcoord;
/* RENDERTARGETS: 7 */
void main() {
    ivec2 px = ivec2(texcoord * viewSize());
    float depth = texelFetch(depthtex0, px, 0).r;
    if (depth >= 1.0) { gl_FragData[0] = vec4(0); return; }
    seedRng(gl_FragCoord.xy);
    vec4 d1 = texelFetch(colortex1, px, 0);
    vec3 n = octDecode(d1.xy), ng = octDecode(texelFetch(colortex5, px, 0).xy);
    vec3 scene = scenePosition(texcoord, depth);
    if (texelFetch(colortex2, px, 0).a * 255.0 > 0.5 && texelFetch(colortex2, px, 0).a * 255.0 < 1.5) scene *= 0.0;
    float skyAccess = smoothstep(0.0, 0.35, d1.w);
    vec3 total = vec3(0);
    for (int s = 0; s < GI_SAMPLES; s++) {
        vec3 ro = scene + cameraPositionFract + ng * (0.015 + length(scene) * 0.001);
        vec3 rn = n, through = vec3(1);
        for (int b = 0; b < GI_BOUNCES; b++) {
            vec3 rd = cosineDir(rn);
            if (b == 0 && dot(rd, ng) < 0.0) rd = reflect(rd, ng);
            Hit h;
            if (!traceVoxels(ro, rd, 96.0, GI_STEPS, through, h)) {
                total += through * skyRadiance(rd) * skyAccess;
                break;
            }
            vec3 p = ro + rd * h.t;
            total += through * shadeHit(h, p, skyAccess);
            through *= h.albedo;
            ro = p + h.n * 0.01;
            rn = h.n;
        }
    }
    gl_FragData[0] = vec4(min(total / float(GI_SAMPLES), vec3(30.0)), 1.0);
}
