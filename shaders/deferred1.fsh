#version 430 compatibility
#include "/lib/common.glsl"
uniform sampler2D depthtex0, colortex1, colortex7, colortex8, colortex9;
in vec2 texcoord;
/* RENDERTARGETS: 7,8,9 */
void main() {
    ivec2 px = ivec2(texcoord * viewSize());
    float depth = texelFetch(depthtex0, px, 0).r;
    vec3 cur = texelFetch(colortex7, ivec2(gl_FragCoord.xy), 0).rgb;
    vec3 n = octDecode(texelFetch(colortex1, px, 0).xy);
    vec3 scene = scenePosition(texcoord, depth);
    vec3 prev = scene + cameraPosition - previousCameraPosition;
    vec4 pv = gbufferPreviousModelView * vec4(prev, 1.0);
    vec4 pc = gbufferPreviousProjection * pv;
    vec2 puv = pc.xy / pc.w * 0.5 + 0.5;
    vec3 sum = vec3(0);
    float count = 0.0, weight = 0.0;
    if (depth < 1.0 && pc.w > 0.0 && all(greaterThan(puv, vec2(0))) && all(lessThan(puv, vec2(1)))) {
        vec2 p = puv * viewSize() * GI_SCALE - 0.5;
        ivec2 base = ivec2(floor(p));
        vec2 f = fract(p);
        for (int i = 0; i < 4; i++) {
            ivec2 o = ivec2(i & 1, i >> 1), q = base + o;
            vec4 g = texelFetch(colortex9, q, 0);   // x = distance, yz = normal
            if (abs(g.x - length(pv.xyz)) > 0.05 * g.x + 0.08 || dot(octDecode(g.yz), n) < 0.85) continue;
            float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
            vec4 h = texelFetch(colortex8, q, 0);
            sum += h.rgb * w; count += h.a * w; weight += w;
        }
    }
    vec3 acc = cur;
    float len = 1.0;
    if (weight > 0.01) {
        len = min(count / weight + 1.0, 48.0);
        acc = mix(sum / weight, cur, 1.0 / len);
    }
    if (any(isnan(acc))) acc = vec3(0);
    gl_FragData[0] = vec4(acc, len);
    gl_FragData[1] = vec4(acc, len);
    gl_FragData[2] = vec4(length((gbufferModelView * vec4(scene, 1)).xyz), octEncode(n), 1.0);
}
