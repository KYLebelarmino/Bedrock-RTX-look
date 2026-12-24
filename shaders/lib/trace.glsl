uniform sampler2D atlasTex;
struct Hit { float t; vec3 n; vec3 albedo; vec3 emission; float rough; float metal; };
vec3 emitterColor(uint id) {
    if (id == 12u) return vec3(0.15, 0.65, 1.0);
    if (id == 13u) return vec3(1.0, 0.08, 0.03);
    if (id == 14u) return vec3(1.0, 0.30, 0.03);
    if (id == 15u) return vec3(0.65, 0.85, 1.0);
    if (id == 16u) return vec3(0.6, 0.25, 1.0);
    return vec3(1.0, 0.55, 0.20);
}
void shadeVoxel(Voxel v, vec3 g, float t, vec3 n, out Hit h) {
    vec3 f = fract(g - n * 0.01);
    vec2 uv = abs(n.y) > 0.5 ? f.xz : vec2(abs(n.x) > 0.5 ? (n.x > 0.0 ? 1.0 - f.z : f.z) : (n.z > 0.0 ? f.x : 1.0 - f.x), 1.0 - f.y);
    bool top = abs(n.y) > 0.5;
    uint packedUv = top ? v.uvTop : v.uvSide;
    vec4 tint = unpackUnorm4x8(top ? v.tintTop : v.tintSide);
    if (packedUv == 0u) { packedUv = top ? v.uvSide : v.uvTop; tint = unpackUnorm4x8(top ? v.tintSide : v.tintTop); }
    uint id = v.type & 255u;
    vec2 size = vec2(textureSize(atlasTex, 0));
    vec2 half_ = vec2(float(v.type >> 8u)) / size;
    vec2 at = unpackUnorm2x16(packedUv) + (uv * 2.0 - 1.0) * half_ * 0.999;
    vec3 tex = toLinear(textureLod(atlasTex, at, 0.0).rgb * tint.rgb);
    h.t = t; h.n = n; h.albedo = tex; h.emission = vec3(0);
    h.rough = 0.85; h.metal = 0.0;
    if (id == 5u) { h.rough = 0.25; h.metal = 1.0; }
    if (id >= 10u && id <= 16u) h.emission = emitterColor(id) * (id == 14u ? 4.0 : 6.0) * (0.25 + luma(tex));
    if (id == 11u || id == 12u || id == 13u) h.emission = emitterColor(id) * 14.0;
}
bool boxHit(vec3 ro, vec3 inv, vec3 lo, vec3 hi, out float t, out vec3 n) {
    vec3 a = (lo - ro) * inv, b = (hi - ro) * inv, mn = min(a, b), mx = max(a, b);
    t = max(max(mn.x, mn.y), mn.z);
    if (t < 0.0 || t > min(min(mx.x, mx.y), mx.z)) return false;
    n = -sign(inv) * vec3(equal(mn, vec3(t)));
    return true;
}
// Brick-accelerated DDA. ro is in grid space: scene position + cameraPositionFract.
// The starting cell is never tested, so surfaces cannot shadow themselves.
bool traceVoxels(vec3 ro, vec3 rd, float maxT, int maxSteps, inout vec3 through, out Hit h) {
    rd = mix(rd, vec3(1e-5), lessThan(abs(rd), vec3(1e-5)));
    vec3 inv = 1.0 / rd;
    ivec3 stp = ivec3(sign(rd)), cell = ivec3(floor(ro)), start = cell;
    vec3 delta = abs(inv);
    vec3 side = (vec3(cell) + step(vec3(0), rd) - ro) * inv;
    vec3 n = vec3(0);
    float t = 0.0;
    uint now = frameStamp();
    for (int i = 0; i < maxSteps; i++) {
        if (any(lessThan(cell, -VOXEL_SIZE / 2)) || any(greaterThanEqual(cell, VOXEL_SIZE / 2)) || t > maxT) return false;
        ivec3 world = cell + cameraPositionInt;
        if (bricks[brickIndex(world)] != now) {
            vec3 lo = vec3((world & ~7) - cameraPositionInt);
            vec3 exitT = (lo + 8.0 * step(vec3(0), rd) - ro) * inv;
            t = min(min(exitT.x, exitT.y), exitT.z);
            vec3 mask = vec3(lessThanEqual(exitT, vec3(t)));
            n = -vec3(stp) * mask;
            vec3 p = ro + rd * t;
            cell = ivec3(floor(p));
            ivec3 across = ivec3(lo) + ivec3(greaterThan(stp, ivec3(0))) * 8 - ivec3(lessThan(stp, ivec3(0)));
            cell = ivec3(mix(vec3(cell), vec3(across), mask));
            side = (vec3(cell) + step(vec3(0), rd) - ro) * inv;
            continue;
        }
        if (cell != start) {
            Voxel v = voxels[voxelIndex(world)];
            if (v.stamp == now) {
                uint id = v.type & 255u;
                if (id >= 11u && id <= 13u) {   // torch-sized emitters
                    float bt; vec3 bn;
                    if (boxHit(ro, inv, vec3(cell) + vec3(0.35, 0.0, 0.35), vec3(cell) + vec3(0.65, 0.7, 0.65), bt, bn)) {
                        shadeVoxel(v, ro + rd * bt, bt, bn, h); return true;
                    }
                } else if (id == 2u) {
                    Hit g; shadeVoxel(v, ro + rd * t, t, n, g);
                    through *= mix(vec3(1.0), g.albedo, 0.35);
                } else if (id != 3u || rand() < 0.65) {
                    shadeVoxel(v, ro + rd * t, t, n, h); return true;
                }
            }
        }
        if (side.x < side.y && side.x < side.z) { t = side.x; side.x += delta.x; cell.x += stp.x; n = vec3(-stp.x, 0, 0); }
        else if (side.y < side.z) { t = side.y; side.y += delta.y; cell.y += stp.y; n = vec3(0, -stp.y, 0); }
        else { t = side.z; side.z += delta.z; cell.z += stp.z; n = vec3(0, 0, -stp.z); }
    }
    through = vec3(0);   // ran out of steps: treat as occluded (no cave leaks)
    return false;
}
// Radiance leaving a voxel hit: sun (shadow map), emission and an ambient estimate.
vec3 shadeHit(Hit h, vec3 g, float skyAccess) {
    vec3 scene = g - cameraPositionFract;
    float nl = max(dot(h.n, lightDir()), 0.0);
    vec3 c = h.emission;
    if (nl > 0.0) c += h.albedo / PI * sunIrradiance() * nl * sunShadow(scene, h.n, 1) * cloudShadow(scene + cameraPosition);
    return c;
}
