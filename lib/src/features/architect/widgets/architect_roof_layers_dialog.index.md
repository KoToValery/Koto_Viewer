# Architect roof properties reference map

| Method or tag | Responsibility |
| --- | --- |
| `_shape`, `_layers`, `_details` | Build the geometry, assembly and details tabs. |
| `[TAG:ARCH_ROOF_TEXTURES]` | Offers visual finishes for an existing roof plane. The existing scope applies the finish to the selected plane or roof group. |
| `_changes`, `_result` | Create the field patch used by the preview and save callbacks. |
| `_preview`, `_construction` | Display the construction preview. |
| `_save` | Validates the draft and passes it to the workspace. The workspace applies `ApplyArchitectRoofSettings` through command history. |
