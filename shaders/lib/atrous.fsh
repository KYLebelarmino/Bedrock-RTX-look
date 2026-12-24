#include "/lib/common.glsl"
uniform sampler2D depthtex0, colortex1, colortex7;
in vec2 texcoord;
/* RENDERTARGETS: 7 */
void main() {
    ivec2 gp = ivec2(gl_FragCoord.xy), px = ivec2(texcoord * viewSize());
    vec4 c = texelFetch(colortex7, gp, 0);
    float depth = texelFetch(depthtex0, px, 0).r;
    if (depth >= 1.0) { gl_FragData[0] = c; return; }
    vec3 n = octDecode(texelFetch(colortex1, px, 0).xy);
    vec3 p = scenePosition(texcoord, depth);
    // Narrow the filter as history builds up, to keep contact detail.
    float lumSigma = 0.25 + 3.0 / c.a;
    vec3 sum = c.rgb;
    float total = 1.0;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        if (x == 0 && y == 0) continue;
        ivec2 q = gp + ivec2(x, y) * STEP;
        vec2 quv = (vec2(q) + 0.5) / (viewSize() * GI_SCALE);
        if (any(lessThan(quv, vec2(0))) || any(greaterThan(quv, vec2(1)))) continue;
        ivec2 qx = ivec2(quv * viewSize());
        float qd = texelFetch(depthtex0, qx, 0).r;
        if (qd >= 1.0) continue;
        vec3 qp = scenePosition(quv, qd);
        vec4 s = texelFetch(colortex7, q, 0);
        float w = pow(max(dot(n, octDecode(texelFetch(colortex1, qx, 0).xy)), 0.0), 32.0)
                * exp(-abs(dot(qp - p, n)) * 12.0 / (1.0 + length(p) * 0.05))
                * exp(-abs(luma(s.rgb) - luma(c.rgb)) / (lumSigma * (luma(c.rgb) + 0.05)));
        sum += s.rgb * w; total += w;
    }
    gl_FragData[0] = vec4(sum / total, c.a);
}
