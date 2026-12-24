// 2D shadow map lookup. Independent of the voxel grid.
#include "/lib/distort.glsl"
uniform sampler2D shadowtex0, shadowtex1, shadowcolor0, causticTex;
float caustics(vec2 p) {
    float frame = floor(mod(frameTimeCounter * 20.0, 64.0));
    float v = texture(causticTex, vec2(p.x / 4.0, (frame + clamp(fract(p.y / 4.0), 0.004, 0.996)) / 64.0)).r;
    return min(0.35 + 0.65 * v / CAUSTIC_MEAN, 4.0);
}
vec3 sunShadow(vec3 scene, vec3 ng, int taps) {
    float dist = length(scene);
    vec3 p = scene + ng * (0.05 + dist * 0.004);
    vec3 s = (shadowProjection * (shadowModelView * vec4(p, 1.0))).xyz;
    if (max(abs(s.x), abs(s.y)) > 0.99) return vec3(1.0);
    float ang = rand() * 2.0 * PI;
    float radius = SUN_SIZE * 0.0012;
    vec3 sum = vec3(0);
    for (int i = 0; i < taps; i++) {
        float a = ang + float(i) * 2.399963, r = sqrt((float(i) + 0.5) / float(taps)) * radius;
        vec3 q = distortShadow(s + vec3(cos(a) * r, sin(a) * r, 0)) * 0.5 + 0.5;
        float z = q.z - 0.0001;
        if (z > texture(shadowtex1, q.xy).r) continue;
        float front = texture(shadowtex0, q.xy).r;
        if (z <= front) { sum += vec3(1); continue; }
        vec4 t = texture(shadowcolor0, q.xy);
        if (t.a < 0.5) {
            float depth = (z - front) * 4.0 / abs(shadowProjection[2][2]);
            sum += exp(-vec3(0.28, 0.08, 0.05) * depth) * caustics((scene + cameraPosition).xz);
        } else sum += t.rgb;
    }
    return sum / float(taps);
}
