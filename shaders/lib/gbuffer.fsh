#include "/lib/common.glsl"
uniform sampler2D gtexture, normals, specular;
uniform vec4 entityColor;
in vec2 uv, lm;
in vec4 color;
in vec3 scenePos;
in mat3 tbn;
flat in int blockId;
flat in vec2 midUv, halfUv;
/* RENDERTARGETS: 0,1,2,5 */
void main() {
    vec2 st = uv;
    vec2 dx = dFdx(uv), dy = dFdy(uv);
#if defined POM && defined TERRAIN
    vec3 v = normalize(-scenePos) * tbn;
    if (v.z > 0.05 && length(scenePos) < 32.0 && halfUv.x > 0.0 && textureGrad(normals, uv, dx, dy).a < 0.999) {
        vec2 span = halfUv * 2.0, lo = midUv - halfUv;
        vec2 local = (uv - lo) / span;
        vec2 stepUv = -v.xy / v.z * POM_DEPTH / 32.0;
        float layer = 1.0;
        for (int i = 0; i < 32; i++) {
            float h = textureGrad(normals, lo + fract(local) * span, dx, dy).a;
            if (h >= layer) break;
            layer -= 1.0 / 32.0;
            local += stepUv;
        }
        st = lo + fract(local) * span;
    }
#endif
    vec4 albedo = textureGrad(gtexture, st, dx, dy) * vec4(color.rgb, 1.0);
#ifndef UNTEXTURED
    if (albedo.a < 0.1) discard;
#else
    albedo = color;
#endif
    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);
    vec3 ng = tbn[2] * (gl_FrontFacing ? 1.0 : -1.0);
    vec3 n = ng;
    vec4 spec = vec4(0);
    float ao = color.a;
#if defined TERRAIN || defined PBR
    vec4 nm = textureGrad(normals, st, dx, dy);
    if (nm.x + nm.y > 0.0) {
        vec3 tn = vec3(nm.xy * 2.0 - 1.0, 0.0);
        tn.z = sqrt(max(1.0 - dot(tn.xy, tn.xy), 0.0));
        n = normalize(mat3(tbn[0], tbn[1], ng) * tn);
        ao *= nm.z;
    }
    spec = textureGrad(specular, st, dx, dy);
#endif
    // labPBR: r smoothness, g f0 / metal id, b porosity/SSS, a emission.
    float rough = pow(1.0 - spec.r, 2.0);
    float f0 = max(spec.g, 0.04);
    float emission = spec.a < 0.999 ? spec.a : 0.0;
    int type = 0;
    if (spec.b > 0.25) type = 2;
#ifdef TERRAIN
    if (blockId == 3 || blockId == 4) type = 2;
    if (blockId == 5 && spec.r + spec.g == 0.0) { f0 = 1.0; rough = 0.08; }
    if (blockId >= 10 && blockId <= 16 && emission == 0.0)
        emission = clamp(pow(max(albedo.r, max(albedo.g, albedo.b)), 3.0), 0.0, 0.9);
#endif
#ifdef HAND
    type = 1;
#endif
    gl_FragData[0] = vec4(albedo.rgb, ao);
    gl_FragData[1] = vec4(octEncode(n), lm);
    gl_FragData[2] = vec4(rough, f0, emission, float(type) / 255.0);
    gl_FragData[3] = vec4(octEncode(ng), 0, 1);
}
