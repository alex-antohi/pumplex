# VOXELS: the voxel file the live renderer draws

`<Body>_voxels.bin` (+ `<Body>_voxels.json`) holds the SURFACE faces of the lifter's parts: one entry per visible voxel face (a unit quad of the blend's mesh), with its colour code and smooth normals.
M04: 48 400 faces, 823 KB raw, 322 KB gzip. Parts are in REST pose; the renderer moves them with the fk matrices.

## VOX1 binary (little endian)

```
"VOX1"                      4 bytes
nparts u16, npalette u16
palette                     npalette x (r g b) u8
part table                  nparts x { name char[16] (zero padded), origin f32 x3, nfaces u32 }      32 bytes each
then, structure of arrays, each array PART AFTER PART (part order of the table):
  ix, iy, iz   u8 each      lower corner of the face, voxels from the part origin
  dir          u8           bits 0-2: 2*axis + (0 if the face looks to +axis else 1); axis 0 x, 1 y, 2 z.   bit 3: DETAIL colour (not the mid tone of its ladder)
  col          u8           palette index
  nrm          i8 x 12      the 4 corner normals (x y z) times 127, corner order (a0 b0) (a1 b0) (a1 b1) (a0 b1) with (a, b) the two other axes in ascending order
```
World position of a corner = part.origin + (ix, iy, iz) + the corner offset; the world is the lifter frame (X right, Y toward the back, Z up, the face looks to -Y, 1 unit = 1 art pixel).

## JSON
`palette` (same as in the bin), `parts` [{ name, blend_object, fk_part, origin, faces, offset, extent }] (`fk_part` = the fk.py part that moves it), `look` (light direction, ambient 0.2, sun 0.8, thresholds, up_min, ink,
the five colour ladders { ladder, mid, tone_idx } and the canvas: 160 x 160 px, world x -80..80, z 7..-153), `colours_not_in_a_ladder`.

## Export a body from a .blend

```
"%LOCALAPPDATA%\Programs\Blender\blender-5.3.1-windows-x64\blender.exe" -b -P export_voxels.py -- <blend path> [name]
```
e.g. `-- ..\..\pilot\F44_FLAT\lifter_base4_F44.blend` writes `F44_voxels.bin/.json` here. Works for base3 (chest + belly objects) and base4 (one `M04_torso`). The ladders come from the `art.json` next to the blend.
Check no other Blender runs first (one at a time). The blend's parts must have no rotation/scale on the object matrix, 4-corner faces on integer lattice points, and a `col` vertex-colour attribute.
