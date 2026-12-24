const float CLOUD_CELL = 12.0, CLOUD_THICK = 5.0;
float cellHash(vec2 c) { c = mod(c, 256.0); return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453); }
float cellOn(vec2 c) {
    float n = 0.6 * cellHash(floor(c / 3.0)) + 0.4 * cellHash(c + 19.0);
    return step(n, mix(CLOUD_COVERAGE, 0.9, rainStrength));
}
// p: absolute world position (x/z) with y in blocks.
float cloudDensity(vec3 p) {
    float h = (p.y - CLOUD_HEIGHT) / CLOUD_THICK;
    if (h < 0.0 || h > 1.0) return 0.0;
    vec2 q = (p.xz + vec2(frameTimeCounter * 0.6, 0.0)) / CLOUD_CELL - 0.5;
    vec2 i = floor(q), f = smoothstep(0.35, 0.65, fract(q));
    float d = mix(mix(cellOn(i), cellOn(i + vec2(1, 0)), f.x), mix(cellOn(i + vec2(0, 1)), cellOn(i + 1.0), f.x), f.y);
    return smoothstep(0.35, 0.65, d) * smoothstep(0.0, 0.12, h) * smoothstep(1.0, 0.75, h) * CLOUD_DENSITY;
}
// rgb = in-scattered light, a = transmittance.
vec4 renderClouds(vec3 ro, vec3 rd, float maxT, int steps) {
#ifdef CLOUDS
    if (!hasSkylight || abs(rd.y) < 0.01) return vec4(0, 0, 0, 1);
    float a = (CLOUD_HEIGHT - ro.y) / rd.y, b = (CLOUD_HEIGHT + CLOUD_THICK - ro.y) / rd.y;
    float t0 = max(min(a, b), 0.0), t1 = min(min(max(a, b), maxT), 1500.0);
    if (t1 <= t0) return vec4(0, 0, 0, 1);
    float dt = min((t1 - t0) / float(steps), 6.0), T = 1.0;
    vec3 L = lightDir(), col = vec3(0);
    vec3 sun = sunIrradiance(), amb = skyRadiance(vec3(0, 1, 0));
    float mu = dot(rd, L), phase = 0.18 + 0.35 * pow(max(mu, 0.0), 8.0);
    float t = t0 + dt * rand();
    for (int i = 0; i < steps && t < t1 && T > 0.02; i++, t += dt) {
        vec3 p = ro + rd * t;
        float d = cloudDensity(p);
        if (d <= 0.0) continue;
        float od = 0.0;
        for (int k = 1; k <= 3; k++) od += cloudDensity(p + L * float(k) * 1.6) * 1.6;
        float h = clamp((p.y - CLOUD_HEIGHT) / CLOUD_THICK, 0.0, 1.0);
        vec3 s = sun * (exp(-od) * 0.8 + 0.2 * exp(-od * 0.25)) * phase + amb * mix(0.55, 1.3, h);
        float st = exp(-d * dt);
        col += T * (1.0 - st) * s;
        T *= st;
    }
    float fade = exp(-t0 / 900.0);
    return vec4(col * fade, mix(1.0, T, fade));
#else
    return vec4(0, 0, 0, 1);
#endif
}
float cloudShadow(vec3 worldPos) {
#ifdef CLOUDS
    vec3 L = lightDir();
    if (!hasSkylight || L.y < 0.05) return 1.0;
    vec3 p = worldPos + L * max((CLOUD_HEIGHT + CLOUD_THICK * 0.4 - worldPos.y) / L.y, 0.0);
    return mix(1.0, 0.3, clamp(cloudDensity(p) / CLOUD_DENSITY, 0.0, 1.0));
#else
    return 1.0;
#endif
}
