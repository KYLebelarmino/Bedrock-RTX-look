#version 430 compatibility
#include "/lib/common.glsl"
uniform sampler2D depthtex0, colortex10, colortex11;
in vec2 texcoord;
/* RENDERTARGETS: 11 */
void main() {
    ivec2 px = ivec2(gl_FragCoord.xy);
    if (px == ivec2(0)) {   // pixel (0,0) stores the adapted exposure luminance
        float sum = 0.0;
        for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++) {
            vec2 q = (vec2(x, y) + 0.5) / 8.0;
            sum += log(max(luma(texture(colortex10, q).rgb), 1e-4));
        }
        float target = exp(sum / 64.0);
        float old = texelFetch(colortex11, ivec2(0), 0).a;
        if (!(old > 0.0)) old = target;
        float speed = target > old ? 2.0 : 0.8;
        float v = mix(old, target, 1.0 - exp(-frameTime * speed));
        gl_FragData[0] = vec4(texelFetch(colortex10, px, 0).rgb, v);
        return;
    }
    vec3 cur = texelFetch(colortex10, px, 0).rgb;
    float depth = texelFetch(depthtex0, px, 0).r;
    vec3 p = scenePosition(texcoord, depth);
    vec3 prev = depth >= 1.0 ? p : p + cameraPosition - previousCameraPosition;
    vec4 pc = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(prev, 1.0));
    vec2 puv = pc.xy / pc.w * 0.5 + 0.5;
    vec3 lo = cur, hi = cur;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        vec3 s = texelFetch(colortex10, clamp(px + ivec2(x, y), ivec2(0), ivec2(viewSize()) - 1), 0).rgb;
        lo = min(lo, s); hi = max(hi, s);
    }
    float a = 0.9;
    if (pc.w <= 0.0 || any(lessThan(puv, vec2(0))) || any(greaterThan(puv, vec2(1))) || depth < 0.56) a = 0.0;
    vec3 hist = clamp(texture(colortex11, puv).rgb, lo, hi);
    vec3 c = mix(cur, hist, a);
    if (any(isnan(c))) c = cur;
    gl_FragData[0] = vec4(c, 0.0);
}
