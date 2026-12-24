BedrockStyle RT v4 - Iris shader pack (SSBO voxels, path traced GI, no compute, no custom images)

Install: put the zip in .minecraft/shaderpacks and select it in Iris (Iris 1.7 or newer).
A labPBR resource pack is needed for real normal / height / metal / emission maps.

Status: all programs compile and link on Mesa (OpenGL 4.5 compatibility). NOT yet run in Minecraft.

Design
- Sun shadows: 2D shadow map with PCSS soft penumbra and coloured translucency.
- Voxels: 128x64x128 blocks around the camera, written by fragment shaders in the shadow pass (25 MB SSBO).
  The shadow pass only submits the geometry; the shadow map itself is not voxelized.
- GI: voxel path tracing (sky, sun bounce, emissive), temporal + a-trous denoise, half resolution.
- Reflections and water: voxel ray traced (no screen-space reflections). Refraction is screen-space.

Known limits
- Entities and the player are not in the voxel grid, so they are not reflected and cast no GI.
- Slabs, stairs, fences etc. are full cubes to the ray tracer. Plants are skipped.
- Voxel normals are face normals. Hit materials use block-type defaults, not specular maps.
- Glass/water seen through other glass is not layered. Overworld is the tuned dimension.
- The dense grid is not sparse; 8x8x8 bricks only speed up empty space.
- Adaptive ray count is not implemented.
