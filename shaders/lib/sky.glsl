const vec3 BETA_R = vec3(5.8e-6, 13.5e-6, 33.1e-6);
const float BETA_M = 21e-6;
float airMass(float y) { return 1.0 / (max(y, 0.0) + 0.025 * exp(-11.0 * max(y, 0.0))); }
vec3 sunTransmittance(float y) { return exp(-(BETA_R * 8000.0 + BETA_M * 1.1 * 1200.0) * airMass(y)); }
// Direct light irradiance from the sun or, at night, the moon.
vec3 sunIrradiance() {
    if (!hasSkylight) return vec3(0.0);
    float y = sunDir().y;
    vec3 day = sunTransmittance(y) * 11.0 * smoothstep(-0.03, 0.08, y);
    vec3 night = vec3(0.10, 0.14, 0.24) * smoothstep(-0.03, 0.12, -y);
    return (day + night) * (1.0 - 0.9 * rainStrength);
}
// Single-scattering Rayleigh + Mie sky (no sun disc).
vec3 skyRadiance(vec3 d) {
    if (!hasSkylight) return toLinear(fogColor) * 0.4;
    vec3 s = sunDir();
    float mu = dot(d, s), y = max(d.y, 0.0);
    vec3 tau = BETA_R * 8000.0 + BETA_M * 1200.0;
    vec3 view = 1.0 - exp(-tau * min(airMass(y), 12.0));
    float pr = 0.0597 * (1.0 + mu * mu);
    float g = 0.76, pm = (1.0 - g * g) / (4.0 * PI * pow(1.0 + g * g - 2.0 * g * mu, 1.5));
    vec3 sunT = sunTransmittance(s.y * 0.85 + 0.06);
    vec3 scat = (BETA_R * 8000.0 * pr + BETA_M * 1200.0 * pm * 0.35) / tau;
    vec3 day = scat * view * sunT * 20.0 * smoothstep(-0.18, 0.12, s.y);
    day += vec3(0.05, 0.09, 0.18) * smoothstep(-0.1, 0.3, s.y) * (0.4 + 0.6 * y);
    // Biome tint: nudge hue toward the vanilla biome sky colour.
    vec3 biome = toLinear(skyColor);
    day = mix(day, biome / max(luma(biome), 0.05) * luma(day), 0.2);
    vec3 night = vec3(0.004, 0.007, 0.016) * (1.0 + 1.5 * (1.0 - y));
    vec3 c = day + night;
    c = mix(c, vec3(luma(c)) * 0.6, rainStrength * 0.85);
    return c * mix(0.25, 1.0, smoothstep(-0.35, 0.05, d.y));
}
// Sky plus sun/moon discs, for directly visible sky and reflections.
vec3 skyWithDiscs(vec3 d) {
    vec3 c = skyRadiance(d);
    if (!hasSkylight) return c;
    vec3 s = sunDir();
    // Square discs, like vanilla.
    vec3 t = normalize(cross(vec3(0, 0, 1), s)), b = cross(s, t);
    float sq = max(abs(dot(d, t)), abs(dot(d, b)));
    float clear = smoothstep(-0.02, 0.02, d.y) * (1.0 - rainStrength);
    if (dot(d, s) > 0.0 && sq < 0.045) c += sunTransmittance(s.y) * 60.0 * clear;
    if (dot(d, s) < 0.0 && sq < 0.030) c += vec3(0.7, 0.8, 1.0) * clear;
    c += sunTransmittance(s.y) * pow(max(dot(d, s), 0.0), 600.0) * 1.5 * clear;
    return c;
}
