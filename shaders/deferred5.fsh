#version 430 compatibility
#define VOXEL_ACCESS readonly
#include "/lib/common.glsl"
#include "/lib/buffers.glsl"
#include "/lib/sky.glsl"
#include "/lib/clouds.glsl"
#include "/lib/shadow.glsl"
#include "/lib/trace.glsl"
uniform sampler2D depthtex0, colortex0, colortex1, colortex2, colortex5, colortex7;
in vec2 texcoord;
/* RENDERTARGETS: 10 */
void main() {
    ivec2 px = ivec2(texcoord * viewSize());
    float depth = texelFetch(depthtex0, px, 0).r;
    seedRng(gl_FragCoord.xy);
    vec3 far_ = scenePosition(texcoord, 1.0);
    vec3 eye = gbufferModelViewInverse[3].xyz;
    if (depth >= 1.0) {
        vec3 rd = normalize(far_ - eye);
        vec4 cl = renderClouds(cameraPosition + eye, rd, 1e5, 32);
        gl_FragData[0] = vec4(skyWithDiscs(rd) * cl.a + cl.rgb, 1.0);
        return;
    }
    vec4 d0 = texelFetch(colortex0, px, 0), d1 = texelFetch(colortex1, px, 0), d2 = texelFetch(colortex2, px, 0);
    int type = int(d2.a * 255.0 + 0.5);
    vec3 albedo = toLinear(d0.rgb), n = octDecode(d1.xy), ng = octDecode(texelFetch(colortex5, px, 0).xy);
    vec3 scene = scenePosition(texcoord, depth);
    vec3 V = normalize(eye - scene);
    if (type == 1) scene = V * -0.3;   // hand: light it at the camera
    float rough = d2.r;
    bool metal = d2.g >= 229.5 / 255.0;
    vec3 f0 = metal ? albedo : vec3(d2.g);

    // Edge-aware upsample of the denoised irradiance.
    vec2 gp = texcoord * viewSize() * GI_SCALE - 0.5;
    ivec2 base = ivec2(floor(gp));
    vec3 gi = vec3(0);
    float gw = 0.0;
    for (int i = 0; i < 4; i++) {
        ivec2 q = max(base + ivec2(i & 1, i >> 1), ivec2(0));
        vec2 quv = (vec2(q) + 0.5) / (viewSize() * GI_SCALE);
        ivec2 qx = ivec2(clamp(quv, 0.0, 0.999) * viewSize());
        vec3 qn = octDecode(texelFetch(colortex1, qx, 0).xy);
        vec3 qp = scenePosition(quv, texelFetch(depthtex0, qx, 0).r);
        vec2 f = 1.0 - abs(gp - vec2(q));
        float w = max(f.x * f.y, 0.01) * pow(max(dot(n, qn), 0.0), 8.0) * exp(-abs(dot(qp - scene, ng)) * 8.0) + 1e-5;
        gi += texelFetch(colortex7, q, 0).rgb * w; gw += w;
    }
    gi /= gw;

    vec3 L = lightDir();
    float nl = dot(n, L);
    vec3 sun = sunIrradiance() * cloudShadow(scene + cameraPosition);
    vec3 vis = vec3(0);
    if (nl > 0.0 || type == 2) vis = sunShadow(scene, type == 2 ? L * 0.5 : ng, SHADOW_SAMPLES);
    // Without sky light there is no direct sun (stops leaks outside the shadow map).
    vis *= smoothstep(0.0, 0.12, d1.w);
    vec3 H = normalize(V + L);
    float nv = max(dot(n, V), 0.001), a = max(rough, 0.02);
    vec3 F = fresnel(f0, max(dot(H, V), 0.0));
    float k = a * 0.5, G = 1.0 / ((nv * (1.0 - k) + k) * (max(nl, 0.0) * (1.0 - k) + k));
    vec3 diffuse = metal ? vec3(0) : albedo;
    vec3 color = diffuse * (1.0 - F) / PI * sun * vis * max(nl, 0.0);
    color += min(F * ggxD(max(dot(n, H), 0.0), a) * G * 0.25, vec3(20.0)) * sun * vis * max(nl, 0.0);
    if (type == 2) color += albedo * sun * vis * (0.04 + 0.12 * pow(max(dot(-V, L), 0.0), 4.0));

    float ao = d0.a;
    color += diffuse * gi * ao;
    // Low-noise fill from vanilla block light (voxel paths add the coloured part).
    color += diffuse * vec3(1.0, 0.56, 0.26) * pow(d1.z, 4.0) * 0.9 * ao;
    color += diffuse * vec3(0.0015, 0.0018, 0.0025) * ao;
    color += albedo * d2.b * 5.0;

    // World-space specular reflections through the voxel grid.
    if (rough < 0.55 || metal) {
        vec3 rn = n;
#ifdef ROUGH_REFLECTIONS
        rn = normalize(n + (cosineDir(n) - n) * rough * rough);
#endif
        vec3 rd = reflect(-V, rn);
        if (dot(rd, ng) < 0.01) rd = reflect(rd, ng);
        vec3 ro = scene + cameraPositionFract + ng * 0.02, through = vec3(1), refl = vec3(0);
        for (int b = 0; b < REFLECTION_BOUNCES; b++) {
            Hit h;
            if (!traceVoxels(ro, rd, 128.0, REFLECTION_STEPS, through, h)) {
                vec4 cl = renderClouds(ro - cameraPositionFract + cameraPosition, rd, 1e5, 12);
                refl += through * (skyRadiance(rd) * cl.a + cl.rgb) * smoothstep(0.0, 0.6, d1.w);
                break;
            }
            vec3 p = ro + rd * h.t;
            vec3 amb = skyRadiance(vec3(0, 1, 0)) * smoothstep(0.0, 0.8, d1.w) * (0.5 + 0.3 * h.n.y) + 0.004;
            refl += through * (shadeHit(h, p, d1.w) + h.albedo * amb);
            if (h.metal < 0.5) break;
            through *= h.albedo;
            ro = p + h.n * 0.01;
            rd = reflect(rd, h.n);
        }
        color += refl * fresnel(f0, nv) * (metal ? 1.0 : 1.0 - rough);
    }
    gl_FragData[0] = vec4(color, 1.0);
}
