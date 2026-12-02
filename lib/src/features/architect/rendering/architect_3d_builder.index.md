# Architect3dBuilder reference map

| Method or tag | Responsibility |
| --- | --- |
| `buildProjectMeshAsync` | Prepares specialized wall solids before scene assembly. |
| `buildProjectMesh` | Builds preview or projection geometry and maps triangles to source elements. |
| `[TAG:ARCH_3D_FINISHES]` | Applies optional interactive finishes to wall faces, the top of slabs and roof coverings through `Architect3dFinishes`. |
| `joinedRoofs` | Runs the ordinary projection roof shell pass for trimmed volumes and grouped slopes with shared edges. |
| `[TAG:ROOF_DIAGONAL_TIMBER]` | Builds hip and valley beams through `ArchitectRoofFraming`, splits triangle ownership between adjoining slopes and omits internal seam faces. |
| `buildRoofBody` | Builds closed per-roof bodies for BIM exchange using the same framing layout. |
| `_buildRoofMesh` | Builds roof layers and timber, including the rafter solids from the shared layout. |
| `_appendLandscape3D` | Adds landscape elements and optionally maps the composite terrain faces to their source boundaries, pads, or surface. Resolves pathway stair landings before meshing and clips terrain below stepped paving. |

`[TAG:ROOF_FRAMING_SECTIONS]` in `architect_roof_geometry.dart` uses the same beam and rafter solids for section cuts.
