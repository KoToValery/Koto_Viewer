// === SECTION: [SEC-00-TOC] TABLE OF CONTENTS ===
// [SEC-01-REGIONS] ArchitectSectionRegion data class
//   --- SUBSECTION: [TAG:SECTION_DRAWING_REGIONS] Material contours and cut lineweights ---
// [SEC-02-ROOF_MAT] Roof member materials to SlabMaterial
// [SEC-03-BUILD_MAIN] ArchitectBuildingSection.build
//   --- SUBSECTION: [TAG:SPANDREL_INFILL] Window Spandrel Aerated Concrete Infill ---
//   --- SUBSECTION: [TAG:TIE_BEAMS] Intermediate RC Tie Beams on Tall Masonry Walls ---
// [SEC-04-ELEVATION] Elevation line projection & hidden lines
// [SEC-05-OPENINGS] Opening cut analyzer & profiles
// [SEC-06-DATA] Helper data structures

import 'architect_drain_surface.dart';
import 'architect_stair_floor_contact.dart';
import '../models/architect_hatch_pattern.dart';
import '../models/architect_wall_type.dart';
import 'architect_section_junctions.dart';
import '../rendering/architect_roof_drainage_mesh.dart';
import '../rendering/architect_section_hatch.dart';
import 'dart:math' as math;
import 'dart:ui';
import '../rendering/architect_mesh_section.dart';
import 'dart:typed_data';
import '../../dxf_3d_viewer/models/mesh_3d.dart';
import '../models/architect_elements.dart';

import '../models/architect_project.dart';
import '../models/architect_section.dart';
import '../models/architect_section_visibility.dart';
import '../models/architect_elevation.dart';
import '../models/architect_slab_assembly.dart';
import '../rendering/architect_stair_mesh.dart';
import '../rendering/architect_path_solid.dart';
import '../rendering/architect_wall_solids.dart';
import '../rendering/architect_railing_geometry.dart';
import 'architect_roof_geometry.dart';
import 'architect_terrain_composite.dart';
import 'architect_pathway_geometry.dart';
import 'architect_slab_geometry.dart';
import 'architect_ceiling_geometry.dart';
import 'architect_stair_section.dart';
import '../models/architect_wall.dart';
import 'architect_building_elevation.dart';
import 'component_geometry_cache.dart';
import 'component_library_service.dart';
import 'architect_service_geometry.dart';
import 'architect_decorative_geometry.dart';

// ============================================================================
// MASTER ARCHITECT BUILDING SECTION LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_building_section.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-00-TOC]     [TAG:SECTION_DRAWING_REGIONS] Material contours and cut lineweights
//   ↳ [SUB]        [TAG:SPANDREL_INFILL] Window Spandrel Aerated Concrete Infill
//   ↳ [SUB]        [TAG:TIE_BEAMS] Intermediate RC Tie Beams on Tall Masonry Walls
//   ↳ [SUB]        [TAG:SECTION_DRAWING_REGIONS] Material contours and cut lineweights
//   ↳ [SUB]        [TAG:SPANDREL_INFILL] Continuous Drop Beams, RC Lintels & Aerated Concrete Infill
//   ↳ [SUB]        [TAG:TIE_BEAMS] Intermediate RC Tie Beams on Tall Masonry Walls (Eurocode 6 / 8: H >
//   ↳ [SUB]        [TAG:SECTION_PAD_PROFILES] Pickable flat pad profiles
// ============================================================================


class ArchitectSectionRegion {
  final String sourceId;
  String get slabId => sourceId;
  String get wallId => sourceId;
  final SlabMaterial material;
  final Path path;
  final bool slab;
  final bool roof;
  final bool ceiling;
  final bool structural;
  final List<Offset>? timberCrossSectionPolygon;
  final Color? customFillColor;
  final ArchitectHatchPattern? hatchPattern;
  final bool drawHatch;
  final bool mergeOutline;
  final bool occludesProjection;

  const ArchitectSectionRegion(
    this.sourceId,
    this.material,
    this.path, {
    this.slab = false,
    this.roof = false,
    this.ceiling = false,
    this.structural = false,
    this.timberCrossSectionPolygon,
    this.customFillColor,
    this.hatchPattern,
    this.drawHatch = true,
    this.mergeOutline = true,
    this.occludesProjection = true,
  });

  ArchitectHatchPattern? get effectiveHatch =>
      drawHatch ? hatchPattern ?? ArchitectSectionHatch.slab(material) : null;
}

class ArchitectBuildingSection {
  static final _drawingCache = Expando<List<ArchitectSectionRegion>>();
  static final _elementPathCache = Expando<Map<String, Path>>();
  static final _projectionRequests =
      Expando<
        ({
          List<List<Offset>> masks,
          Set<String> openingIds,
          Map<String, Path> apertures,
        })
      >();
  final List<ArchitectSectionRegion> regions;
  final Rect bounds;
  final Map<String, Path> roofProfiles;
  final List<Rect> ridgeEndProjectionExclusions;
  final bool viewCoordinates;

  /// Visible surfaces behind the cut, already masked by cut solids. These are
  /// projection lines only: they must never acquire section hatching.
  final ArchitectBuildingElevation? background;
  final Path? existingTerrainLine;
  final Path? proposedTerrainLine;
  final Path? proposedTerrainHatchBand;
  final Map<String, Path> padProfiles;
  const ArchitectBuildingSection(
    this.regions,
    this.bounds, {
    this.roofProfiles = const {},
    this.ridgeEndProjectionExclusions = const [],
    this.background,
    this.viewCoordinates = false,
    this.existingTerrainLine,
    this.proposedTerrainLine,
    this.proposedTerrainHatchBand,
    this.padProfiles = const {},
  });

  /// The model keeps legacy station coordinates. Only the view is reflected,
  /// preserving arrows, saved cut locations and associations in existing files.
  ArchitectBuildingSection forView(ArchitectSection cut) {
    if (viewCoordinates) return this;
    Offset point(Offset p) => Offset(cut.length - p.dx, p.dy);
    Rect box(Rect b) => Rect.fromLTRB(
      cut.length - b.right,
      b.top,
      cut.length - b.left,
      b.bottom,
    );
    final matrix = Float64List.fromList([
      -1,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      1,
      0,
      cut.length,
      0,
      0,
      1,
    ]);
    Path path(Path p) => p.transform(matrix);
    final bg = background;
    return ArchitectBuildingSection(
      [
        for (final r in regions)
          ArchitectSectionRegion(
            r.sourceId,
            r.material,
            path(r.path),
            slab: r.slab,
            roof: r.roof,
            ceiling: r.ceiling,
            structural: r.structural,
            timberCrossSectionPolygon: r.timberCrossSectionPolygon
                ?.map(point)
                .toList(),
            customFillColor: r.customFillColor,
            hatchPattern: r.hatchPattern,
            drawHatch: r.drawHatch,
            mergeOutline: r.mergeOutline,
            occludesProjection: r.occludesProjection,
          ),
      ],
      box(bounds),
      ridgeEndProjectionExclusions: ridgeEndProjectionExclusions
          .map(box)
          .toList(),
      viewCoordinates: true,
      roofProfiles: {
        for (final e in roofProfiles.entries) e.key: path(e.value),
      },
      padProfiles: {
        for (final e in padProfiles.entries) e.key: path(e.value),
      },
      background: bg == null
          ? null
          : ArchitectBuildingElevation(
              bg.faces.map(path).toList(),
              box(bg.bounds),
              elementPaths: {
                for (final e in bg.elementPaths.entries) e.key: path(e.value),
              },
              operations: [
                for (final op in bg.operations)
                  (lines: path(op.lines), clip: path(op.clip)),
              ],
            ),
      existingTerrainLine: existingTerrainLine == null
          ? null
          : path(existingTerrainLine!),
      proposedTerrainLine: proposedTerrainLine == null
          ? null
          : path(proposedTerrainLine!),
      proposedTerrainHatchBand: proposedTerrainHatchBand == null
          ? null
          : path(proposedTerrainHatchBand!),
    );
  }

  // --- SUBSECTION: [TAG:SECTION_DRAWING_REGIONS] Material contours and cut lineweights ---
  /// Ownership stays in [regions] for picking. Matching materials and cut
  /// weights share one contour across vertical bands and wall junctions.
  List<ArchitectSectionRegion> get drawingRegions =>
      _drawingCache[this] ??= _mergeDrawingRegions();
  List<ArchitectSectionRegion> _mergeDrawingRegions() {
    final result = <ArchitectSectionRegion>[],
        indices =
            <(SlabMaterial, int?, bool, ArchitectHatchPattern?, bool), int>{};
    for (final region in regions) {
      if (region.roof ||
          region.timberCrossSectionPolygon != null ||
          !region.mergeOutline) {
        result.add(region);
        continue;
      }
      final isMonolithicShared =
          region.material == SlabMaterial.concrete ||
          region.material == SlabMaterial.xps;
      final effectiveHatch = region.effectiveHatch;
      final key = (
            region.material,
            isMonolithicShared ? null : region.customFillColor?.toARGB32(),
            isMonolithicShared ? true : region.slab,
            effectiveHatch,
            region.structural,
          ),
          index = indices[key];
      if (index == null) {
        indices[key] = result.length;
        result.add(region);
        continue;
      }
      final previous = result[index];
      result[index] = ArchitectSectionRegion(
        previous.sourceId,
        previous.material,
        Path.combine(PathOperation.union, previous.path, region.path),
        slab: previous.slab || region.slab,
        structural: previous.structural,
        customFillColor: previous.customFillColor,
        hatchPattern: previous.hatchPattern ?? effectiveHatch,
        drawHatch: previous.drawHatch,
        occludesProjection: previous.occludesProjection,
      );
    }
    return result;
  }

  Map<String, Path> get elementPaths =>
      _elementPathCache[this] ??= _buildElementPaths();

  Map<String, Path> _buildElementPaths() {
    final operands = <String, List<Path>>{
      for (final entry
          in background?.elementPaths.entries ?? <MapEntry<String, Path>>[])
        entry.key: [entry.value],
    };
    for (final region in regions) {
      (operands[region.sourceId] ??= []).add(region.path);
    }
    return Map.unmodifiable({
      for (final entry in operands.entries)
        entry.key: ArchitectMeshSection.unionPaths(entry.value),
      ...padProfiles,
    });
  }

  static SlabMaterial _mapRoofMaterial(ArchitectRoofMaterial? mat) =>
      switch (mat) {
        ArchitectRoofMaterial.clayTiles ||
        ArchitectRoofMaterial.concreteTiles ||
        ArchitectRoofMaterial.bitumenShingles ||
        ArchitectRoofMaterial.metalSeam => SlabMaterial.tile,
        ArchitectRoofMaterial.timberBoarding ||
        ArchitectRoofMaterial.osb => SlabMaterial.parquet,
        ArchitectRoofMaterial.breathableMembrane =>
          SlabMaterial.breathableMembrane,
        ArchitectRoofMaterial.vapourBarrier => SlabMaterial.vapourBarrier,
        ArchitectRoofMaterial.mineralWool => SlabMaterial.mineralWool,
        ArchitectRoofMaterial.xps => SlabMaterial.xps,
        ArchitectRoofMaterial.waterproofing => SlabMaterial.waterproofing,
        ArchitectRoofMaterial.slopeScreed => SlabMaterial.screed,
        ArchitectRoofMaterial.rcSlab => SlabMaterial.concrete,
        ArchitectRoofMaterial.plasterboard => SlabMaterial.plasterboard,
        ArchitectRoofMaterial.steel => SlabMaterial.custom,
        ArchitectRoofMaterial.pir => SlabMaterial.roofInsulation,
        null => SlabMaterial.custom,
      };

  static Color? _roofMemberColor(ArchitectRoofSectionMember member) {
    if (member.kind == ArchitectRoofMemberKind.metalFlashing) {
      return const Color(0xFF37474F);
    }
    if (member.drawTimberDiagonals) {
      return const Color(0xFFD7A86E);
    }
    return switch (member.material) {
      ArchitectRoofMaterial.clayTiles => const Color(0xFFC85A32),
      ArchitectRoofMaterial.concreteTiles => const Color(0xFF7E848C),
      ArchitectRoofMaterial.metalSeam => const Color(0xFF607D8B),
      ArchitectRoofMaterial.bitumenShingles => const Color(0xFF5D4037),
      ArchitectRoofMaterial.timberBoarding ||
      ArchitectRoofMaterial.osb => const Color(0xFFCFA16B),
      ArchitectRoofMaterial.breathableMembrane => const Color(0xFF29B6F6),
      ArchitectRoofMaterial.vapourBarrier => const Color(0xFFFFB300),
      ArchitectRoofMaterial.mineralWool => const Color(0xFFAED581),
      ArchitectRoofMaterial.xps => const Color(0xFF80DEEA),
      ArchitectRoofMaterial.waterproofing => const Color(0xFF37474F),
      ArchitectRoofMaterial.slopeScreed => const Color(0xFFB0BEC5),
      ArchitectRoofMaterial.rcSlab => null,
      ArchitectRoofMaterial.plasterboard => const Color(0xFFECEFF1),
      ArchitectRoofMaterial.steel => const Color(0xffeeeeee),
      ArchitectRoofMaterial.pir => const Color(0xfffafafa),
      null => null,
    };
  }

  static ArchitectBuildingSection build(
    ArchitectProject project,
    ArchitectSection cut, {
    bool includeProjection = true,
  }) {
    if (cut.steps.isNotEmpty) {
      final regions = <ArchitectSectionRegion>[];
      final profiles = <String, List<Path>>{};
      final faces = <Path>[];
      final paths = <String, List<Path>>{};
      final operations = <({Path lines, Path clip})>[];
      final existingTerrainCombined = Path();
      final proposedTerrainCombined = Path();
      final proposedHatchCombined = Path();
      final padProfiles = <String, Path>{};
      final ridgeEndProjectionExclusions = <Rect>[];
      Rect? bounds;
      for (final s in cut.segments) {
        final depth = cut.viewDepth == null ? null : cut.viewDepth! - s.offset;
        if (depth != null && depth <= 0) continue;
        final part = build(
          project,
          cut.copyWith(
            start: s.start,
            end: s.end,
            steps: const [],
            details: const [],
            viewDepth: depth,
          ),
        );
        final shift = Offset(s.station, 0);
        ridgeEndProjectionExclusions.addAll(
          part.ridgeEndProjectionExclusions.map((rect) => rect.shift(shift)),
        );
        if (part.existingTerrainLine != null) {
          existingTerrainCombined.addPath(part.existingTerrainLine!, shift);
        }
        if (part.proposedTerrainLine != null) {
          proposedTerrainCombined.addPath(part.proposedTerrainLine!, shift);
        }
        if (part.proposedTerrainHatchBand != null) {
          proposedHatchCombined.addPath(part.proposedTerrainHatchBand!, shift);
        }
        for (final e in part.padProfiles.entries) {
          (padProfiles[e.key] ??= Path()).addPath(e.value, shift);
        }
        for (final r in part.regions) {
          regions.add(
            ArchitectSectionRegion(
              r.sourceId,
              r.material,
              r.path.shift(shift),
              slab: r.slab,
              roof: r.roof,
              structural: r.structural,
              customFillColor: r.customFillColor,
              hatchPattern: r.hatchPattern,
              drawHatch: r.drawHatch,
              mergeOutline: r.mergeOutline,
              occludesProjection: r.occludesProjection,
              timberCrossSectionPolygon: r.timberCrossSectionPolygon
                  ?.map((p) => p + shift)
                  .toList(),
            ),
          );
        }
        void merge(Map<String, List<Path>> target, Map<String, Path> source) {
          for (final e in source.entries) {
            (target[e.key] ??= []).add(e.value.shift(shift));
          }
        }

        merge(profiles, part.roofProfiles);
        merge(paths, part.background?.elementPaths ?? {});
        faces.addAll(part.background?.faces.map((p) => p.shift(shift)) ?? []);
        operations.addAll([
          for (final op
              in part.background?.operations ?? <({Path lines, Path clip})>[])
            (lines: op.lines.shift(shift), clip: op.clip.shift(shift)),
        ]);
        bounds =
            bounds?.expandToInclude(part.bounds.shift(shift)) ??
            part.bounds.shift(shift);
      }
      final box = bounds ?? Rect.fromLTWH(0, 0, cut.length, 3);
      return ArchitectBuildingSection(
        regions,
        box,
        ridgeEndProjectionExclusions: ridgeEndProjectionExclusions,
        roofProfiles: {
          for (final e in profiles.entries)
            e.key: ArchitectMeshSection.unionPaths(e.value),
        },
        background: ArchitectBuildingElevation(
          faces,
          box,
          elementPaths: {
            for (final e in paths.entries)
              e.key: ArchitectMeshSection.unionPaths(e.value),
          },
          operations: operations,
        ),
        existingTerrainLine: existingTerrainCombined,
        proposedTerrainLine: proposedTerrainCombined,
        proposedTerrainHatchBand: proposedHatchCombined,
        padProfiles: padProfiles,
      );
    }
    final visibility = cut.visibility.resolved(project.sectionVisibility);
    final regions = <ArchitectSectionRegion>[];
    final highPriorityCutouts = <Path>[];
    final roofWallCapCutouts = <Path>[];
    final roofProfiles = <String, Path>{};
    final ridgeEndProjectionExclusions = <Rect>[];
    final cutOpeningIds = <String>{};
    final cutOpeningAperturePaths = <String, Path>{};
    final extraCutMaskPaths = <Path>[];

    // 1. Pre-build roof section slices per storey
    final storeyRoofSlices = <String, List<ArchitectRoofSectionSlice>>{};
    for (final floor in project.storeys) {
      final lowerFloor = ArchitectRoofGeometry.supportingWallStorey(
        project,
        floor,
      );
      final slices = ArchitectRoofGeometry.buildSectionSlices(
        project: project,
        storey: floor,
        sectionLine: cut,
        lowerStorey: lowerFloor,
        simplifyRidgeEnds: true,
      );
      if (slices.isNotEmpty) {
        storeyRoofSlices[floor.id] = slices;
        for (final s in slices) {
          ridgeEndProjectionExclusions.addAll(s.ridgeEndProjectionExclusions);
          highPriorityCutouts.add(s.envelopePath);
          final capTop = s.bottomProfile.isEmpty
              ? 1e4
              : s.bottomProfile.map((p) => p.dy).reduce(math.max) + 0.5;
          for (final cap in s.wallCapIntervals) {
            roofWallCapCutouts.add(
              Path()..addRect(
                Rect.fromLTRB(cap.fromS, cap.maxWallZ, cap.toS, capTop),
              ),
            );
          }
          final roof = floor.roofs.firstWhere((r) => r.id == s.roofId);
          if (s.bottomProfile.length >= 2) {
            final a = s.bottomProfile.first, b = s.bottomProfile.last;
            (roofProfiles[s.roofId] ??= Path()).addPolygon([
              a,
              b,
              Offset(
                b.dx,
                floor.elevation + roof.topElevationAt(cut.pointAt(b.dx)),
              ),
              Offset(
                a.dx,
                floor.elevation + roof.topElevationAt(cut.pointAt(a.dx)),
              ),
            ], true);
          }
        }
      }
    }

    // 2. Analyze Cut Walls & Build Symbiotic Slab + Foundation + Wall-Base Junctions
    final cutWalls = ArchitectSectionJunctions.analyzeCutWalls(project, cut);
    final cutWallByWallId = {for (final cw in cutWalls) cw.wall.id: cw};
    final junctionPlan =
        ArchitectSectionJunctions.buildSlabAndFoundationJunctions(
          project: project,
          cut: cut,
          cutWalls: cutWalls,
        );
    regions.addAll(junctionPlan.slabAndFoundationRegions);
    regions.addAll(junctionPlan.wallDetailRegions);
    /*
    for (final floor in project.storeys) {
      for (final slab in floor.slabs) {
        final spans = ArchitectSlabGeometry.intervals(floor, slab, cut, project: project);
        for (final surface in ArchitectSlabGeometry.surfaces(
          project,
          floor,
          slab,
        )) {
          final path = Path();
          for (final (a, b) in spans) {
            final pa = cut.pointAt(a), pb = cut.pointAt(b);
            path.addPolygon([
              Offset(a, surface.topAt(pa)),
              Offset(b, surface.topAt(pb)),
              Offset(b, surface.bottomAt(pb)),
              Offset(a, surface.bottomAt(pa)),
            ], true);
          }
          if (spans.isNotEmpty) {
            highPriorityCutouts.add(path);
            regions.add(
              ArchitectSectionRegion(
                slab.id,
                surface.layer.material,
                path,
                slab: true,
              ),
            );
          }
        }
      }
    }

    */
    Path? sliceMesh(
      List<Triangle3D> tris, {
      double endpointTolerance = 1e-6,
      bool exact = false,
    }) {
      if (exact) {
        final path = ArchitectMeshSection.verticalClipped(
          tris,
          cut.start,
          cut.axis,
          cut.length,
        );
        return path.getBounds().isEmpty ? null : path;
      }
      final section = ArchitectStairSection.build(
        [StairSolid(StairSolidMaterial.concrete, tris)],
        cut.start,
        cut.axis,
        endpointTolerance: endpointTolerance,
      );
      final path = section.regions[StairSolidMaterial.concrete];
      if (path == null) return null;
      final clipped = Path.combine(
        PathOperation.intersect,
        path,
        Path()..addRect(Rect.fromLTRB(0, -1e6, cut.length, 1e6)),
      );
      return clipped.getBounds().isEmpty ? null : clipped;
    }

    // 3. Build Walls, Columns, Beams, Stairs — trimming walls against roofs and slabs
    for (final floor in project.storeys) {
      final activeRoofSlices = <ArchitectRoofSectionSlice>[
        ...?storeyRoofSlices[floor.id],
        for (final upper in project.storeys)
          if (upper.id != floor.id &&
              ArchitectRoofGeometry.supportingWallStorey(project, upper)?.id ==
                  floor.id)
            ...?storeyRoofSlices[upper.id],
      ]..sort((a, b) => a.fromS.compareTo(b.fromS));

      // Compute max roof underside height on this floor so supporting and gable walls rise to meet the roof underside
      var maxRoofHeightAboveFloor = floor.height;
      for (final slice in activeRoofSlices) {
        for (final pt in slice.bottomProfile) {
          final h = pt.dy - floor.elevation;
          if (h > maxRoofHeightAboveFloor) {
            maxRoofHeightAboveFloor = h;
          }
        }
      }

      final columnCutouts = <Path>[];
      for (final col in floor.columns) {
        final colPath = sliceMesh(
          col.build3D(
            storeyElevation: floor.elevation,
            storeyHeight: floor.height,
          ),
        );
        if (colPath != null) {
          columnCutouts.add(colPath);
          regions.add(
            ArchitectSectionRegion(
              col.id,
              SlabMaterial.concrete,
              colPath,
              structural: true,
            ),
          );
        }
      }

      final wallCutOpeningsByWall = <String, List<_CutOpeningSpan>>{};
      final floorCutOpeningIds = <String>{};
      for (final wall in floor.walls) {
        final cutOps = _findCutOpeningsOnWall(wall, floor.elevation, cut);
        if (cutOps.isNotEmpty) {
          wallCutOpeningsByWall[wall.id] = cutOps;
          for (final op in cutOps) {
            floorCutOpeningIds.add(op.id);
            cutOpeningIds.add(op.id);
          }
        }
      }

      final useCompositions = floor.walls.any(
        (w) =>
            w.hasRailingDesign ||
            w.system.isSpecial ||
            w.layers.isNotEmpty ||
            w.hasInsulation ||
            w.plinth.enabled ||
            w.isCurved,
      );
      final sharedSolids = useCompositions
          ? ArchitectWallSolids.build(
              floor,
              project.wallTypes,
              project: project,
              suppressedOpeningIds: floorCutOpeningIds,
              specialSuppressedOpeningIds: const {},
            )
          : const <ArchitectWallSolid>[];
      for (final wall in floor.walls) {
        for (final part in ArchitectRailingGeometry.components(
          wall,
          storeyElevation: floor.elevation,
          walls: floor.walls,
        )) {
          final path = sliceMesh(part.triangles, exact: true);
          if (path == null || path.getBounds().isEmpty) continue;
          regions.add(
            ArchitectSectionRegion(
              wall.id,
              SlabMaterial.custom,
              path,
              drawHatch: false,
              mergeOutline: false,
              occludesProjection: part.occludesProjection,
              customFillColor: part.occludesProjection
                  ? ArchitectRailingGeometry.metal
                  : const Color(0x00000000),
            ),
          );
        }
        final baseWallHeight = wall.effectiveHeight(floor.height);
        final canExtendToRoof =
            activeRoofSlices.isNotEmpty && !wall.isParapet && wall.clipToRoof;
        final prismHeight = canExtendToRoof
            ? math.max(baseWallHeight, maxRoofHeightAboveFloor)
            : baseWallHeight;

        final sources = <Triangle3D, String>{};
        final wallMesh = wall
            .copyWith(height: prismHeight)
            .build3D(
              storeyElevation: floor.elevation,
              sources: sources,
              includeSolid: !useCompositions,
              resolveComposition: !useCompositions,
              suppressedOpeningIds: floorCutOpeningIds,
            );
        // Each material/height band is a closed solid. Slicing their joined
        // triangle soup makes shared cap edges branch, so contour tracing can
        // discard all but the lowest band (for example a 0.85 m plinth).
        // Intersect the closed solids separately, then unite their 2D regions.
        final materialSections = <ArchitectWallSolid, Path>{};
        final specialSections = <Path>[];
        Path? accumulated;
        void addWallSection(Path? path) {
          if (path == null) return;
          if (wall.system.isSpecial) {
            specialSections.add(path);
            return;
          }
          accumulated = accumulated == null
              ? path
              : Path.combine(PathOperation.union, accumulated!, path);
        }

        if (useCompositions) {
          for (final solid in sharedSolids.where((s) => s.wall.id == wall.id)) {
            final path = sliceMesh(
              solid.triangles,
              exact: wall.system.isSpecial,
            );
            if (path == null) continue;
            materialSections[solid] = path;
            addWallSection(path);
          }
          for (final id in sources.values.toSet()) {
            addWallSection(
              sliceMesh([
                for (final t in wallMesh)
                  if (sources[t] == id) t,
              ]),
            );
          }
        } else {
          accumulated = sliceMesh(wallMesh);
        }
        if (specialSections.isNotEmpty) {
          accumulated = ArchitectMeshSection.unionPaths(specialSections);
        }
        var wallPath = accumulated;
        if (wallPath == null) continue;

        // If extended to meet a sloped roof, clip the wall top to the underside of the roof slices
        // (and to normal storey height outside the roof footprint)
        if (activeRoofSlices.isNotEmpty && !wall.isParapet && wall.clipToRoof) {
          final ceilingClip = Path();
          var cursor = 0.0;
          final normalTop = floor.elevation + baseWallHeight;
          for (final slice in activeRoofSlices) {
            if (slice.fromS > cursor + 1e-4) {
              ceilingClip.addRect(
                Rect.fromLTRB(
                  cursor,
                  floor.elevation - 1.0,
                  slice.fromS,
                  normalTop,
                ),
              );
            }
            if (slice.bottomProfile.length < 2) continue;
            final p0 = slice.bottomProfile.first;
            final p1 = slice.bottomProfile.last;
            ceilingClip.addPolygon([
              Offset(slice.fromS, floor.elevation - 1.0),
              Offset(slice.toS, floor.elevation - 1.0),
              Offset(p1.dx, p1.dy),
              Offset(p0.dx, p0.dy),
            ], true);
            cursor = math.max(cursor, slice.toS);
          }
          if (cursor < cut.length - 1e-4) {
            ceilingClip.addRect(
              Rect.fromLTRB(
                cursor,
                floor.elevation - 1.0,
                cut.length + 1.0,
                normalTop,
              ),
            );
          }
          try {
            wallPath = Path.combine(
              PathOperation.intersect,
              wallPath,
              ceilingClip,
            );
          } catch (_) {}
        }

        // Boolean-subtract overlapping roof envelopes (including Mauerlat & Ridge Purlin),
        // slabs, and concrete columns so zero redundant lines or hatches overlap!
        final preRoofWallPath = wallPath;
        for (final cutout in highPriorityCutouts) {
          try {
            wallPath = Path.combine(
              PathOperation.difference,
              wallPath!,
              cutout,
            );
          } catch (_) {}
        }
        if (preRoofWallPath != null && wallPath != null) {
          try {
            final roofTrimmedMask = Path.combine(
              PathOperation.difference,
              preRoofWallPath,
              wallPath,
            );
            if (!roofTrimmedMask.getBounds().isEmpty) {
              extraCutMaskPaths.add(roofTrimmedMask);
            }
          } catch (_) {}
        }
        if ((!useCompositions || wall.system.isSpecial) &&
            roofWallCapCutouts.isNotEmpty &&
            wallPath != null) {
          final preCapWallPath = wallPath;
          for (final cutout in roofWallCapCutouts) {
            try {
              wallPath = Path.combine(
                PathOperation.difference,
                wallPath!,
                cutout,
              );
            } catch (_) {}
          }
          try {
            final capMask = Path.combine(
              PathOperation.difference,
              preCapWallPath,
              wallPath!,
            );
            if (!capMask.getBounds().isEmpty) {
              extraCutMaskPaths.add(capMask);
            }
          } catch (_) {}
        }
        for (final cutout in [
          ...columnCutouts,
          if (!useCompositions || wall.system.isSpecial) ...[
            ...junctionPlan.wallCoreCutouts,
            ...?junctionPlan.wallBaseDetailCutouts[wall.id],
          ],
        ]) {
          try {
            wallPath = Path.combine(
              PathOperation.difference,
              wallPath!,
              cutout,
            );
          } catch (_) {}
        }

        for (final cutOp
            in wallCutOpeningsByWall[wall.id] ?? const <_CutOpeningSpan>[]) {
          final apertureRect = Rect.fromLTRB(
            cutOp.sMin,
            cutOp.zBottom,
            cutOp.sMax,
            cutOp.zTop,
          );
          final clippedAperture = wall.system.isSpecial
              ? (Path()..addRect(apertureRect))
              : Path.combine(
                  PathOperation.intersect,
                  Path()..addRect(apertureRect),
                  wallPath!,
                );
          if (clippedAperture.getBounds().isEmpty) continue;
          wallPath = Path.combine(
            PathOperation.difference,
            wallPath!,
            clippedAperture,
          );
          extraCutMaskPaths.add(clippedAperture);
          cutOpeningAperturePaths[cutOp.id] = clippedAperture;
          var cleanOpeningSection = _buildCleanOpeningSectionProfile(
            cutOp,
            clippedAperture,
          );
          if (cutOp.isWindow && cutOp.isCrossWallCut) {
            final sill = Path.combine(
              PathOperation.intersect,
              _buildWindowSillSection(cutOp),
              Path()..addRect(Rect.fromLTRB(0, -1e6, cut.length, 1e6)),
            );
            wallPath = Path.combine(PathOperation.difference, wallPath, sill);
            cleanOpeningSection = Path.combine(
              PathOperation.union,
              cleanOpeningSection,
              sill,
            );
          }
          if (!cleanOpeningSection.getBounds().isEmpty) {
            regions.add(
              ArchitectSectionRegion(
                cutOp.id,
                SlabMaterial.tile,
                cleanOpeningSection,
                drawHatch: false,
                customFillColor: cutOp.isWindow
                    ? const Color(0xffffffff)
                    : null,
              ),
            );
          }
        }

        double computeCeilingAt(double s) {
          final zWallBase = floor.elevation + wall.baseOffset;
          final wallH = wall.isSlopedTop
              ? math.max(wall.height, wall.endHeight!)
              : wall.effectiveHeight(floor.height);
          final zWallTop = zWallBase + wallH;
          var zCeil = zWallTop;
          for (final upper in project.storeys) {
            if (upper.elevation >= floor.elevation + 0.1) {
              for (final slab in upper.slabs) {
                final surfaces = ArchitectSlabGeometry.surfaces(
                  project,
                  upper,
                  slab,
                );
                final coreIdx = surfaces.indexWhere(
                  (s) => s.layer.id == 'core',
                );
                if (coreIdx >= 0) {
                  final pt = cut.pointAt(s);
                  final slabBot = surfaces[coreIdx].bottomAt(pt);
                  if ((slabBot - zWallTop).abs() <= 0.35) {
                    zCeil = math.min(zCeil, slabBot);
                  }
                }
              }
            }
          }
          return zCeil;
        }

        // --- SUBSECTION: [TAG:SPANDREL_INFILL] Continuous Drop Beams, RC Lintels & Aerated Concrete Infill ---
        // For exterior walls in beamAndSlab, a continuous reinforced concrete drop beam
        // runs along the entire wall core underneath the upper slab.
        if (project.structuralScheme.isBeamAndSlab &&
            !wall.isInterior &&
            !wall.system.isSpecial &&
            wallPath != null &&
            !wallPath.getBounds().isEmpty) {
          final cw = cutWallByWallId[wall.id];
          final intervals = cw?.coreIntervals ?? [(0.0, cut.length)];
          const tSlab = 0.20;
          final beamDrop = math.max(0.15, project.perimeterBeamDepth - tSlab);

          for (var i = 0; i < intervals.length; i++) {
            final (c0, c1) = intervals[i];
            if (c1 <= c0 + 1e-4) continue;
            final midS = (c0 + c1) * 0.5;
            final zCeiling = computeCeilingAt(midS);
            final zBeamBot = zCeiling - beamDrop;
            if (zCeiling > zBeamBot + 0.01) {
              final beamRect = Rect.fromLTRB(c0, zBeamBot, c1, zCeiling);
              final beamCut = Path.combine(
                PathOperation.intersect,
                wallPath!,
                Path()..addRect(beamRect),
              );
              if (!beamCut.getBounds().isEmpty) {
                wallPath = Path.combine(
                  PathOperation.difference,
                  wallPath,
                  beamCut,
                );
                extraCutMaskPaths.add(beamCut);
                regions.add(
                  ArchitectSectionRegion(
                    '${wall.id}_core_drop_beam_$i',
                    SlabMaterial.concrete,
                    beamCut,
                    slab: true,
                    structural: true,
                  ),
                );
              }
            }
          }
        }

        // --- Automatic RC Lintels (щурцове) & Aerated Concrete Infill Over Openings ---
        // For masonry walls (brick and aerated concrete), every opening receives an RC lintel (h = 14 cm)
        // directly above its head. If in flatSlab or if space remains under the drop beam in beamAndSlab,
        // the remaining vertical spandrel is filled with lightweight aerated concrete.
        if ((wall.coreMaterial == WallCoreMaterial.brick ||
                wall.coreMaterial == WallCoreMaterial.aeratedConcrete) &&
            !wall.system.isSpecial &&
            wallPath != null &&
            !wallPath.getBounds().isEmpty) {
          final cw = cutWallByWallId[wall.id];
          final c0 = cw?.coreIntervals.firstOrNull?.$1;
          final c1 = cw?.coreIntervals.lastOrNull?.$2;

          for (final cutOp
              in wallCutOpeningsByWall[wall.id] ?? const <_CutOpeningSpan>[]) {
            final zHead = cutOp.zTop;
            final sLeft = c0 != null ? math.max(c0, cutOp.sMin) : cutOp.sMin;
            final sRight = c1 != null ? math.min(c1, cutOp.sMax) : cutOp.sMax;
            if (sRight <= sLeft + 1e-4) continue;

            final midS = (cutOp.sMin + cutOp.sMax) * 0.5;
            final zCeiling = computeCeilingAt(midS);
            final isBeam =
                project.structuralScheme.isBeamAndSlab && !wall.isInterior;
            const tSlab = 0.20;
            final beamDrop = math.max(0.15, project.perimeterBeamDepth - tSlab);
            final zTopBoundary = isBeam ? (zCeiling - beamDrop) : zCeiling;

            if (zTopBoundary <= zHead + 0.01) continue;

            // 1. Reinforced concrete lintel (стоманобетонен щурц h = 14 cm)
            // In longitudinal cuts along the wall, lintel bears 15 cm into brickwork on either side.
            final bearing = cw?.isTransverseCut == false ? 0.15 : 0.0;
            final lintelS0 = c0 != null ? math.max(c0, sLeft - bearing) : sLeft;
            final lintelS1 =
                c1 != null ? math.min(c1, sRight + bearing) : sRight;
            final zLintelTop = math.min(zHead + 0.14, zTopBoundary);

            final needSeparateLintel = !isBeam || (zTopBoundary > zHead + 0.16);
            if (needSeparateLintel && zLintelTop > zHead + 0.01) {
              final lintelRect =
                  Rect.fromLTRB(lintelS0, zHead, lintelS1, zLintelTop);
              final lintelCut = Path.combine(
                PathOperation.intersect,
                wallPath!,
                Path()..addRect(lintelRect),
              );
              if (!lintelCut.getBounds().isEmpty) {
                wallPath = Path.combine(
                  PathOperation.difference,
                  wallPath,
                  lintelCut,
                );
                extraCutMaskPaths.add(lintelCut);
                regions.add(
                  ArchitectSectionRegion(
                    '${wall.id}_${cutOp.id}_rc_lintel',
                    SlabMaterial.concrete,
                    lintelCut,
                    slab: true,
                    structural: true,
                  ),
                );
              }
            }

            // 2. Aerated Concrete Infill (above lintel up to beam bottom or flat slab soffit)
            final zInfillBot = needSeparateLintel ? zLintelTop : zHead;
            if (cutOp.isWindow && zTopBoundary > zInfillBot + 0.02) {
              final infillRect =
                  Rect.fromLTRB(sLeft, zInfillBot, sRight, zTopBoundary);
              final infillCut = Path.combine(
                PathOperation.intersect,
                wallPath!,
                Path()..addRect(infillRect),
              );
              if (!infillCut.getBounds().isEmpty) {
                wallPath = Path.combine(
                  PathOperation.difference,
                  wallPath,
                  infillCut,
                );
                extraCutMaskPaths.add(infillCut);
                regions.add(
                  ArchitectSectionRegion(
                    '${wall.id}_${cutOp.id}_aerated_infill',
                    SlabMaterial.aeratedConcrete,
                    infillCut,
                    customFillColor: const Color(0xFFCFD8DC),
                    hatchPattern: ArchitectSectionHatch.wall(
                      ArchitectMaterial.aeratedConcrete,
                    ),
                  ),
                );
              }
            }
          }
        }

        // --- SUBSECTION: [TAG:TIE_BEAMS] Intermediate RC Tie Beams on Tall Masonry Walls (Eurocode 6 / 8: H > 3.00 m) ---
        final activeWallPath = wallPath;
        if ((wall.coreMaterial == WallCoreMaterial.brick ||
                wall.coreMaterial == WallCoreMaterial.aeratedConcrete) &&
            !wall.isParapet &&
            !wall.system.isSpecial &&
            activeWallPath != null &&
            !activeWallPath.getBounds().isEmpty) {
          final zBase = floor.elevation + wall.baseOffset;
          final wallH = wall.isSlopedTop
              ? math.max(wall.height, wall.endHeight!)
              : wall.effectiveHeight(floor.height);
          if (wallH > 3.00) {
            final cw = cutWallByWallId[wall.id];
            final intervals = cw?.coreIntervals ?? [(0.0, cut.length)];
            var step = 1;
            while (true) {
              final zBeltBot = zBase + step * 3.00;
              final zBeltTop = zBeltBot + 0.20;
              if (zBase + wallH - zBeltTop < 0.40) break;
              for (final (c0, c1) in intervals) {
                final beltRect = Rect.fromLTRB(c0, zBeltBot, c1, zBeltTop);
                final clippedBelt = Path.combine(
                  PathOperation.intersect,
                  wallPath ?? activeWallPath,
                  Path()..addRect(beltRect),
                );
                if (!clippedBelt.getBounds().isEmpty) {
                  wallPath = Path.combine(
                    PathOperation.difference,
                    wallPath ?? activeWallPath,
                    clippedBelt,
                  );
                  extraCutMaskPaths.add(clippedBelt);
                  regions.add(
                    ArchitectSectionRegion(
                      '${wall.id}_belt_$step',
                      SlabMaterial.concrete,
                      clippedBelt,
                      slab: true,
                      structural: true,
                    ),
                  );
                }
              }
              step++;
            }
          }
        }

        for (final id in sources.values.toSet()) {
          final opening = sliceMesh([
            for (final t in wallMesh)
              if (sources[t] == id) t,
          ]);
          if (opening == null) continue;
          final clipped = Path.combine(
            PathOperation.intersect,
            opening,
            wallPath!,
          );
          if (clipped.getBounds().isEmpty) continue;
          wallPath = Path.combine(PathOperation.difference, wallPath, clipped);
          final isWindow = wall.windows.any((w) => w.id == id);
          regions.add(
            ArchitectSectionRegion(
              id,
              SlabMaterial.tile,
              clipped,
              drawHatch: false,
              customFillColor: isWindow ? const Color(0xffffffff) : null,
            ),
          );
        }
        if (!wallPath!.getBounds().isEmpty) {
          // Reuse the junction's bearing inference for conventional walls.
          // Stud frames and sandwich panel envelopes are secondary to their supports.
          final bearingCore =
              wall.system.isLog ||
              (!wall.system.isSpecial &&
                  (cutWallByWallId[wall.id]?.isFoundationBearing ?? false));
          if (useCompositions) {
            var remaining = wallPath;
            for (final part in sharedSolids.where(
              (s) => s.wall.id == wall.id,
            )) {
              final raw = materialSections[part];
              if (raw == null) continue;
              // Log courses and casings already own disjoint 3D volumes after
              // their saddle/opening cuts. Repeatedly subtracting each course
              // from a growing 2D remainder retraces every other round profile.
              var region =
                  (wall.system.isSpecial
                  ? ArchitectMeshSection.combine
                  : Path.combine)(
                    PathOperation.intersect,
                    wall.system.isLog ? wallPath : remaining,
                    raw,
                  );
              if (!wall.system.isLog) {
                remaining =
                    (wall.system.isSpecial
                    ? ArchitectMeshSection.combine
                    : Path.combine)(
                      PathOperation.difference,
                      remaining,
                      region,
                    );
              }
              if (!wall.system.isSpecial) {
                final resolved = wall.resolvedLayers;
                final firstCoreIdx = resolved.indexWhere(
                  (l) => l.role == ArchitectLayerRole.core,
                );
                final layerIdx = resolved.indexWhere(
                  (l) => l.id == part.layer.id,
                );
                final isCore = part.layer.role == ArchitectLayerRole.core;
                final isInteriorFinish =
                    part.layer.role == ArchitectLayerRole.finish &&
                    (!wall.isExterior ||
                        (firstCoreIdx >= 0 && layerIdx > firstCoreIdx));
                if (isCore) {
                  if (roofWallCapCutouts.isNotEmpty) {
                    final preCapCore = region;
                    for (final cutout in roofWallCapCutouts) {
                      try {
                        region = Path.combine(
                          PathOperation.difference,
                          region,
                          cutout,
                        );
                      } catch (_) {}
                    }
                    try {
                      final capMask = Path.combine(
                        PathOperation.difference,
                        preCapCore,
                        region,
                      );
                      if (!capMask.getBounds().isEmpty) {
                        extraCutMaskPaths.add(capMask);
                      }
                    } catch (_) {}
                  }
                  for (final cutout in [
                    ...junctionPlan.wallCoreCutouts,
                    ...?junctionPlan.wallBaseDetailCutouts[wall.id],
                  ]) {
                    try {
                      region = Path.combine(
                        PathOperation.difference,
                        region,
                        cutout,
                      );
                    } catch (_) {}
                  }
                } else if (isInteriorFinish) {
                  for (final cutout in junctionPlan.interiorFinishCutouts) {
                    try {
                      region = Path.combine(
                        PathOperation.difference,
                        region,
                        cutout,
                      );
                    } catch (_) {}
                  }
                }
              } else {
                for (final cutout in [
                  ...junctionPlan.wallCoreCutouts,
                  ...?junctionPlan.wallBaseDetailCutouts[wall.id],
                ]) {
                  try {
                    region = ArchitectMeshSection.combine(
                      PathOperation.difference,
                      region,
                      cutout,
                    );
                  } catch (_) {}
                }
              }
              if (region.getBounds().isEmpty) continue;
              final material = switch (part.layer.material) {
                ArchitectMaterial.concrete => SlabMaterial.concrete,
                ArchitectMaterial.aeratedConcrete => SlabMaterial.aeratedConcrete,
                ArchitectMaterial.xps => SlabMaterial.xps,
                ArchitectMaterial.eps => SlabMaterial.floorInsulation,
                ArchitectMaterial.stoneWool => SlabMaterial.mineralWool,
                ArchitectMaterial.timber => SlabMaterial.parquet,
                ArchitectMaterial.tile ||
                ArchitectMaterial.stone => SlabMaterial.tile,
                _ => SlabMaterial.plaster,
              };
              regions.add(
                ArchitectSectionRegion(
                  wall.id,
                  material,
                  region,
                  structural:
                      bearingCore &&
                      part.layer.role == ArchitectLayerRole.core &&
                      !(part.componentId?.startsWith(
                            'construction:${wall.id}:casing_',
                          ) ??
                          false),
                  customFillColor: part.layer.material.color,
                  hatchPattern: ArchitectSectionHatch.wall(part.layer.material),
                  // Each course keeps its seated profile. Uniting tangent log
                  // contours erases shared arcs and leaves numerical slivers.
                  drawHatch:
                      !wall.system.isLog &&
                      part.layer.role != ArchitectLayerRole.finish,
                  mergeOutline: !wall.system.isLog,
                ),
              );
            }
          } else {
            regions.add(
              ArchitectSectionRegion(
                wall.id,
                wall.coreMaterial == WallCoreMaterial.concrete
                    ? SlabMaterial.concrete
                    : SlabMaterial.plaster,
                wallPath,
                structural: bearingCore,
                hatchPattern: ArchitectSectionHatch.core(wall.coreMaterial),
              ),
            );
          }
        }
      }

      for (final roof in floor.roofs) {
        final path = sliceMesh(
          ArchitectRoofDrainageMesh.build(
            project,
            floor,
            roof,
            includeGutters: visibility
                .modeFor(ArchitectSectionCategory.gutters)
                .showsCut,
            includeDownpipes: visibility
                .modeFor(ArchitectSectionCategory.downpipes)
                .showsCut,
            details: false,
          ),
          exact: true,
        );
        if (path != null) {
          regions.add(
            ArchitectSectionRegion(
              roof.id,
              SlabMaterial.custom,
              path,
              customFillColor: const Color(0xffeeeeee),
            ),
          );
        }
      }

      for (final beam in floor.beams) {
        final beamPath = sliceMesh(
          ArchitectStairMesh.beamSolid(beam, floor.elevation).triangles,
        );
        if (beamPath != null) {
          regions.add(
            ArchitectSectionRegion(
              beam.id,
              SlabMaterial.concrete,
              beamPath,
              structural: true,
            ),
          );
        }
      }

      for (final stair in floor.stairs) {
        final body = ArchitectStairMesh.body(
          stair,
          firstRiserBottom: ArchitectStairFloorContact.firstRiserBottom(
            project,
            floor,
            stair,
          ),
        );
        final elevation = Vector3(0, 0, floor.elevation);
        StairSolid atStorey(StairSolid solid) => StairSolid(solid.material, [
          for (final t in solid.triangles)
            Triangle3D(
              v0: t.v0 + elevation,
              v1: t.v1 + elevation,
              v2: t.v2 + elevation,
            ),
        ]);
        final solids = [
          ...body,
          ...ArchitectStairMesh.railings(
            stair,
            storey: floor,
            project: project,
          ),
        ];
        final section = ArchitectStairSection.build(
          solids.map(atStorey).toList(),
          cut.start,
          cut.axis,
        );
        for (final entry in section.regions.entries) {
          var stairPath = Path.combine(
            PathOperation.intersect,
            entry.value,
            Path()..addRect(Rect.fromLTRB(0, -1e6, cut.length, 1e6)),
          );
          if (stairPath.getBounds().isEmpty) continue;
          if (entry.key == StairSolidMaterial.metal &&
              stair.design?.construction == StairConstruction.steel) {
            final steelBody = ArchitectStairSection.build(
              body.map(atStorey).toList(),
              cut.start,
              cut.axis,
            ).regions[StairSolidMaterial.metal];
            if (steelBody != null &&
                steelBody.getBounds().overlaps(stairPath.getBounds())) {
              final cutSteel = Path.combine(
                PathOperation.intersect,
                stairPath,
                steelBody,
              );
              if (!cutSteel.getBounds().isEmpty) {
                regions.add(
                  ArchitectSectionRegion(
                    stair.id,
                    SlabMaterial.custom,
                    cutSteel,
                    structural: true,
                    hatchPattern: ArchitectSectionHatch.preset('metal'),
                  ),
                );
                stairPath = Path.combine(
                  PathOperation.difference,
                  stairPath,
                  cutSteel,
                );
              }
            }
          }
          if (stairPath.getBounds().isEmpty) continue;
          final structural =
              entry.key == StairSolidMaterial.concrete ||
              entry.key == StairSolidMaterial.timber;
          regions.add(
            ArchitectSectionRegion(
              stair.id,
              switch (entry.key) {
                StairSolidMaterial.concrete => SlabMaterial.concrete,
                StairSolidMaterial.timber => SlabMaterial.timber,
                _ => SlabMaterial.custom,
              },
              stairPath,
              structural: structural,
              drawHatch: structural,
              hatchPattern: ArchitectSectionHatch.preset(switch (entry.key) {
                StairSolidMaterial.concrete => 'concrete',
                StairSolidMaterial.timber => 'wood',
                StairSolidMaterial.metal => 'metal',
                StairSolidMaterial.finish => 'diagonal',
              }),
            ),
          );
        }
      }

      // 4. Add all detailed roof members (layers, battens, counter-battens, rafters, Mauerlat, purlins, fascia)
      final floorSlices = storeyRoofSlices[floor.id] ?? const [];
      for (final slice in floorSlices) {
        for (final member in slice.members) {
          if (member.path.getBounds().isEmpty) continue;
          final structural = switch (member.kind) {
            ArchitectRoofMemberKind.rafter ||
            ArchitectRoofMemberKind.wallPlate ||
            ArchitectRoofMemberKind.ringBeam ||
            ArchitectRoofMemberKind.ridgePurlin ||
            ArchitectRoofMemberKind.diagonalRafter ||
            ArchitectRoofMemberKind.intermediatePurlin => true,
            ArchitectRoofMemberKind.layer =>
              member.role == ArchitectRoofLayerRole.structure ||
                  member.material == ArchitectRoofMaterial.rcSlab,
            _ => false,
          };
          regions.add(
            ArchitectSectionRegion(
              member.roofId,
              _mapRoofMaterial(member.material),
              member.path,
              slab: true,
              roof: true,
              structural: structural,
              timberCrossSectionPolygon: member.drawTimberDiagonals
                  ? member.polygon
                  : null,
              customFillColor: _roofMemberColor(member),
              hatchPattern: structural
                  ? switch (member.material) {
                      ArchitectRoofMaterial.steel =>
                        ArchitectSectionHatch.preset('metal'),
                      ArchitectRoofMaterial.timberBoarding ||
                      ArchitectRoofMaterial.osb => ArchitectSectionHatch.preset(
                        'wood',
                      ),
                      _ => null,
                    }
                  : null,
            ),
          );
        }
      }

      // 5. Cut Floor Drains & Components with visibleInSection == true
      void addDrainDetail(
        String drainId,
        double sCenter,
        double grateW,
        double zTop,
      ) {
        final drainSec = _buildFloorDrainSection(sCenter, grateW, zTop);
        for (var i = 0; i < regions.length; i++) {
          final r = regions[i];
          if (!r.slab || r.roof) continue;
          try {
            final trimmed = Path.combine(
              PathOperation.difference,
              r.path,
              drainSec.envelope,
            );
            regions[i] = ArchitectSectionRegion(
              r.sourceId,
              r.material,
              trimmed,
              slab: r.slab,
              roof: r.roof,
              structural: r.structural,
              timberCrossSectionPolygon: r.timberCrossSectionPolygon,
              customFillColor: r.customFillColor,
              hatchPattern: r.hatchPattern,
              drawHatch: r.drawHatch,
              mergeOutline: r.mergeOutline,
              occludesProjection: r.occludesProjection,
            );
          } catch (_) {}
        }
        regions.add(
          ArchitectSectionRegion(
            drainId,
            SlabMaterial.tile,
            drainSec.detailPath,
            customFillColor: const Color(0xFFB0BEC5),
          ),
        );
      }

      for (final drain in floor.floorDrains) {
        final surface = ArchitectDrainSurface.of(drain);
        final base = floor.elevation + floor.floorFinishThickness;
        final finish = Path();
        for (final (a, b, za, zb) in surface.section(cut.start, cut.end)) {
          double station(Offset p) =>
              (p - cut.start).dx * cut.axis.dx +
              (p - cut.start).dy * cut.axis.dy;
          final sa = station(a), sb = station(b);
          final patch = Path()
            ..addPolygon([
              Offset(sa, base + za),
              Offset(sb, base + zb),
              Offset(sb, base - .05),
              Offset(sa, base - .05),
            ], true);
          finish.addPath(patch, Offset.zero);
        }
        if (!finish.getBounds().isEmpty) {
          final clean = Path.combine(PathOperation.union, finish, Path());
          for (var i = 0; i < regions.length; i++) {
            final r = regions[i];
            if (!r.slab || r.roof) continue;
            regions[i] = ArchitectSectionRegion(
              r.sourceId,
              r.material,
              Path.combine(PathOperation.difference, r.path, clean),
              slab: r.slab,
              roof: r.roof,
              structural: r.structural,
              timberCrossSectionPolygon: r.timberCrossSectionPolygon,
              customFillColor: r.customFillColor,
              hatchPattern: r.hatchPattern,
              drawHatch: r.drawHatch,
              mergeOutline: r.mergeOutline,
              occludesProjection: r.occludesProjection,
            );
          }
          regions.add(
            ArchitectSectionRegion(
              drain.id,
              SlabMaterial.tile,
              clean,
              slab: true,
            ),
          );
        }

        final sProj =
            (drain.position - cut.start).dx * cut.axis.dx +
            (drain.position - cut.start).dy * cut.axis.dy;
        final sClamped = sProj.clamp(0.0, cut.length);
        final ptOnCut = cut.pointAt(sClamped);
        final distToAxis = _distToSegment2D(
          ptOnCut,
          drain.axis.$1,
          drain.axis.$2,
        );
        if (sProj >= -drain.halfWidth &&
            sProj <= cut.length + drain.halfWidth &&
            distToAxis <= drain.halfWidth + 0.001) {
          final grateW = (drain.halfWidth * 2.0).clamp(0.08, 0.30);
          final sDrain = sProj
              .clamp(grateW / 2, math.max(grateW / 2, cut.length - grateW / 2))
              .toDouble();
          addDrainDetail(
            drain.id,
            sDrain,
            grateW,
            floor.elevation + floor.floorFinishThickness,
          );
        }
      }

      for (final comp in floor.components) {
        if (!comp.isVisible) continue;
        final def = ComponentLibraryService.instance.findDefinition(
          comp.definitionId,
        );
        final showInSec = comp.effectiveVisibleInSection(
          defaultFromDefinition: def?.defaultVisibleInSection ?? false,
        );
        if (!showInSec) continue;
        if (comp.isFloorDrainComponent) {
          final sProj =
              (comp.position - cut.start).dx * cut.axis.dx +
              (comp.position - cut.start).dy * cut.axis.dy;
          if (sProj < 0 || sProj > cut.length) continue;
          final ptOnCut = cut.pointAt(sProj);
          final wM =
              (comp.parameters['width'] as num?)?.toDouble() ??
              (comp.parameters['diameter'] as num?)?.toDouble() ??
              0.15;
          final dM =
              (comp.parameters['depth'] as num?)?.toDouble() ??
              (comp.parameters['diameter'] as num?)?.toDouble() ??
              0.15;
          final grateW = wM.clamp(0.08, 0.30);
          final reach = math.max(wM, dM) / 2.0 + 0.08;
          if ((ptOnCut - comp.position).distance <= reach) {
            addDrainDetail(
              comp.id,
              sProj,
              grateW,
              floor.elevation +
                  floor.floorFinishThickness +
                  comp.elevationOffset,
            );
          }
        } else if (def != null) {
          final geo = ComponentGeometryCache.instance.getOrCompute(
            def,
            ArchitectServiceGeometry.parameters(project, floor, comp),
          );
          final cosR = math.cos(comp.rotation);
          final sinR = math.sin(comp.rotation);
          final zBase = ArchitectServiceGeometry.baseElevation(
            project,
            floor,
            comp,
          );
          Vector3 tr(Vector3 p) => Vector3(
            comp.position.dx + p.x * cosR - p.y * sinR,
            comp.position.dy + p.x * sinR + p.y * cosR,
            zBase + p.z,
          );
          final compPath = sliceMesh([
            ...ArchitectServiceGeometry.flashing(project, floor, comp),
            ...ArchitectServiceGeometry.terminal(project, floor, comp),
            for (final t in geo.mesh3d.triangles)
              Triangle3D(v0: tr(t.v0), v1: tr(t.v1), v2: tr(t.v2)),
          ], exact: comp.isServiceComponent);
          if (compPath != null) {
            regions.add(
              ArchitectSectionRegion(
                comp.id,
                SlabMaterial.custom,
                compPath,
                customFillColor: comp.isServiceComponent
                    ? const Color(0xFFF5F5F5)
                    : const Color(0xFFCFD8DC),
              ),
            );
          }
        }
      }

      // 6. Cut 3D Decorative Elements with boolean-clean junctions against walls/roofs/slabs
      for (final decor in floor.decorativeElements) {
        final decorMesh = ArchitectDecorativeGeometry.buildWorldMesh(
          project,
          floor,
          decor,
        );
        var decorPath = sliceMesh(decorMesh, exact: true);
        if (decorPath == null || decorPath.getBounds().isEmpty) continue;

        if (decor.normalOffset < -1e-4) {
          // Recessed decorative element / rustication cuts into host wall finish
          for (var i = 0; i < regions.length; i++) {
            final r = regions[i];
            if (r.slab || r.roof || !r.path.getBounds().overlaps(decorPath.getBounds())) {
              continue;
            }
            try {
              regions[i] = ArchitectSectionRegion(
                r.sourceId,
                r.material,
                Path.combine(PathOperation.difference, r.path, decorPath),
                slab: r.slab,
                roof: r.roof,
                structural: r.structural,
                timberCrossSectionPolygon: r.timberCrossSectionPolygon,
                customFillColor: r.customFillColor,
                hatchPattern: r.hatchPattern,
                drawHatch: r.drawHatch,
                mergeOutline: r.mergeOutline,
                occludesProjection: r.occludesProjection,
              );
            } catch (_) {}
          }
        } else {
          // Protruding or flush profile (e.g. eaves cornice/bracket): trim against existing structural regions
          for (final r in regions) {
            if (!r.path.getBounds().overlaps(decorPath!.getBounds())) continue;
            try {
              decorPath = Path.combine(
                PathOperation.difference,
                decorPath,
                r.path,
              );
            } catch (_) {}
          }
        }

        if (decorPath != null && !decorPath.getBounds().isEmpty) {
          regions.add(
            ArchitectSectionRegion(
              decor.id,
              decor.material.sectionMaterial,
              decorPath,
              customFillColor: decor.effectiveColor,
              drawHatch: false,
              mergeOutline: false,
            ),
          );
        }
      }
    }

    // Project the same 3D solids as facades, with real hidden-surface removal.
    // A slice alone cannot show a return flight, landing, or wall behind it.
    final shift = Offset(cut.length / 2, 0);
    final stairIds = {
      for (final floor in project.storeys)
        for (final stair in floor.stairs) stair.id,
    };
    final stairCut = ArchitectMeshSection.unionPaths([
      for (final region in regions)
        if (stairIds.contains(region.sourceId)) region.path,
    ]);
    if (!stairCut.getBounds().isEmpty) {
      for (var i = 0; i < regions.length; i++) {
        final r = regions[i];
        if (!r.slab ||
            r.material == SlabMaterial.concrete ||
            !r.path.getBounds().overlaps(stairCut.getBounds())) {
          continue;
        }
        regions[i] = ArchitectSectionRegion(
          r.sourceId,
          r.material,
          Path.combine(PathOperation.difference, r.path, stairCut),
          slab: r.slab,
          roof: r.roof,
          structural: r.structural,
          customFillColor: r.customFillColor,
          hatchPattern: r.hatchPattern,
          drawHatch: r.drawHatch,
          mergeOutline: r.mergeOutline,
          occludesProjection: r.occludesProjection,
          timberCrossSectionPolygon: r.timberCrossSectionPolygon,
        );
      }
    }

    _appendSuspendedCeilingRegions(
      project: project,
      cut: cut,
      regions: regions,
    );

    // 7. Compute Building Footprint Intervals & Slice Landscape / Terrain
    final buildingIntervals = <(double, double)>[];
    double minBuildingS = double.infinity;
    double maxBuildingS = double.negativeInfinity;
    for (final r in regions) {
      if (r.roof) continue;
      final b = r.path.getBounds();
      if (b.isEmpty) continue;
      if (b.left < minBuildingS) minBuildingS = b.left;
      if (b.right > maxBuildingS) maxBuildingS = b.right;
    }
    if (minBuildingS < maxBuildingS && minBuildingS.isFinite) {
      buildingIntervals.add((minBuildingS, maxBuildingS));
    }

    // Slice Pathways (with automatic curbs) & Site Fences / Gabion / Retaining Walls
    _appendLandscapeCutRegions(
      project: project,
      cut: cut,
      regions: regions,
    );

    // Slice composite final terrain (solid + earth hatch) and filtered existing
    // terrain (dashed ONLY where elevation differs or under building/cutout).
    final existingTerrainPath = Path();
    final proposedTerrainPath = Path();
    var proposedHatchBand = Path();
    final terrainProfile = ArchitectTerrainComposite.sliceCompositeProfiles(
      existing: project.existingTerrain,
      proposed: project.proposedTerrain,
      start: cut.start,
      end: cut.end,
      existingVisible: project.isLayerVisible(
        ArchitectLayer.terrainExistingLayerId,
      ),
      proposedVisible: project.isLayerVisible(
        ArchitectLayer.terrainProposedLayerId,
      ),
      excludedIntervals: buildingIntervals,
      includeUnderExcluded: true,
      includePadSegments: true,
    );
    // --- SUBSECTION: [TAG:SECTION_PAD_PROFILES] Pickable flat pad profiles ---
    // Open paths preserve gaps between separately visible spans of one pad.
    final padProfiles = <String, Path>{};
    for (final entry in terrainProfile.padSegments.entries) {
      final path = padProfiles[entry.key] = Path();
      for (final (a, b) in entry.value) {
        path
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy);
      }
    }

    for (final seg in terrainProfile.existingDiffSegments) {
      if (seg.length < 2) continue;
      existingTerrainPath.moveTo(seg.first.dx, seg.first.dy);
      for (int i = 1; i < seg.length; i++) {
        existingTerrainPath.lineTo(seg[i].dx, seg[i].dy);
      }
    }

    for (final seg in terrainProfile.finalSegments) {
      if (seg.length < 2) continue;
      proposedTerrainPath.moveTo(seg.first.dx, seg.first.dy);
      for (int i = 1; i < seg.length; i++) {
        proposedTerrainPath.lineTo(seg[i].dx, seg[i].dy);
      }
      final bandPoly = <Offset>[
        ...seg,
        for (final p in seg.reversed) Offset(p.dx, p.dy - 0.35),
      ];
      final segBand = Path()..addPolygon(bandPoly, true);
      try {
        proposedHatchBand = Path.combine(
          PathOperation.union,
          proposedHatchBand,
          segBand,
        );
      } catch (_) {}
    }
    if (!proposedHatchBand.getBounds().isEmpty) {
      for (final r in regions) {
        if (!r.path.getBounds().overlaps(proposedHatchBand.getBounds())) {
          continue;
        }
        try {
          proposedHatchBand = Path.combine(
            PathOperation.difference,
            proposedHatchBand,
            r.path,
          );
        } catch (_) {}
      }
    }

    // Keep disconnected members separate while triangulating: decomposing one
    // large union creates artificial strips at every other member's X station.
    final cutMasks = [
      for (final maskPath in [
        for (final region in regions)
          if (region.occludesProjection) region.path,
        ...extraCutMaskPaths,
      ])
        for (final (a, b, c) in ArchitectPathSolid.triangulateContours(
          ArchitectPathSolid.contours(
            maskPath,
            tolerance: .00001,
            preserveShortEdges: true,
          ),
          fillType: maskPath.fillType,
          compact: false,
        ))
          [a - shift, b - shift, c - shift],
    ];
    if (!includeProjection) {
      final partial = _finishProjection(
        cut,
        regions,
        roofProfiles,
        cutOpeningAperturePaths,
        const ArchitectBuildingElevation([], Rect.zero),
        ridgeEndProjectionExclusions: ridgeEndProjectionExclusions,
        existingTerrainLine: existingTerrainPath,
        proposedTerrainLine: proposedTerrainPath,
        proposedTerrainHatchBand: proposedHatchBand,
        padProfiles: padProfiles,
      );
      _projectionRequests[partial] = (
        masks: cutMasks,
        openingIds: cutOpeningIds,
        apertures: cutOpeningAperturePaths,
      );
      return partial;
    }
    final projected = ArchitectBuildingElevation.build(
      project,
      ArchitectElevation(
        id: cut.id,
        start: cut.start,
        end: cut.end,
        viewDepth: cut.viewDepth,
      ),
      occlusionMasks: cutMasks,
      sectionVisibility: visibility,
      cutOpeningIds: cutOpeningIds,
    );
    return _finishProjection(
      cut,
      regions,
      roofProfiles,
      cutOpeningAperturePaths,
      projected,
      ridgeEndProjectionExclusions: ridgeEndProjectionExclusions,
      existingTerrainLine: existingTerrainPath,
      proposedTerrainLine: proposedTerrainPath,
      proposedTerrainHatchBand: proposedHatchBand,
      padProfiles: padProfiles,
    );
  }

  static void _appendSuspendedCeilingRegions({
    required ArchitectProject project,
    required ArchitectSection cut,
    required List<ArchitectSectionRegion> regions,
  }) {
    final hasAny = project.storeys.any((s) => s.ceilings.isNotEmpty);
    if (!hasAny) return;

    final structuralSolids = [
      for (final r in regions)
        if (r.occludesProjection && !r.path.getBounds().isEmpty) r.path,
    ];

    Path clipAgainstSolids(Path path) {
      final bounds = path.getBounds();
      if (bounds.isEmpty) return path;
      var clipped = path;
      for (final solid in structuralSolids) {
        if (!solid.getBounds().overlaps(bounds)) continue;
        try {
          clipped = Path.combine(PathOperation.difference, clipped, solid);
        } catch (_) {}
        if (clipped.getBounds().isEmpty) break;
      }
      return clipped;
    }

    for (final floor in project.storeys) {
      if (!floor.isBuildingStorey || floor.ceilings.isEmpty) continue;
      for (final ceiling in floor.ceilings) {
        final rawSpans = ArchitectCeilingGeometry.sectionIntervals(ceiling, cut, storey: floor);
        if (rawSpans.isEmpty) continue;

        final metrics = ArchitectCeilingGeometry.computeMetrics(
          project,
          floor,
          ceiling,
        );
        final zBottom = metrics.ceilingElevation;
        final zPanelTop = zBottom + ceiling.effectivePanelThickness;
        final zCarrierTop = zPanelTop + ceiling.gridSystemHeight;

        final spans = metrics.isUnderRoof
            ? ArchitectCeilingGeometry.trimSectionSpansToRoof(
                project: project,
                section: cut,
                spans: rawSpans,
                cutZ: zBottom,
              )
            : rawSpans;
        if (spans.isEmpty) continue;

        final panelPath = Path();
        final carrierPath = Path();
        final woolPath = Path();
        final hangerPath = Path();

        for (final (a, b) in spans) {
          if (b - a <= 1e-4) continue;
          panelPath.addRect(Rect.fromLTRB(a, zBottom, b, zPanelTop));
          carrierPath.addRect(Rect.fromLTRB(a, zPanelTop, b, zCarrierTop));
          if (ceiling.hasInsulation && ceiling.insulationThickness > 1e-4) {
            woolPath.addRect(
              Rect.fromLTRB(
                a,
                zCarrierTop,
                b,
                zCarrierTop + ceiling.insulationThickness,
              ),
            );
          }
          const step = 1.20;
          final startX = a + math.min(0.30, (b - a) * 0.5);
          final endX = b - 0.15;
          if (startX <= endX + 1e-4) {
            for (var x = startX; x <= endX + 1e-4; x += step) {
              final zTop = ArchitectCeilingGeometry.hangerTopElevationAt(
                project,
                metrics,
                cut.pointAt(x),
              );
              if (zTop != null && zTop > zCarrierTop + 0.02) {
                hangerPath.moveTo(x, zCarrierTop);
                hangerPath.lineTo(x, zTop);
              }
            }
          }
        }

        final clippedPanel = clipAgainstSolids(panelPath);
        if (!clippedPanel.getBounds().isEmpty) {
          regions.add(
            ArchitectSectionRegion(
              ceiling.id,
              SlabMaterial.plasterboard,
              clippedPanel,
              ceiling: true,
              drawHatch: true,
              mergeOutline: false,
            ),
          );
        }

        final clippedCarrier = clipAgainstSolids(carrierPath);
        if (!clippedCarrier.getBounds().isEmpty) {
          regions.add(
            ArchitectSectionRegion(
              ceiling.id,
              SlabMaterial.custom,
              clippedCarrier,
              ceiling: true,
              drawHatch: false,
              mergeOutline: false,
            ),
          );
        }

        if (ceiling.hasInsulation && ceiling.insulationThickness > 1e-4) {
          final clippedWool = clipAgainstSolids(woolPath);
          if (!clippedWool.getBounds().isEmpty) {
            regions.add(
              ArchitectSectionRegion(
                ceiling.id,
                SlabMaterial.mineralWool,
                clippedWool,
                ceiling: true,
                drawHatch: true,
                mergeOutline: false,
              ),
            );
          }
        }

        if (!hangerPath.getBounds().isEmpty) {
          regions.add(
            ArchitectSectionRegion(
              ceiling.id,
              SlabMaterial.custom,
              hangerPath,
              drawHatch: false,
              mergeOutline: false,
              occludesProjection: false,
            ),
          );
        }
      }
    }
  }

  static Future<ArchitectBuildingSection> buildAsync(
    ArchitectProject project,
    ArchitectSection cut,
  ) async {
    // Give the view a frame to show its progress indicator before creating the
    // native cut paths. The expensive visibility solver runs in compute().
    await Future<void>.delayed(Duration.zero);
    if (cut.steps.isNotEmpty) {
      final regions = <ArchitectSectionRegion>[];
      final profiles = <String, List<Path>>{}, paths = <String, List<Path>>{};
      final faces = <Path>[], operations = <({Path lines, Path clip})>[];
      final existingTerrainCombined = Path();
      final proposedTerrainCombined = Path();
      final proposedHatchCombined = Path();
      final padProfiles = <String, Path>{};
      final ridgeEndProjectionExclusions = <Rect>[];
      Rect? bounds;
      for (final segment in cut.segments) {
        final depth = cut.viewDepth == null
            ? null
            : cut.viewDepth! - segment.offset;
        if (depth != null && depth <= 0) continue;
        final part = await buildAsync(
          project,
          cut.copyWith(
            start: segment.start,
            end: segment.end,
            steps: const [],
            details: const [],
            viewDepth: depth,
          ),
        );
        final shift = Offset(segment.station, 0);
        ridgeEndProjectionExclusions.addAll(
          part.ridgeEndProjectionExclusions.map((rect) => rect.shift(shift)),
        );
        if (part.existingTerrainLine != null) {
          existingTerrainCombined.addPath(part.existingTerrainLine!, shift);
        }
        if (part.proposedTerrainLine != null) {
          proposedTerrainCombined.addPath(part.proposedTerrainLine!, shift);
        }
        if (part.proposedTerrainHatchBand != null) {
          proposedHatchCombined.addPath(part.proposedTerrainHatchBand!, shift);
        }
        for (final e in part.padProfiles.entries) {
          (padProfiles[e.key] ??= Path()).addPath(e.value, shift);
        }
        regions.addAll([
          for (final r in part.regions)
            ArchitectSectionRegion(
              r.sourceId,
              r.material,
              r.path.shift(shift),
              slab: r.slab,
              roof: r.roof,
              structural: r.structural,
              customFillColor: r.customFillColor,
              hatchPattern: r.hatchPattern,
              drawHatch: r.drawHatch,
              mergeOutline: r.mergeOutline,
              occludesProjection: r.occludesProjection,
              timberCrossSectionPolygon: r.timberCrossSectionPolygon
                  ?.map((p) => p + shift)
                  .toList(),
            ),
        ]);
        for (final e in part.roofProfiles.entries) {
          (profiles[e.key] ??= []).add(e.value.shift(shift));
        }
        for (final e
            in part.background?.elementPaths.entries ??
                <MapEntry<String, Path>>[]) {
          (paths[e.key] ??= []).add(e.value.shift(shift));
        }
        faces.addAll(part.background?.faces.map((p) => p.shift(shift)) ?? []);
        operations.addAll([
          for (final op
              in part.background?.operations ?? <({Path lines, Path clip})>[])
            (lines: op.lines.shift(shift), clip: op.clip.shift(shift)),
        ]);
        bounds =
            bounds?.expandToInclude(part.bounds.shift(shift)) ??
            part.bounds.shift(shift);
      }
      final box = bounds ?? Rect.fromLTWH(0, 0, cut.length, 3);
      return ArchitectBuildingSection(
        regions,
        box,
        ridgeEndProjectionExclusions: ridgeEndProjectionExclusions,
        roofProfiles: {
          for (final e in profiles.entries)
            e.key: ArchitectMeshSection.unionPaths(e.value),
        },
        background: ArchitectBuildingElevation(
          faces,
          box,
          elementPaths: {
            for (final e in paths.entries)
              e.key: ArchitectMeshSection.unionPaths(e.value),
          },
          operations: operations,
        ),
        existingTerrainLine: existingTerrainCombined,
        proposedTerrainLine: proposedTerrainCombined,
        proposedTerrainHatchBand: proposedHatchCombined,
        padProfiles: padProfiles,
      );
    }
    for (final floor in project.storeys) {
      if (!floor.walls.any((w) => w.system.isSpecial)) continue;
      final openings = <String>{
        for (final wall in floor.walls)
          for (final op in _findCutOpeningsOnWall(wall, floor.elevation, cut))
            op.id,
      };
      final solids = await ArchitectWallSolids.buildAsync(
        floor,
        project,
        suppressedOpeningIds: openings,
        specialSuppressedOpeningIds: const {},
      );
      await ArchitectMeshSection.prepareVertical(
        solids.where((s) => s.componentId != null).map((s) => s.triangles),
        cut.start,
        cut.axis,
        cut.length,
      );
    }
    final partial = build(project, cut, includeProjection: false);
    final request = _projectionRequests[partial]!;
    final projected = await ArchitectBuildingElevation.buildAsync(
      project,
      ArchitectElevation(
        id: cut.id,
        start: cut.start,
        end: cut.end,
        viewDepth: cut.viewDepth,
      ),
      occlusionMasks: request.masks,
      cutOpeningIds: request.openingIds,
      sectionVisibility: cut.visibility.resolved(project.sectionVisibility),
    );
    return _finishProjection(
      cut,
      partial.regions,
      partial.roofProfiles,
      request.apertures,
      projected,
      ridgeEndProjectionExclusions: partial.ridgeEndProjectionExclusions,
      existingTerrainLine: partial.existingTerrainLine,
      proposedTerrainLine: partial.proposedTerrainLine,
      proposedTerrainHatchBand: partial.proposedTerrainHatchBand,
      padProfiles: partial.padProfiles,
    );
  }

  static ArchitectBuildingSection _finishProjection(
    ArchitectSection cut,
    List<ArchitectSectionRegion> regions,
    Map<String, Path> roofProfiles,
    Map<String, Path> cutOpeningAperturePaths,
    ArchitectBuildingElevation projected, {
    required List<Rect> ridgeEndProjectionExclusions,
    Path? existingTerrainLine,
    Path? proposedTerrainLine,
    Path? proposedTerrainHatchBand,
    Map<String, Path> padProfiles = const {},
  }) {
    final shift = Offset(
      cut.length / 2,
      0,
    ); // Cut fills participate in the same double-precision visibility pass;
    // never subtract them again from an already encoded float32 contour.
    Path exposed(Path path) => path.shift(shift);
    final backgroundFaces = <Path>[];
    Rect? bounds;
    for (final face in projected.faces) {
      final visible = exposed(face);
      if (visible.getBounds().isEmpty) continue;
      backgroundFaces.add(visible);
      bounds =
          bounds?.expandToInclude(visible.getBounds()) ?? visible.getBounds();
    }
    for (final aperturePath in cutOpeningAperturePaths.values) {
      if (aperturePath.getBounds().isEmpty) continue;
      backgroundFaces.add(aperturePath);
      bounds =
          bounds?.expandToInclude(aperturePath.getBounds()) ??
          aperturePath.getBounds();
    }
    final background = ArchitectBuildingElevation(
      backgroundFaces,
      bounds ?? Rect.zero,
      elementPaths: {
        for (final entry in projected.elementPaths.entries)
          if (!exposed(entry.value).getBounds().isEmpty)
            entry.key: exposed(entry.value),
        for (final entry in cutOpeningAperturePaths.entries)
          if (!entry.value.getBounds().isEmpty) entry.key: entry.value,
      },
      operations: [
        for (final op in projected.operations)
          if (!exposed(op.clip).getBounds().isEmpty)
            (lines: op.lines.shift(shift), clip: exposed(op.clip)),
      ],
    );
    for (final r in regions) {
      bounds =
          bounds?.expandToInclude(r.path.getBounds()) ?? r.path.getBounds();
    }
    for (final tp in [
      existingTerrainLine,
      proposedTerrainLine,
      proposedTerrainHatchBand,
    ]) {
      if (tp != null && !tp.getBounds().isEmpty) {
        bounds = bounds?.expandToInclude(tp.getBounds()) ?? tp.getBounds();
      }
    }
    final vertical = bounds ?? Rect.fromLTWH(0, -1, cut.length, 2);
    return ArchitectBuildingSection(
      regions,
      Rect.fromLTRB(0, vertical.top, cut.length, vertical.bottom),
      roofProfiles: roofProfiles,
      ridgeEndProjectionExclusions: ridgeEndProjectionExclusions,
      background: background,
      existingTerrainLine: existingTerrainLine,
      proposedTerrainLine: proposedTerrainLine,
      proposedTerrainHatchBand: proposedTerrainHatchBand,
      padProfiles: padProfiles,
    );
  }

  static void _appendLandscapeCutRegions({
    required ArchitectProject project,
    required ArchitectSection cut,
    required List<ArchitectSectionRegion> regions,
  }) {
    if (!project.isLayerVisible(ArchitectLayer.pathwayLayerId)) return;
    final terrainSampler = ArchitectTerrainComposite.createSampler(
      project,
      respectLayerVisibility: true,
    );
    double groundZAt(double s, double fallbackZ) {
      final pt = cut.pointAt(s);
      return terrainSampler.evaluateAt(pt) ?? fallbackZ;
    }

    for (final floor in project.storeys) {
      if (floor.isRoof) continue;
      // 1. Pathways & Automatic Curbs (transversely leveled & stair-stepped)
      final visiblePathways = [
        for (final pathway in floor.pathways)
          if (project.isElementVisible(pathway.id, ArchitectLayer.pathwayLayerId))
            pathway,
      ];
      final corners = ArchitectPathwayNetwork.resolveCorners(visiblePathways);
      Path? mergedPaving;
      if (visiblePathways.length > 1) {
        var mask = Path();
        for (final pathway in visiblePathways) {
          if (pathway.pavingPolygon.length >= 3) {
            try {
              mask = Path.combine(
                PathOperation.union,
                mask,
                Path()..addPolygon(pathway.pavingPolygon, true),
              );
            } catch (_) {}
          }
        }
        for (final corner in corners) {
          try {
            mask = Path.combine(PathOperation.union, mask, corner.pavingCorner);
          } catch (_) {}
        }
        if (!mask.getBounds().isEmpty) mergedPaving = mask;
      }
      for (final pathway in visiblePathways) {
        final sectionPaths = ArchitectPathwayGeometry.buildSectionPaths(
          ArchitectPathwayNetwork.withStairLandings(pathway, corners),
          cut,
          groundZAt: (pt) => terrainSampler.evaluateAt(pt) ?? floor.elevation,
          tryGroundZAt: terrainSampler.evaluateAt,
          cutIntervals: _polygonCutIntervals,
          curbClipMask: mergedPaving,
        );
        for (final bed in sectionPaths.pavingBeds) {
          regions.add(
            ArchitectSectionRegion(
              pathway.id,
              SlabMaterial.gravel,
              bed,
              slab: true,
              mergeOutline: false,
            ),
          );
        }
        for (final curbRect in sectionPaths.curbs) {
          regions.add(
            ArchitectSectionRegion(
              pathway.id,
              SlabMaterial.concrete,
              curbRect,
              drawHatch: false,
              mergeOutline: false,
            ),
          );
        }
      }

      // 1b. Streets, Curbs & Sidewalks
      for (final street in floor.streets) {
        if (!project.isElementVisible(
          street.id,
          ArchitectLayer.streetLayerId,
        )) {
          continue;
        }
        for (final (s0, s1) in _polygonCutIntervals(
          street.roadwayPolygon,
          cut,
        )) {
          final z0 = groundZAt(s0, floor.elevation);
          final z1 = groundZAt(s1, floor.elevation);
          final bed = Path()
            ..addPolygon([
              Offset(s0, z0),
              Offset(s1, z1),
              Offset(s1, z1 - 0.15),
              Offset(s0, z0 - 0.15),
            ], true);
          regions.add(
            ArchitectSectionRegion(
              street.id,
              SlabMaterial.gravel,
              bed,
              slab: true,
              mergeOutline: false,
            ),
          );
        }
        for (final curbPoly in [
          street.leftCurbPolygon,
          street.rightCurbPolygon,
        ]) {
          if (curbPoly.length < 3) continue;
          for (final (s0, s1) in _polygonCutIntervals(curbPoly, cut)) {
            final zMid = groundZAt((s0 + s1) * 0.5, floor.elevation);
            final curbRect = Path()
              ..addRect(
                Rect.fromLTRB(
                  s0,
                  zMid - 0.15,
                  s1,
                  zMid + street.curbHeight,
                ),
              );
            regions.add(
              ArchitectSectionRegion(
                street.id,
                SlabMaterial.concrete,
                curbRect,
                drawHatch: false,
                mergeOutline: false,
              ),
            );
          }
        }
        for (final swPoly in [
          street.leftSidewalkPolygon,
          street.rightSidewalkPolygon,
        ]) {
          if (swPoly.length < 3) continue;
          for (final (s0, s1) in _polygonCutIntervals(swPoly, cut)) {
            final z0 = groundZAt(s0, floor.elevation) + street.curbHeight;
            final z1 = groundZAt(s1, floor.elevation) + street.curbHeight;
            final swBed = Path()
              ..addPolygon([
                Offset(s0, z0),
                Offset(s1, z1),
                Offset(s1, z1 - 0.10),
                Offset(s0, z0 - 0.10),
              ], true);
            regions.add(
              ArchitectSectionRegion(
                street.id,
                SlabMaterial.screed,
                swBed,
                slab: true,
                mergeOutline: false,
              ),
            );
          }
        }
      }

      // 2. Site Fences, Gabions & Retaining Walls
      for (final fence in floor.siteFences) {
        if (!project.isElementVisible(
              fence.id,
              ArchitectLayer.pathwayLayerId,
            ) ||
            fence.points.length < 2) {
          continue;
        }
        final halfT = fence.thickness * 0.5;
        final left = ArchitectPathway.offsetChain(
          fence.points,
          halfT,
          closed: fence.closed,
        );
        final right = ArchitectPathway.offsetChain(
          fence.points,
          -halfT,
          closed: fence.closed,
        );
        final fencePoly = <Offset>[...left, ...right.reversed];
        for (final (s0, s1) in _polygonCutIntervals(fencePoly, cut)) {
          final zSamples = <double>[
            for (final sProbe in [s0 - 0.12, (s0 + s1) * 0.5, s1 + 0.12])
              ?terrainSampler.evaluateAt(cut.pointAt(sProbe)),
          ];
          final zLow =
              (zSamples.isEmpty
                  ? floor.elevation
                  : zSamples.reduce(math.min)) +
              fence.elevationOffset;
          final zHigh =
              (zSamples.isEmpty
                  ? floor.elevation
                  : zSamples.reduce(math.max)) +
              fence.elevationOffset;
          switch (fence.preset) {
            case ArchitectSiteFencePreset.rcRetaining:
              final stem = Path()
                ..addRect(
                  Rect.fromLTRB(s0, zLow - 0.32, s1, zHigh + fence.height),
                );
              final footing = Path()
                ..addRect(
                  Rect.fromLTRB(
                    s0 - 0.18,
                    zLow - 0.32,
                    s1 + 0.52,
                    zLow - 0.06,
                  ),
                );
              regions.add(
                ArchitectSectionRegion(
                  fence.id,
                  SlabMaterial.concrete,
                  Path.combine(PathOperation.union, stem, footing),
                  structural: true,
                  mergeOutline: false,
                ),
              );
            case ArchitectSiteFencePreset.gabionFence:
            case ArchitectSiteFencePreset.gabionRetaining:
              final basket = Path()
                ..addRect(
                  Rect.fromLTRB(s0, zLow - 0.15, s1, zHigh + fence.height),
                );
              regions.add(
                ArchitectSectionRegion(
                  fence.id,
                  SlabMaterial.gravel,
                  basket,
                  hatchPattern: ArchitectSectionHatch.preset('dots'),
                  mergeOutline: false,
                ),
              );
            case ArchitectSiteFencePreset.piersAndSlats:
            case ArchitectSiteFencePreset.modernLouvers:
            case ArchitectSiteFencePreset.classicIron:
              final plinthH = fence.plinthHeight.clamp(
                0.14,
                math.max(0.18, fence.height * 0.45),
              );
              final plinth = Path()
                ..addRect(Rect.fromLTRB(s0, zLow - 0.20, s1, zHigh + plinthH));
              regions.add(
                ArchitectSectionRegion(
                  fence.id,
                  SlabMaterial.concrete,
                  plinth,
                  drawHatch: false,
                  mergeOutline: false,
                ),
              );
              final span = s1 - s0;
              final panel = Path()
                ..addRect(
                  Rect.fromLTRB(
                    s0 + span * 0.28,
                    zHigh + plinthH,
                    s1 - span * 0.28,
                    zHigh + fence.height,
                  ),
                );
              regions.add(
                ArchitectSectionRegion(
                  fence.id,
                  fence.preset == ArchitectSiteFencePreset.piersAndSlats
                      ? SlabMaterial.parquet
                      : SlabMaterial.custom,
                  panel,
                  mergeOutline: false,
                ),
              );
          }
        }
      }
    }
  }

  static List<(double, double)> _polygonCutIntervals(
    List<Offset> polygon,
    ArchitectSection cut,
  ) {
    if (polygon.length < 3 || cut.length <= 1e-4) return const [];
    final hits = <double>[];
    final a = cut.start;
    final b = cut.end;
    final r = b - a;
    for (int i = 0; i < polygon.length; i++) {
      final c = polygon[i];
      final d = polygon[(i + 1) % polygon.length];
      final s = d - c;
      final rxs = r.dx * s.dy - r.dy * s.dx;
      if (rxs.abs() < 1e-9) continue;
      final qp = c - a;
      final t = (qp.dx * s.dy - qp.dy * s.dx) / rxs;
      final u = (qp.dx * r.dy - qp.dy * r.dx) / rxs;
      if (t >= 0.0 && t <= 1.0 && u >= 0.0 && u <= 1.0) {
        hits.add(t * cut.length);
      }
    }
    if (hits.length < 2) return const [];
    hits.sort();
    final intervals = <(double, double)>[];
    for (int i = 0; i + 1 < hits.length; i += 2) {
      if (hits[i + 1] - hits[i] > 1e-3) {
        intervals.add((hits[i], hits[i + 1]));
      }
    }
    return intervals;
  }

  static ({ArchitectStorey storey, ArchitectSlab slab})? source(
    ArchitectProject project,
    ArchitectSection cut,
    ArchitectSlabDetail detail,
  ) {
    if (detail.station < 0 || detail.station > cut.length) return null;
    if (cut.steps.isNotEmpty) {
      final s = cut.segments.lastWhere((s) => s.station <= detail.station);
      return source(
        project,
        cut.copyWith(start: s.start, end: s.end, steps: const []),
        detail.copyWith(station: detail.station - s.station),
      );
    }
    for (final floor in project.storeys) {
      for (final slab in floor.slabs.where((s) => s.id == detail.slabId)) {
        if (ArchitectSlabGeometry.intervals(
          floor,
          slab,
          cut,
          project: project,
        ).any(
          (s) => detail.station >= s.$1 - 1e-8 && detail.station <= s.$2 + 1e-8,
        )) {
          return (storey: floor, slab: slab);
        }
      }
    }
    return null;
  }

  static ({ArchitectStorey storey, ArchitectRoofPlane roof})? roofSource(
    ArchitectProject project,
    ArchitectSection cut,
    ArchitectSlabDetail detail,
  ) {
    if (detail.station < 0 || detail.station > cut.length) return null;
    return findRoofById(project, detail.slabId);
  }

  static ({ArchitectStorey storey, ArchitectRoofPlane roof})? findRoofById(
    ArchitectProject project,
    String roofId,
  ) {
    for (final floor in project.storeys) {
      for (final roof in floor.roofs.where((r) => r.id == roofId)) {
        return (storey: floor, roof: roof);
      }
    }
    return null;
  }

  String? pickRoof(Offset point, double tolerance) {
    for (final r in regions.reversed.where((r) => r.roof)) {
      if (r.path.contains(point)) return r.sourceId;
    }
    for (final r in regions.reversed.where((r) => r.roof)) {
      if ([
        Offset(tolerance, 0),
        Offset(-tolerance, 0),
        Offset(0, tolerance),
        Offset(0, -tolerance),
        Offset(tolerance * 0.7, tolerance * 0.7),
        Offset(-tolerance * 0.7, -tolerance * 0.7),
      ].any((offset) => r.path.contains(point + offset))) {
        return r.sourceId;
      }
    }
    return null;
  }

  Rect? roofBounds(String roofId) {
    Rect? result;
    for (final r in regions.where((r) => r.roof && r.sourceId == roofId)) {
      final b = r.path.getBounds();
      if (!b.isEmpty) {
        result = result?.expandToInclude(b) ?? b;
      }
    }
    return result;
  }

  static ({ArchitectStorey storey, ArchitectSuspendedCeiling ceiling})?
  findCeilingById(ArchitectProject project, String ceilingId) {
    for (final floor in project.storeys) {
      for (final c in floor.ceilings.where((c) => c.id == ceilingId)) {
        return (storey: floor, ceiling: c);
      }
    }
    return null;
  }

  String? pickCeiling(Offset point, double tolerance) {
    for (final r in regions.reversed.where((r) => r.ceiling)) {
      if (r.path.contains(point)) return r.sourceId;
    }
    for (final r in regions.reversed.where((r) => r.ceiling)) {
      if ([
        Offset(tolerance, 0),
        Offset(-tolerance, 0),
        Offset(0, tolerance),
        Offset(0, -tolerance),
        Offset(tolerance * 0.7, tolerance * 0.7),
        Offset(-tolerance * 0.7, -tolerance * 0.7),
      ].any((offset) => r.path.contains(point + offset))) {
        return r.sourceId;
      }
    }
    return null;
  }

  Rect? ceilingBounds(String ceilingId) {
    Rect? result;
    for (final r in regions.where((r) => r.ceiling && r.sourceId == ceilingId)) {
      final b = r.path.getBounds();
      if (!b.isEmpty) {
        result = result?.expandToInclude(b) ?? b;
      }
    }
    return result;
  }

  /// Resolves overhead reference elevation (`upperSlabBottom` or minimum
  /// roof underside in this section cut), ceiling bottom elevation, and floor
  /// elevation for interactive section dimension editing.
  static ({
    CeilingOverheadSupport support,
    double? upperZ,
    double ceilingZ,
    double floorZ,
  })?
  ceilingSectionMetrics(
    ArchitectProject project,
    ArchitectSection cut,
    String ceilingId,
  ) {
    final hit = findCeilingById(project, ceilingId);
    if (hit == null) return null;
    final floor = hit.storey;
    final ceiling = hit.ceiling;
    final metrics = ArchitectCeilingGeometry.computeMetrics(
      project,
      floor,
      ceiling,
    );
    double? upperZ;
    if (metrics.overheadSupport == CeilingOverheadSupport.upperSlab) {
      upperZ = metrics.upperSlabBottom;
    } else if (metrics.overheadSupport == CeilingOverheadSupport.roof &&
        project.roofStorey != null) {
      final rawSpans = ArchitectCeilingGeometry.sectionIntervals(ceiling, cut, storey: floor);
      final spans = ArchitectCeilingGeometry.trimSectionSpansToRoof(
        project: project,
        section: cut,
        spans: rawSpans,
        cutZ: metrics.ceilingElevation,
      );
      final roofStorey = project.roofStorey!;
      for (final (a, b) in spans) {
        final steps = math.max(4, ((b - a) / 0.1).ceil()).clamp(4, 64);
        for (var i = 0; i <= steps; i++) {
          final s = a + (b - a) * (i / steps);
          final rz = ArchitectRoofGeometry.roofUndersideZAt(
            roofStorey,
            cut.pointAt(s),
          );
          if (rz != null && (upperZ == null || rz < upperZ)) {
            upperZ = rz;
          }
        }
      }
      upperZ ??= metrics.roofMinUnderside ?? metrics.upperSlabBottom;
    }
    return (
      support: metrics.overheadSupport,
      upperZ: upperZ,
      ceilingZ: metrics.ceilingElevation,
      floorZ: floor.elevation,
    );
  }

  String? pickSlab(Offset point, double tolerance) {
    for (final r in regions.reversed.where((r) => r.slab)) {
      if (r.path.contains(point)) return r.sourceId;
    }
    for (final r in regions.reversed.where((r) => r.slab)) {
      if ([
        Offset(tolerance, 0),
        Offset(-tolerance, 0),
        Offset(0, tolerance),
        Offset(0, -tolerance),
      ].any((offset) => r.path.contains(point + offset))) {
        return r.sourceId;
      }
    }
    return null;
  }

  static List<_CutOpeningSpan> _findCutOpeningsOnWall(
    ArchitectWall wall,
    double storeyElevation,
    ArchitectSection cut,
  ) {
    final result = <_CutOpeningSpan>[];
    final zBase = storeyElevation + wall.baseOffset;
    final openings = [
      for (final d in wall.doors)
        (
          id: d.id,
          ratio: d.offsetRatio,
          width: d.width,
          height: d.height,
          sill: d.sillHeight,
          frame: d.frameThickness,
          depth: .07,
          panes: 1,
          isWindow: false,
        ),
      for (final w in wall.windows)
        (
          id: w.id,
          ratio: w.offsetRatio,
          width: w.width,
          height: w.height,
          sill: w.sillHeight,
          frame: w.resolvedStyle?.frameFaceWidth ?? w.frameThickness,
          depth: w.resolvedStyle?.frameDepth ?? .07,
          panes: w.panesCount,
          isWindow: true,
        ),
    ];

    (double, double)? clipLinearInterval(
      double s0,
      double s1,
      double valAt0,
      double deriv,
      double minVal,
      double maxVal,
    ) {
      if (deriv.abs() < 1e-9) {
        if (valAt0 < minVal || valAt0 > maxVal) return null;
        return (s0, s1);
      }
      final tA = (minVal - valAt0) / deriv;
      final tB = (maxVal - valAt0) / deriv;
      final lo = math.max(s0, math.min(tA, tB));
      final hi = math.min(s1, math.max(tA, tB));
      return hi > lo ? (lo, hi) : null;
    }

    for (final op in openings) {
      final axis = wall.openingAxis(op.ratio);
      final wallVec = axis.$2 - axis.$1;
      final wallLen = wallVec.distance;
      if (wallLen < 1e-4) continue;
      final u = wallVec / wallLen;
      final n = Offset(-u.dy, u.dx);
      final center = axis.$1 + u * (op.ratio * wallLen);
      final halfW = op.width / 2.0;
      final halfT = wall.thickness / 2.0;

      final d0 = cut.start - center;
      final u0 = d0.dx * u.dx + d0.dy * u.dy;
      final du = cut.axis.dx * u.dx + cut.axis.dy * u.dy;
      final n0 = d0.dx * n.dx + d0.dy * n.dy;
      final dn = cut.axis.dx * n.dx + cut.axis.dy * n.dy;

      final spanU = clipLinearInterval(
        0.0,
        cut.length,
        u0,
        du,
        -halfW - 1e-5,
        halfW + 1e-5,
      );
      if (spanU == null) continue;
      final spanOp = clipLinearInterval(
        spanU.$1,
        spanU.$2,
        n0,
        dn,
        -halfT - 1e-5,
        halfT + 1e-5,
      );
      if (spanOp == null || spanOp.$2 - spanOp.$1 <= 1e-4) continue;

      var sMin = spanOp.$1;
      var sMax = spanOp.$2;
      final isCrossWallCut = dn.abs() > 0.15;
      if (isCrossWallCut) {
        // Normalize the station span to the full cut wall thickness across the two wall faces
        // so diagonal cuts grazing a jamb never leave stepped wall notches.
        final wallU = clipLinearInterval(
          0.0,
          cut.length,
          (cut.start - axis.$1).dx * u.dx + (cut.start - axis.$1).dy * u.dy,
          du,
          0.0,
          wallLen,
        );
        final wallN = clipLinearInterval(
          wallU?.$1 ?? 0.0,
          wallU?.$2 ?? cut.length,
          n0,
          dn,
          -halfT,
          halfT,
        );
        if (wallN != null && wallN.$2 - wallN.$1 > 1e-4) {
          sMin = wallN.$1;
          sMax = wallN.$2;
        }
      }

      result.add(
        _CutOpeningSpan(
          id: op.id,
          sMin: sMin,
          sMax: sMax,
          zBottom: zBase + op.sill,
          zTop: zBase + op.sill + op.height,
          frameThickness: op.frame.clamp(0.03, 0.08),
          isWindow: op.isWindow,
          isCrossWallCut: isCrossWallCut,
          frameStation: isCrossWallCut && op.isWindow
              ? (-wall.exteriorSign * wall.coreAsymmetry / 2 - n0) / dn
              : (sMin + sMax) / 2,
          frameDepth: op.depth / (isCrossWallCut && op.isWindow ? dn.abs() : 1),
          normalScale: isCrossWallCut ? 1 / dn.abs() : 1,
          exteriorDirection: dn * wall.exteriorSign >= 0 ? 1 : -1,
          exposed: wall.isExterior || wall.hasInsulation,
          panes: op.panes,
        ),
      );
    }
    return result;
  }

  static Path _buildCleanOpeningSectionProfile(
    _CutOpeningSpan op,
    Path clippedAperture,
  ) {
    final sMin = op.sMin;
    final sMax = op.sMax;
    final zBottom = op.zBottom;
    final zTop = op.zTop;
    final spanW = sMax - sMin;
    final spanH = zTop - zBottom;
    if (spanW <= 1e-4 || spanH <= 1e-4) return Path();

    final frameFace = math.min(op.frameThickness, spanH * 0.25);
    final raw = Path();
    if (op.isCrossWallCut) {
      final frameDepth = math.min(op.frameDepth, spanW * 0.8);
      final sMid = op.frameStation;
      if (op.isWindow) {
        void frame(double bottom, double top) {
          final outside = Path()
            ..addRect(
              Rect.fromLTRB(
                sMid - frameDepth / 2,
                bottom,
                sMid + frameDepth / 2,
                top,
              ),
            );
          final skin = math.min(.009, math.min(frameDepth, top - bottom) / 4);
          final hollow = Path()
            ..addRect(
              Rect.fromLTRB(
                sMid - frameDepth / 2 + skin,
                bottom + skin,
                sMid + frameDepth / 2 - skin,
                top - skin,
              ),
            );
          raw.addPath(
            Path.combine(PathOperation.difference, outside, hollow),
            Offset.zero,
          );
        }

        frame(zTop - frameFace, zTop);
        frame(zBottom, zBottom + frameFace);
        final glassHalf = math.min(.012 * op.normalScale, frameDepth * .25);
        for (final x in [sMid - glassHalf, sMid + glassHalf - .004]) {
          raw.addRect(
            Rect.fromLTRB(x, zBottom + frameFace, x + .004, zTop - frameFace),
          );
        }
        // Sash rebates and glazing beads; sparse outlines remain readable in print.
        final bead = math.min(.012, frameFace / 3);
        for (final z in [zBottom + frameFace, zTop - frameFace - bead]) {
          raw.addRect(
            Rect.fromLTRB(
              sMid - glassHalf - .008,
              z,
              sMid - glassHalf,
              z + bead,
            ),
          );
          raw.addRect(
            Rect.fromLTRB(
              sMid + glassHalf,
              z,
              sMid + glassHalf + .008,
              z + bead,
            ),
          );
        }
      } else {
        // Top head frame
        raw.addRect(
          Rect.fromLTRB(
            sMid - frameDepth / 2.0,
            zTop - frameFace,
            sMid + frameDepth / 2.0,
            zTop,
          ),
        );
        // Door leaf; window profiles are handled separately above.
        final leafHalf = math.min(.020, frameDepth * .35);
        final zLeafBottom = zBottom;
        final zLeafTop = zTop - frameFace;
        if (zLeafTop > zLeafBottom + 1e-4) {
          raw.addRect(
            Rect.fromLTRB(
              sMid - leafHalf,
              zLeafBottom,
              sMid + leafHalf,
              zLeafTop,
            ),
          );
        }
      }
    } else {
      // Longitudinal cut along the wall
      final jambW = math.min(frameFace, spanW * 0.25);
      raw.addRect(Rect.fromLTRB(sMin, zBottom, sMin + jambW, zTop));
      raw.addRect(Rect.fromLTRB(sMax - jambW, zBottom, sMax, zTop));
      raw.addRect(Rect.fromLTRB(sMin, zTop - frameFace, sMax, zTop));
      if (op.isWindow) {
        raw.addRect(Rect.fromLTRB(sMin, zBottom, sMax, zBottom + frameFace));
      }
      final zLeafBottom = op.isWindow ? zBottom + frameFace : zBottom;
      final zLeafTop = zTop - frameFace;
      if (op.isWindow) {
        for (var i = 1; i < op.panes; i++) {
          final x = sMin + spanW * i / op.panes;
          raw.addRect(
            Rect.fromLTRB(x - jambW / 2, zLeafBottom, x + jambW / 2, zLeafTop),
          );
        }
      }
      if (!op.isWindow &&
          sMax - jambW > sMin + jambW &&
          zLeafTop > zLeafBottom) {
        raw.addRect(
          Rect.fromLTRB(sMin + jambW, zLeafBottom, sMax - jambW, zLeafTop),
        );
      }
    }
    try {
      return Path.combine(PathOperation.intersect, raw, clippedAperture);
    } catch (_) {
      return raw;
    }
  }

  static Path _buildWindowSillSection(_CutOpeningSpan op) {
    final direction = op.exteriorDirection;
    final outside = direction > 0 ? op.sMax : op.sMin;
    final inside = direction > 0 ? op.sMin : op.sMax;
    final frame = op.frameStation;
    final depth = math.min(op.frameDepth, (op.sMax - op.sMin) * .8);
    final result = Path();
    // Interior stool meets the bottom frame and projects 20 mm beyond plaster.
    result.addPolygon([
      Offset(inside - direction * .02 * op.normalScale, op.zBottom),
      Offset(frame - direction * depth / 2, op.zBottom),
      Offset(frame - direction * depth / 2, op.zBottom - .02),
      Offset(inside - direction * .02 * op.normalScale, op.zBottom - .02),
    ], true);
    if (op.exposed) {
      // 45 mm beyond the finished facade (including insulation), a fall away
      // from the frame, and a downturned drip edge separated from the facade.
      final rear = frame + direction * depth / 2;
      final front = outside + direction * .045 * op.normalScale;
      result.addPolygon([
        Offset(rear, op.zBottom),
        Offset(front, op.zBottom - .015),
        Offset(front, op.zBottom - .045),
        Offset(front - direction * .008 * op.normalScale, op.zBottom - .045),
        Offset(front - direction * .008 * op.normalScale, op.zBottom - .033),
        Offset(rear, op.zBottom - .018),
      ], true);
    }
    return result;
  }

  static ({Path detailPath, Path envelope}) _buildFloorDrainSection(
    double sCenter,
    double grateWidth,
    double zFinishedFloor,
  ) {
    final gHalf = grateWidth / 2.0;
    final bHalf = (grateWidth * 0.65).clamp(0.06, 0.14) / 2.0;
    const pHalf = 0.020; // DN40/50 outlet stub

    final grateRect = Rect.fromLTRB(
      sCenter - gHalf,
      zFinishedFloor - 0.012,
      sCenter + gHalf,
      zFinishedFloor,
    );
    final bodyRect = Rect.fromLTRB(
      sCenter - bHalf,
      zFinishedFloor - 0.075,
      sCenter + bHalf,
      zFinishedFloor - 0.012,
    );
    final pipeRect = Rect.fromLTRB(
      sCenter - pHalf,
      zFinishedFloor - 0.115,
      sCenter + pHalf,
      zFinishedFloor - 0.075,
    );

    var detail = Path()..addRect(grateRect);
    detail = Path.combine(
      PathOperation.union,
      detail,
      Path()..addRect(bodyRect),
    );
    detail = Path.combine(
      PathOperation.union,
      detail,
      Path()..addRect(pipeRect),
    );
    return (detailPath: detail, envelope: detail);
  }

  static double _distToSegment2D(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 < 1e-8) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2).clamp(
      0.0,
      1.0,
    );
    return (p - (a + ab * t)).distance;
  }
}

class _CutOpeningSpan {
  final String id;
  final double sMin;
  final double sMax;
  final double zBottom;
  final double zTop;
  final double frameThickness;
  final bool isWindow;
  final bool isCrossWallCut;
  final double frameStation, frameDepth, exteriorDirection, normalScale;
  final bool exposed;
  final int panes;

  const _CutOpeningSpan({
    required this.id,
    required this.sMin,
    required this.sMax,
    required this.zBottom,
    required this.zTop,
    required this.frameThickness,
    required this.isWindow,
    required this.isCrossWallCut,
    required this.frameStation,
    required this.frameDepth,
    required this.normalScale,
    required this.exteriorDirection,
    required this.exposed,
    required this.panes,
  });
}
