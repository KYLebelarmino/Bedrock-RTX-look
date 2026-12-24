#version 430 compatibility
#define VOXEL_ACCESS readonly
#include "/lib/common.glsl"
#include "/lib/buffers.glsl"
#include "/lib/sky.glsl"
#include "/lib/clouds.glsl"
#include "/lib/shadow.glsl"
#include "/lib/trace.glsl"
uniform sampler2D depthtex0, depthtex1, colortex3, colortex4, colortex10;
in vec2 texcoord;
const vec3 WATER_ABSORB = vec3(0.32, 0.085, 0.055);
/* RENDERTARGETS: 10 */
void main() {
    ivec2 px = ivec2(texcoord * viewSize());
    seedRng(gl_FragCoord.xy + 17.0);
    float d0 = texelFetch(depthtex0, px, 0).r, d1 = texelFetch(depthtex1, px, 0).r;
    vec4 data = texelFetch(colortex3, px, 0), tint = texelFetch(colortex4, px, 0);
    vec3 eye = gbufferModelViewInverse[3].xyz;
    vec3 p0 = scenePosition(texcoord, d0);
    vec3 V = normalize(p0 - eye);
    float dist = length(p0 - eye);
    vec3 color = texelFetch(colortex10, px, 0).rgb;
    float skyEye = float(eyeBrightnessSmooth.y) / 240.0;
    vec3 ambient = skyRadiance(vec3(0, 1, 0));

    bool weather = abs(data.z - 0.25) < 0.1;
    if (data.z > 0.4 && d0 < 1.0) {
        bool water = data.z > 0.75;
        vec3 n = octDecode(data.xy);
        if (dot(n, V) > 0.0) n = reflect(n, V);
        float skyLm = data.w;
        // Refraction
        vec3 rv = mat3(gbufferModelView) * n;
        vec2 ruv = texcoord + (water ? rv.xy * 0.025 / max(1.0, dist * 0.15) : vec2(0));
        if (texture(depthtex1, ruv).r <= d0) ruv = texcoord;
        vec3 behind = texture(colortex10, ruv).rgb;
        float thick = max(length(scenePosition(ruv, texture(depthtex1, ruv).r) - p0), 0.0);
        if (water) {
            if (isEyeInWater == 0) {
                vec3 T = exp(-WATER_ABSORB * thick);
                vec3 scatter = vec3(0.01, 0.07, 0.09) * (ambient * 0.6 + sunIrradiance() * 0.07) * skyLm;
                behind = behind * T + scatter * (1.0 - T);
            }
        } else behind *= mix(vec3(1), toLinear(tint.rgb), clamp(tint.a * 1.4, 0.0, 1.0));
        // Voxel ray traced reflection
        vec3 rd = reflect(V, n);
        vec3 ro = p0 + cameraPositionFract + n * 0.03, through = vec3(1), refl;
        Hit h;
        if (traceVoxels(ro, rd, 128.0, REFLECTION_STEPS, through, h)) {
            vec3 amb = ambient * smoothstep(0.0, 0.8, skyLm) * (0.5 + 0.3 * h.n.y) + 0.004;
            refl = through * (shadeHit(h, ro + rd * h.t, skyLm) + h.albedo * amb);
        } else {
            vec4 cl = renderClouds(p0 + cameraPosition, rd, 1e5, 16);
            refl = through * (skyWithDiscs(rd) * cl.a + cl.rgb) * smoothstep(0.0, 0.6, skyLm);
        }
        float cosv = clamp(dot(-V, n), 0.0, 1.0);
        float F = fresnel(vec3(water ? 0.02 : 0.04), cosv).r;
        if (water && isEyeInWater == 1 && cosv < 0.66) F = 1.0;   // total internal reflection
        color = mix(behind, refl, F);
        // Sun glint
        if (water) {
            vec3 L = lightDir(), H = normalize(L - V);
            color += min(ggxD(max(dot(n, H), 0.0), 0.08) * F * 0.25, 8.0) * sunIrradiance()
                   * sunShadow(p0, n, 2) * smoothstep(0.0, 0.2, skyLm) * max(dot(n, L), 0.0);
        }
    } else if (weather) color = mix(color, toLinear(tint.rgb) * (luma(ambient) + 0.02), tint.a);

    float len = d0 >= 1.0 ? shadowDistance : min(dist, shadowDistance);
    if (isEyeInWater == 1) {
        vec3 T = exp(-WATER_ABSORB * dist * 1.3);
        color = color * T + vec3(0.01, 0.08, 0.12) * (ambient + sunIrradiance() * 0.06) * (0.1 + 0.9 * skyEye) * (1.0 - T);
    } else if (isEyeInWater == 2) {
        color = mix(vec3(2.0, 0.35, 0.02), color, exp(-dist * 1.5));
    } else if (hasSkylight) {
        // Height fog + volumetric light shafts through the shadow map.
        float sunY = sunDir().y;
        float morning = exp(-abs(sunY - 0.08) * 7.0);
        float dens = 0.0012 * FOG_DENSITY * (1.0 + 3.0 * morning + 4.0 * rainStrength);
        vec3 fogTint = mix(vec3(1), toLinear(fogColor) / max(luma(toLinear(fogColor)), 0.05), 0.35);
#if VL_STEPS > 0
        float dt = len / float(VL_STEPS), T = 1.0, mu = dot(V, lightDir());
        float phase = 0.05 + 0.6 * (1.0 - 0.49) / (4.0 * PI * pow(1.49 - 1.4 * mu, 1.5)) * 4.0;
        vec3 sun = sunIrradiance(), scat = vec3(0);
        for (int i = 0; i < VL_STEPS; i++) {
            vec3 p = eye + V * (float(i) + rand()) * dt;
            vec3 s = (shadowProjection * (shadowModelView * vec4(p, 1))).xyz;
            vec3 q = distortShadow(s) * 0.5 + 0.5;
            float vis = step(q.z - 0.0002, texture(shadowtex1, q.xy).r) * skyEye;
            float rho = dens * exp(-max(p.y + cameraPosition.y - 64.0, 0.0) / 40.0);
            float st = exp(-rho * dt);
            scat += T * (1.0 - st) * (sun * vis * phase + ambient * skyEye) * fogTint;
            T *= st;
        }
        color = color * T + scat;
#endif
        if (d0 < 1.0) {   // blend terrain into the horizon
            float fade = smoothstep(far * 0.65, far, length(p0.xz));
            color = mix(color, skyRadiance(normalize(vec3(V.x, max(V.y, 0.02), V.z))), fade * skyEye);
        }
    }
    gl_FragData[0] = vec4(max(color, 0.0), 1.0);
}
