uniform sampler2D shadowtex0, shadowtex1, shadowcolor0;
vec3 distortShadow(vec3 p) {
    float f = length(p.xy) * 0.9 + 0.1;
    return vec3(p.xy / f, p.z * 0.2);
}
float caustics(vec2 p) {
    float t = frameTimeCounter;
    float a = sin(p.x * 2.1 + t * 1.3 + sin(p.y * 1.7 + t)) + sin(p.y * 2.4 - t * 1.1 + sin(p.x * 1.3 - t * 0.7));
    return 0.45 + 2.2 * pow(1.0 - abs(a) * 0.5, 6.0);
}
// Sun visibility from the 2D shadow map (never from voxels). PCSS soft penumbra.
vec3 sunShadow(vec3 scene, vec3 ng, int taps) {
    float dist = length(scene.xz);
    vec3 p = scene + ng * (0.04 + dist * 0.0025);
    vec3 s = (shadowProjection * (shadowModelView * vec4(p, 1.0))).xyz;
    if (max(abs(s.x), abs(s.y)) > 1.0) return vec3(1.0);
    float texel = 1.0 / float(shadowMapResolution);
    float ang = rand() * 2.0 * PI;
    float search = SUN_SIZE * 0.006;
    float blocker = 0.0, n = 0.0;
    for (int i = 0; i < 4; i++) {
        float a = ang + float(i) * 2.4, r = sqrt((float(i) + 0.5) / 4.0) * search;
        vec3 q = distortShadow(s + vec3(cos(a), sin(a), 0) * r) * 0.5 + 0.5;
        float d = texture(shadowtex0, q.xy).r;
        if (d < q.z - 0.0002) { blocker += d; n += 1.0; }
    }
    vec3 c = distortShadow(s) * 0.5 + 0.5;
    float radius = texel * 1.2;
    if (n > 0.0) radius = clamp((c.z - blocker / n) * SUN_SIZE * 0.06, texel * 0.7, search);
    vec3 sum = vec3(0);
    for (int i = 0; i < taps; i++) {
        float a = ang + float(i) * 2.399963, r = sqrt((float(i) + 0.5) / float(taps)) * radius;
        vec3 q = distortShadow(s + vec3(cos(a), sin(a), 0) * r) * 0.5 + 0.5;
        float z = q.z - 0.00012 - dist * 0.000002;
        if (z > texture(shadowtex1, q.xy).r) continue;
        if (z > texture(shadowtex0, q.xy).r) {
            vec4 t = texture(shadowcolor0, q.xy);
            if (t.a < 0.5) {   // water: absorb and focus into caustics
                float depth = max((z - texture(shadowtex0, q.xy).r) * 2.0 / 0.2 / abs(shadowProjection[2][2]), 0.0);
                sum += exp(-vec3(0.28, 0.08, 0.05) * depth) * caustics((scene + cameraPosition).xz);
            } else sum += t.rgb;
        } else sum += vec3(1.0);
    }
    return sum / float(taps);
}
