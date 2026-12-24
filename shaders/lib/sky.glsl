// Sky and sun colour read from the RTX data files (see NOTICE.md).
uniform sampler2D skyTex, sunLutTex;
// sky.png: 8 slices of 64x32. x = angle from the sun, y = zenith (top) to nadir.
// The slice order by sun height is inferred from the image contents.
float skySlice(float y) {
    const float h[8] = float[8](0.80, 0.45, 0.20, 0.07, -0.03, -0.12, -0.35, -0.70);
    if (y >= h[0]) return 0.0;
    for (int i = 1; i < 8; i++) if (y >= h[i]) return float(i - 1) + (h[i - 1] - y) / (h[i - 1] - h[i]);
    return 7.0;
}
vec3 skySample(float u, float row, float slice) {
    return toLinear(textureLod(skyTex, vec2((u * 63.0 + 0.5) / 64.0, (slice * 32.0 + row + 0.5) / 256.0), 0.0).rgb);
}
vec3 skyRadiance(vec3 d) {
    if (!hasSkylight) return toLinear(fogColor) * 0.4;
    vec3 s = sunDir();
    vec2 a = d.xz / max(length(d.xz), 1e-4), b = s.xz / max(length(s.xz), 1e-4);
    float u = acos(clamp(dot(a, b), -1.0, 1.0)) / PI;
    float row = clamp((0.5 - asin(clamp(d.y, -1.0, 1.0)) / PI) * 31.0, 0.0, 31.0);
    float k = skySlice(s.y), k0 = floor(k);
    vec3 c = mix(skySample(u, row, k0), skySample(u, row, min(k0 + 1.0, 7.0)), k - k0) * SKY_BRIGHTNESS;
    return mix(c, vec3(luma(c)) * 0.7, rainStrength * 0.85);
}
vec3 sunTint(float y) {
    float x = (1.0 - clamp(abs(y), 0.0, 1.0)) * 60.0;
    if (y < 0.0) x = 127.0 - x;
    return toLinear(textureLod(sunLutTex, vec2((x + 0.5) / 128.0, 0.125), 0.0).rgb);
}
vec3 sunIrradiance() {
    if (!hasSkylight) return vec3(0.0);
    float y = sunDir().y;
    vec3 c = y >= 0.0 ? sunTint(y) * 11.0 : sunTint(y) * 60.0;
    return c * smoothstep(0.0, 0.10, abs(y)) * (1.0 - 0.9 * rainStrength);
}
vec3 skyWithDiscs(vec3 d) {
    vec3 c = skyRadiance(d);
    if (!hasSkylight) return c;
    vec3 s = sunDir(), t = normalize(cross(vec3(0, 0, 1), s)), b = cross(s, t);
    float sq = max(abs(dot(d, t)), abs(dot(d, b)));
    float clear = smoothstep(-0.02, 0.02, d.y) * (1.0 - rainStrength);
    if (dot(d, s) > 0.0 && sq < 0.045) c += sunTint(max(s.y, 0.0)) * 40.0 * clear;
    if (dot(d, s) < 0.0 && sq < 0.030) c += vec3(0.7, 0.8, 1.0) * clear;
    return c;
}
