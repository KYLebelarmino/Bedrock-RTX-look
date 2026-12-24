// Shared by the shadow pass and every shadow lookup, so they always match.
vec3 distortShadow(vec3 p) {
    float f = length(p.xy) * 0.85 + 0.15;
    return vec3(p.xy / f, p.z * 0.5);
}
