# Architect roof painter helper

| Anchor | Methods | Related code |
| --- | --- | --- |
| `[TAG:ROOF_SUPPORT_UNDERLAY]` | `drawSupportingWallUnderlay`, `_buildSupportOutlines`, `supportingWallGuidesOf` | `Architect2dPainter` paints the highest wall storey's facade and masonry core below Roof Lines. `ArchitectWallNetwork.body` uses the original wall references and core face offsets to join corners. `ArchitectSnapGeometry` shares the separate drafting guides. |
| `[TAG:ROOF_DRAFT_PREVIEW]` | `paintDraftRoof` | `Architect2dPainter` passes the active roof tool's draft for display without editing the model. |
