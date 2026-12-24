# Bedrock RTX look - Iris shader v3

2D shadow map sun shadows, SSBO voxel ray traced GI and reflections, sky and sun colour from RTX data files.
Box clouds from the vanilla cloud map, biome-coloured water, no vanilla fog.
OpenGL 4.3+, no compute shaders, no custom images. Iris 1.7+.

Install: put the release zip in `shaderpacks` (do not extract).

Status: compiles and links on Mesa OpenGL 4.5. Not yet tested in Minecraft.

Limits: entities are not in reflections or GI; slabs/stairs are full cubes to the ray tracer.
