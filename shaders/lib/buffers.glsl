const ivec3 VOXEL_SIZE = ivec3(128, 64, 128);
const ivec3 BRICK_GRID = ivec3(16, 8, 16);
struct Voxel { uint stamp; uint type; uint uvTop; uint tintTop; uint uvSide; uint tintSide; };
layout(std430, binding = 0) VOXEL_ACCESS buffer VoxelData { Voxel voxels[]; };
layout(std430, binding = 1) VOXEL_ACCESS buffer BrickData { uint bricks[]; };
int voxelIndex(ivec3 b) { ivec3 w = b & (VOXEL_SIZE - 1); return w.x + VOXEL_SIZE.x * (w.z + VOXEL_SIZE.z * w.y); }
int brickIndex(ivec3 b) { ivec3 w = (b >> 3) & (BRICK_GRID - 1); return w.x + BRICK_GRID.x * (w.z + BRICK_GRID.z * w.y); }
uint frameStamp() { return uint(frameCounter) + 1u; }
