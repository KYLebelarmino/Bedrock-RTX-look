// Box clouds in 12x4x12 block cells, like vanilla.
const float CLOUD_CELL = 12.0, CLOUD_THICK = 4.0;
float cellHash(ivec2 c) { uvec2 q = uvec2(c & 255); uint h = q.x * 1597334677u ^ q.y * 3812015801u; h *= 2654435761u; return float(h >> 8u) / 16777216.0; }
bool cloudCell(ivec2 c) {
    ivec2 big = ivec2(floor(vec2(c) / 3.0));
    return 0.65 * cellHash(big) + 0.35 * cellHash(c + 19) < mix(CLOUD_COVERAGE, 0.9, rainStrength);
}
vec2 cloudSpace(vec2 xz) { return (xz + vec2(frameTimeCounter * 0.6, 3.96)) / CLOUD_CELL; }
float cloudSunVisibility(vec3 p, vec3 L) {
    float v = 1.0;
    for (int i = 1; i <= 4; i++) {
        vec3 q = p + L * float(i) * 2.5;
        if (q.y > CLOUD_HEIGHT && q.y < CLOUD_HEIGHT + CLOUD_THICK && cloudCell(ivec2(floor(cloudSpace(q.xz))))) v *= 0.7;
    }
    return v;
}
// rgb = in-scattered light, a = transmittance. ro is an absolute world position.
vec4 renderClouds(vec3 ro, vec3 rd, float maxT, int steps) {
#ifdef CLOUDS
    if (!hasSkylight || abs(rd.y) < 0.005) return vec4(0, 0, 0, 1);
    float a = (CLOUD_HEIGHT - ro.y) / rd.y, b = (CLOUD_HEIGHT + CLOUD_THICK - ro.y) / rd.y;
    float t0 = max(min(a, b), 0.0), t1 = min(min(max(a, b), maxT), 1800.0);
    if (t1 <= t0) return vec4(0, 0, 0, 1);
    vec2 o = cloudSpace(ro.xz), d = rd.xz / CLOUD_CELL;
    d = mix(d, vec2(1e-7), lessThan(abs(d), vec2(1e-7)));
    vec2 p = o + d * t0;
    ivec2 cell = ivec2(floor(p)), stp = ivec2(sign(d));
    vec2 delta = abs(1.0 / d), side = t0 + (vec2(cell) + step(vec2(0), d) - p) / d;
    vec3 n = vec3(0, -sign(rd.y), 0);
    float t = t0, inside = 0.0, hitT = -1.0;
    vec3 hitN = n;
    for (int i = 0; i < steps * 3 && t < t1; i++) {
        float next = min(min(side.x, side.y), t1);
        if (cloudCell(cell)) {
            if (hitT < 0.0) { hitT = t; hitN = n; }
            inside += next - t;
        }
        t = next;
        if (side.x < side.y) { side.x += delta.x; cell.x += stp.x; n = vec3(-stp.x, 0, 0); }
        else { side.y += delta.y; cell.y += stp.y; n = vec3(0, 0, -stp.y); }
    }
    if (hitT < 0.0) return vec4(0, 0, 0, 1);
    vec3 L = lightDir(), pos = ro + rd * (hitT + 0.05);
    float facing = max(dot(hitN, L), 0.0);
    float shade = hitN.y > 0.5 ? 1.25 : (hitN.y < -0.5 ? 0.65 : 0.95);
    float forward = pow(max(dot(rd, L), 0.0), 8.0);
    vec3 col = sunIrradiance() * cloudSunVisibility(pos, L) * (0.05 + 0.08 * facing + 0.12 * forward)
             + skyRadiance(vec3(0, 1, 0)) * shade;
    col = mix(col, vec3(luma(col)) * 0.6, rainStrength * 0.7);
    float alpha = (1.0 - exp(-max(inside, 1.0) * CLOUD_DENSITY)) * exp(-hitT / 1400.0);
    return vec4(col * alpha, 1.0 - alpha);
#else
    return vec4(0, 0, 0, 1);
#endif
}
float cloudShadow(vec3 worldPos) {
#ifdef CLOUDS
    vec3 L = lightDir();
    if (!hasSkylight || L.y < 0.05) return 1.0;
    vec3 p = worldPos + L * max((CLOUD_HEIGHT + CLOUD_THICK * 0.5 - worldPos.y) / L.y, 0.0);
    return cloudCell(ivec2(floor(cloudSpace(p.xz)))) ? 0.45 : 1.0;
#else
    return 1.0;
#endif
}
