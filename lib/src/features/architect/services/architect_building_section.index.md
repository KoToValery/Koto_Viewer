# Architect Building Section — Reference & Navigation Map
> **Path**: `lib/src/features/architect/services/architect_building_section.dart`
> **Primary class**: `ArchitectBuildingSection`
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols and behavior in the current source with `rg -n`.

## 1. How to use this map

1. Use this map to locate section slicing, elevation projection, or constructive junction logic.
2. Search the current Dart source, for example: `rg -n "\[TAG:SPANDREL_INFILL\]|_findCutOpeningsOnWall|ArchitectBuildingSection" lib/src/features/architect/services/architect_building_section.dart`.
3. Inspect the actual implementation in `ArchitectBuildingSection.build` and related roof/slab/wall helpers before modifying section geometry or hatching rules.

## 2. Source section registry

| Source anchor / topic | Responsibility |
| --- | --- |
| `ArchitectSectionRegion` | Section cut region bounds and orientation data |
| `[TAG:SECTION_DRAWING_REGIONS]` | `effectiveHatch` and `drawingRegions` share material contours only when cut weights match. See `[TAG:SECTION_PLOT_STYLE]` in `architect_building_sections_screen.dart` for the painter shared by the workspace and `ArchitectDrawingPublisher`. |
| `ArchitectBuildingSection` | Main section and elevation builder (`build(...)`) |
| `_appendLandscapeCutRegions` | Uses resolved pathway landings and vertical riser breaks from `ArchitectPathwayGeometry.buildSectionPaths`. |
| `[TAG:SECTION_PAD_PROFILES]` | Open paths for exposed flat pad spans, keyed by terrain boundary ID. Station offsets and view reflection match the drawn terrain. The projection editor uses these paths for selection and elevation edits. |
| Roof framing | `ArchitectRoofFraming` builds hip and valley timber and paired rafter layouts. `[TAG:ROOF_FRAMING_SECTIONS]` in `architect_roof_geometry.dart` slices the same solids that `[TAG:ROOF_DIAGONAL_TIMBER]` in `architect_3d_builder.dart` renders. |
| Ridge ends | `[TAG:ROOF_RIDGE_END_SECTIONS]` supplies general-section profiles and local projection exclusions. `forView` reflects the exclusions and the stepped builders shift them before `[TAG:SECTION_PLOT_STYLE]` clips the projected strokes. |
| `cutMasks` in `ArchitectBuildingSection.build` | Triangulates cut contours for projection occlusion. Roof masks preserve the short end edges of thin layers. |
| `[TAG:SPANDREL_INFILL]` | Continuous drop beams, RC lintels, and aerated concrete infill |
| `[TAG:TIE_BEAMS]` | Intermediate RC tie beams on tall masonry walls |
| `_findCutOpeningsOnWall` | Cut window/door aperture detection and frame section profiles |

## 3. Structural scheme behaviors to verify in source

- **Flat slab**: Masonry openings receive RC lintels and aerated concrete spandrel infill up to the slab underside.
- **Beam & slab**: Exterior walls receive continuous perimeter drop beams under the upper slab plus lintels/infill where needed.
- **Timber joist floors** (round-log / stud-frame schemes): Intermediate floors resolve to timber joist assemblies instead of RC slabs.
- **Sandwich panels**: Industrial walls on ground slabs receive elevated RC plinth curbs, horizontal DPC, and starter profile flashing.
- **Intermediate RC tie beams**: Tall masonry walls receive intermediate concrete tie beams per Eurocode height steps (`[TAG:TIE_BEAMS]`).

Ceiling section spans use `ArchitectCeilingGeometry.sectionIntervals` with the owning storey so placed ceiling openings cut the suspended assembly.
