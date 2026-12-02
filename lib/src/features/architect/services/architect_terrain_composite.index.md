# ArchitectTerrainComposite reference map

| Method or tag | Responsibility |
| --- | --- |
| `createSampler`, `evaluateFinalElevationAt` | Read existing or finished terrain elevations. |
| `_buildPlan` | Builds the existing terrain, proposed host, isolated pads and their seams. |
| `[TAG:TERRAIN_COMPOSITE_SOURCES]`, `buildCompositeMesh3D` | Builds the unified 3D surface and optionally maps faces to terrain boundaries, pads and retaining-wall copings. |
| `sliceCompositeProfiles` | Projects the terrain into a facade or section profile. |
