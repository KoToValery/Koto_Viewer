import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_polygon_geometry.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../dxf_3d_viewer/models/mesh_3d.dart';
import '../models/architect_project.dart';
import '../rendering/architect_path_solid.dart';
import 'architect_automatic_pad_transitions.dart';
import 'architect_terrain_tin.dart';

/// Describes a single proposed terrain modification zone (outer grading region,
/// standalone flat pad, batter-sloped daylight zone, or cutout hole) that cuts
/// into and replaces [ArchitectProject.existingTerrain] locally.
class ArchitectTerrainModificationZone {
  final String sourceBoundaryId;
  final List<Offset> innerPolygon;
  final List<Offset> outerPolygon;
  final ArchitectTerrainEdgeTransition transition;
  final double slopeRatio;
  final bool isHoleOnly;
  final Map<int, ArchitectPadSlopeEdge> automaticSlopes;
  final Set<int> automaticLevelEdges;
  final Set<int> manualRetainingEdges;
  final double? padElevation;

  const ArchitectTerrainModificationZone({
    required this.sourceBoundaryId,
    required this.innerPolygon,
    required this.outerPolygon,
    required this.transition,
    required this.slopeRatio,
    this.isHoleOnly = false,
    this.automaticSlopes = const {},
    this.automaticLevelEdges = const {},
    this.manualRetainingEdges = const {},
    this.padElevation,
  });

  bool get hasDaylightRing =>
      (transition == ArchitectTerrainEdgeTransition.slope ||
          automaticSlopes.isNotEmpty) &&
      !isHoleOnly &&
      outerPolygon.length >= 3 &&
      innerPolygon.length >= 3;

  bool isRetainingPadEdge(int index) =>
      padElevation != null &&
      (transition == ArchitectTerrainEdgeTransition.retainingWall ||
          (transition == ArchitectTerrainEdgeTransition.automatic &&
              !automaticSlopes.containsKey(index) &&
              !automaticLevelEdges.contains(index)));
}

class ArchitectTerrainWallCoping {
  static const width = 0.20;
  static const height = 0.12;
  final Path footprint;
  final double baseElevation;
  final String sourceBoundaryId;

  const ArchitectTerrainWallCoping(
    this.footprint,
    this.baseElevation,
    this.sourceBoundaryId,
  );

  double get topElevation => baseElevation + height;

  List<Triangle3D> mesh(Color color) =>
      ArchitectPathSolid.extrude(
            footprint,
            baseElevation,
            topElevation,
            color,
            preserveShortEdges: true,
          )
          .where(
            (face) =>
                face.v0.z > baseElevation ||
                face.v1.z > baseElevation ||
                face.v2.z > baseElevation,
          )
          .toList();
}

/// Result of slicing the composite (Existing + Proposed) terrain along a section
/// or elevation cut line.
class ArchitectCompositeProfileResult {
  /// Solid final ground segments (Proposed inside modification zones, Existing
  /// outside; excludes building footprints and terrain cutout holes).
  final List<List<Offset>> finalSegments;

  /// Dashed Existing terrain segments emitted ONLY where original terrain
  /// differs from [finalSegments] (`|z_ex - z_final| > diffTolerance`) or passes
  /// through an excluded building cut / excavation hole.
  final List<List<Offset>> existingDiffSegments;
  /// Visible flat pad portions of the section profile, keyed by model ID.
  final Map<String, List<(Offset, Offset)>> padSegments;

  const ArchitectCompositeProfileResult({
    required this.finalSegments,
    required this.existingDiffSegments,
    this.padSegments = const {},
  });
}

class _IsolatedPadEntry {
  final ArchitectTerrainBoundary pad;
  final List<Offset> outerPolygon;
  final ArchitectTerrainSurface surface;
  final ArchitectTerrainTin? tin;

  const _IsolatedPadEntry({
    required this.pad,
    required this.outerPolygon,
    required this.surface,
    required this.tin,
  });
}

class _ExistingTerrainGeometry {
  final ArchitectTerrainSurface surface;
  final bool isActive;

  _ExistingTerrainGeometry(this.surface, {required bool useExisting})
    : isActive = useExisting && surface.isNotEmpty;

  late final tin = isActive ? ArchitectTerrainTin.of(surface) : null;
  late final seamSplits = isActive
      ? ArchitectTerrainComposite._extractSurfaceSegments(surface)
      : const <({Offset a, Offset b})>[];

  double? evaluateAt(Offset p) =>
      tin?.evaluateElevationAt(p) ??
      (isActive ? surface.evaluateElevationAt(p) : null);
}

typedef _IsolatedPadDraft = ({
  ArchitectTerrainBoundary pad,
  List<Offset> outerPoly,
  ArchitectTerrainSurface surface,
  ArchitectAutomaticPadTransitions? automatic,
});

class _CompositePlan {
  final ArchitectTerrainSurface effectiveExisting;
  final ArchitectTerrainSurface effectiveProposedHost;
  final List<ArchitectTerrainModificationZone> zones;
  final List<List<Offset>> proposedHolePolygons;
  final ArchitectTerrainTin? baseExistingTin;
  final ArchitectTerrainTin? existingOutTin;
  final ArchitectTerrainTin? proposedHostTin;
  final List<_IsolatedPadEntry> isolatedPads;
  final bool useExisting;
  final bool useProposed;

  const _CompositePlan({
    required this.effectiveExisting,
    required this.effectiveProposedHost,
    required this.zones,
    required this.proposedHolePolygons,
    required this.baseExistingTin,
    required this.existingOutTin,
    required this.proposedHostTin,
    required this.isolatedPads,
    required this.useExisting,
    required this.useProposed,
  });

  double? evaluateExisting(Offset p) {
    if (!useExisting) return null;
    return baseExistingTin?.evaluateElevationAt(p) ??
        effectiveExisting.evaluateElevationAt(p);
  }

  bool isInProposedHole(Offset p) {
    for (final hole in proposedHolePolygons) {
      if (BimPolygonGeometry.contains(hole, p)) return true;
    }
    return false;
  }

  bool isInModificationZone(Offset p) {
    for (final z in zones) {
      if (z.outerPolygon.length >= 3 &&
          BimPolygonGeometry.contains(z.outerPolygon, p)) {
        return true;
      }
    }
    return false;
  }

  String? visiblePadIdAt(Offset point) {
    if (useProposed) {
      for (final entry in isolatedPads.reversed) {
        if (!BimPolygonGeometry.contains(entry.outerPolygon, point)) continue;
        if (entry.pad.containsPoint(point)) return entry.pad.id;
        // The sloped ring can cover a pad below this modification.
        return null;
      }
      if ((!useExisting || isInModificationZone(point)) &&
          proposedHostTin?.evaluateElevationAt(point) != null) {
        return null;
      }
    }
    if (!useExisting) return null;
    for (final boundary in effectiveExisting.boundaries.reversed) {
      if (boundary.isFlatPad && !boundary.isHole && boundary.containsPoint(point)) {
        return boundary.id;
      }
    }
    return null;
  }

  double? evaluateFinal(Offset p) {
    if (useProposed) {
      if (isInProposedHole(p)) return null;
      // Isolated pads (retaining wall or batter slope) take top priority inside their footprint/daylight ring.
      for (final entry in isolatedPads.reversed) {
        if (entry.outerPolygon.length >= 3 &&
            BimPolygonGeometry.contains(entry.outerPolygon, p)) {
          if (entry.pad.containsPoint(p)) {
            return entry.pad.elevation;
          }
          final zPad =
              entry.tin?.evaluateElevationAt(p) ??
              entry.surface.evaluateElevationAt(p);
          if (zPad != null) return zPad;
        }
      }
      if (proposedHostTin != null && (!useExisting || isInModificationZone(p))) {
        final zHost = proposedHostTin!.evaluateElevationAt(p);
        if (zHost != null) return zHost;
      } else if (!useExisting && effectiveProposedHost.isNotEmpty) {
        final zHost = effectiveProposedHost.evaluateElevationAt(p);
        if (zHost != null) return zHost;
      }
    }
    if (useExisting) {
      return existingOutTin?.evaluateElevationAt(p) ??
          baseExistingTin?.evaluateElevationAt(p) ??
          effectiveExisting.evaluateElevationAt(p);
    }
    return null;
  }
}

/// Reusable cached terrain sampler for fast repeated elevation queries at
/// arbitrary 2D points (e.g. fence piers, bay intervals, pathways, sections).
class ArchitectTerrainSampler {
  final _CompositePlan? _plan;
  final ArchitectTerrainSurface? _existingOnly;

  const ArchitectTerrainSampler._({
    _CompositePlan? plan,
    ArchitectTerrainSurface? existingOnly,
  }) : _plan = plan,
       _existingOnly = existingOnly;

  bool get isEmpty => _plan == null && _existingOnly == null;

  /// Evaluates the final composite ground elevation Z at [point], or `null` if
  /// no terrain covers [point] (or [point] lies inside a cutout hole).
  double? evaluateAt(Offset point) {
    if (_plan != null) return _plan.evaluateFinal(point);
    return _existingOnly?.evaluateElevationAt(point);
  }
}

/// Shared geometry engine that composes [ArchitectProject.existingTerrain] and
/// [ArchitectProject.proposedTerrain] into a single seamless final terrain for
/// 3D meshing, sections, elevations, 2D site plan clipping, and ground-level
/// element placement.
// TOC: [TAG:TERRAIN_COMPOSITE_SOURCES], sliceCompositeProfiles, _buildPlan
class ArchitectTerrainComposite {
  static const existingSelectionId = 'terrain_existing';
  static const proposedSelectionId = 'terrain_proposed';

  static ArchitectTerrainState? selectionState(String id) => switch (id) {
    existingSelectionId => ArchitectTerrainState.existing,
    proposedSelectionId => ArchitectTerrainState.proposed,
    _ => null,
  };

  static String selectionIdAt(
    ArchitectTerrainSurface surface,
    Offset point,
    String surfaceId,
  ) {
    final boundaries = surface.boundaries.reversed.where((b) => !b.isHole);
    for (final boundary in boundaries.where((b) => b.isFlatPad)) {
      if (boundary.containsPoint(point)) return boundary.id;
    }
    for (final boundary in boundaries.where((b) => !b.isFlatPad)) {
      if (boundary.containsPoint(point)) return boundary.id;
    }
    return surfaceId;
  }
  static const double defaultDiffTolerance = 0.005;
  static final _automaticPlanZones =
      Expando<Expando<List<ArchitectTerrainModificationZone>>>();

  /// Creates a reusable [ArchitectTerrainSampler] so callers performing dozens
  /// or hundreds of point queries (e.g. 3D fence/pathway builders, sections)
  /// build the composite TIN plan only once.
  static ArchitectTerrainSampler createSampler(
    ArchitectProject project, {
    bool respectLayerVisibility = false,
  }) {
    final useEx =
        project.existingTerrain.isNotEmpty &&
        (!respectLayerVisibility ||
            project.isLayerVisible(ArchitectLayer.terrainExistingLayerId));
    final useProp =
        project.proposedTerrain.isNotEmpty &&
        (!respectLayerVisibility ||
            project.isLayerVisible(ArchitectLayer.terrainProposedLayerId));
    if (!useEx && !useProp) {
      return const ArchitectTerrainSampler._();
    }
    if (!useProp) {
      return ArchitectTerrainSampler._(existingOnly: project.existingTerrain);
    }
    final plan = _buildPlan(
      existing: project.existingTerrain,
      proposed: project.proposedTerrain,
      useExisting: useEx,
      useProposed: true,
      buildingCutouts: const [],
    );
    return ArchitectTerrainSampler._(plan: plan);
  }

  /// Resolves proposed footprints and daylight rings for the 2D Site Plan.
  static List<ArchitectTerrainModificationZone> resolveModificationZones(
    ArchitectProject project,
  ) {
    final proposed = project.proposedTerrain;
    final existing = project.existingTerrain;
    if (proposed.isEmpty) return const [];
    final usesAutomatic = proposed.boundaries.any(_isAutomaticPad);
    final cache = usesAutomatic
        ? (_automaticPlanZones[proposed] ??=
              Expando<List<ArchitectTerrainModificationZone>>())
        : null;
    final cached = cache?[existing];
    if (cached != null) return cached;
    final layout = _resolveProposedLayout(
      proposed,
      _ExistingTerrainGeometry(existing, useExisting: true),
    );
    if (cache != null) {
      final zones = List<ArchitectTerrainModificationZone>.unmodifiable(
        layout.zones,
      );
      cache[existing] = zones;
      return zones;
    }
    return layout.zones;
  }

  static bool _isAutomaticPad(ArchitectTerrainBoundary boundary) =>
      boundary.isFlatPad &&
      !boundary.isHole &&
      boundary.effectiveEdgeTransition == ArchitectTerrainEdgeTransition.automatic;

  /// A shallow crown on the pad side of each retaining edge. Clip it to the
  /// visible pad before the plan, profiles and mesh consume the same footprint.
  static List<ArchitectTerrainWallCoping> retainingWallCopings(
    List<ArchitectTerrainModificationZone> zones, {
    List<List<Offset>> cutouts = const [],
  }) {
    if (!zones.any((zone) => zone.padElevation != null)) return const [];
    final copings = <ArchitectTerrainWallCoping>[];
    final terraceToes = [
      for (final zone in zones)
        for (final slope in zone.automaticSlopes.values)
          if (slope.terraceElevation != null) slope,
    ];
    final occupied = [
      for (final hole in cutouts)
        if (hole.length >= 3) Path()..addPolygon(hole, true),
    ];
    for (final zone in zones.reversed) {
      final baseElevation = zone.padElevation;
      final polygon = zone.innerPolygon;
      if (baseElevation == null || polygon.length < 3) continue;
      final strip = Path();
      for (var i = 0; i < polygon.length; i++) {
        if (!zone.isRetainingPadEdge(i)) continue;
        final a = polygon[i];
        final b = polygon[(i + 1) % polygon.length];
        final width =
            BimPolygonGeometry.normal(polygon, i) *
            ArchitectTerrainWallCoping.width;
        if (width == Offset.zero) continue;
        final continuousToes =
            zone.transition == ArchitectTerrainEdgeTransition.automatic &&
                !zone.manualRetainingEdges.contains(i)
            ? terraceToes.where(
                (slope) =>
                    (slope.terraceElevation! - baseElevation).abs() <= 1e-3,
              )
            : const <ArchitectPadSlopeEdge>[];
        _addCopingStrip(strip, a, b, width, continuousToes);
      }
      if (!strip.getBounds().isEmpty) {
        var crown = Path.combine(
          PathOperation.intersect,
          strip,
          Path()..addPolygon(polygon, true),
        );
        for (final clip in occupied) {
          if (crown.getBounds().overlaps(clip.getBounds())) {
            crown = Path.combine(PathOperation.difference, crown, clip);
          }
        }
        if (!crown.getBounds().isEmpty) {
          copings.add(
            ArchitectTerrainWallCoping(crown, baseElevation, zone.sourceBoundaryId),
          );
        }
      }
      occupied.add(Path()..addPolygon(zone.outerPolygon, true));
    }
    return copings;
  }

  static void _addCopingStrip(
    Path strip,
    Offset a,
    Offset b,
    Offset width,
    Iterable<ArchitectPadSlopeEdge> continuousToes,
  ) {
    final direction = b - a;
    final gaps = <(double, double)>[];
    for (final slope in continuousToes) {
      for (var i = 1; i < slope.samples.length; i++) {
        final first = slope.samples[i - 1].toe;
        final last = slope.samples[i].toe;
        if (BimLineGeometry.cross(direction, first - a).abs() >
                1e-5 * direction.distance ||
            BimLineGeometry.cross(direction, last - a).abs() >
                1e-5 * direction.distance) {
          continue;
        }
        final u = BimLineGeometry.parameter(first, a, b);
        final v = BimLineGeometry.parameter(last, a, b);
        if ((u - v).abs() > 1e-6) gaps.add((math.min(u, v), math.max(u, v)));
      }
    }
    gaps.sort((a, b) => a.$1.compareTo(b.$1));
    var start = 0.0;
    for (final (low, high) in [...gaps, (1.0, 1.0)]) {
      if ((low - start) * direction.distance > 1e-4) {
        final p = a + direction * start;
        final q = a + direction * low;
        strip.addPolygon([p, q, q - width, p - width], true);
      }
      start = math.max(start, high);
    }
  }

  /// Evaluates the final composite ground elevation Z at [point] in model
  /// coordinates, honoring local proposed zones, batter slopes, retaining pads,
  /// cutout holes, and surrounding existing terrain.
  static double? evaluateFinalElevationAt(
    ArchitectProject project,
    Offset point, {
    bool respectLayerVisibility = false,
  }) => createSampler(
    project,
    respectLayerVisibility: respectLayerVisibility,
  ).evaluateAt(point);

  // --- SUBSECTION: [TAG:TERRAIN_COMPOSITE_SOURCES] Composite mesh and BIM source mapping ---
  /// Builds a single watertight 3D mesh for the final composite terrain surface
  /// (Existing clipped outside Proposed modification zones ∪ Proposed inside,
  /// minus [buildingCutouts]), with zero overlapping XY surfaces.
  static List<Triangle3D> buildCompositeMesh3D(
    ArchitectProject project, {
    required List<List<Offset>> buildingCutouts,
    required Color topColor,
    required Color sideColor,
    required Color bottomColor,
    Color retainingWallColor = const Color(0xFF9E9A92),
    double skirtDepth = 1.0,
    bool respectLayerVisibility = true,
    Map<Triangle3D, String>? sources,
  }) {
    final useEx =
        project.existingTerrain.isNotEmpty &&
        (!respectLayerVisibility ||
            project.isLayerVisible(ArchitectLayer.terrainExistingLayerId));
    final useProp =
        project.proposedTerrain.isNotEmpty &&
        (!respectLayerVisibility ||
            project.isLayerVisible(ArchitectLayer.terrainProposedLayerId));
    if (!useEx && !useProp) return const [];

    final plan = _buildPlan(
      existing: project.existingTerrain,
      proposed: project.proposedTerrain,
      useExisting: useEx,
      useProposed: useProp,
      buildingCutouts: buildingCutouts,
    );

    final triangles = <ArchitectTinTriangle>[
      if (plan.existingOutTin != null) ...plan.existingOutTin!.triangles,
      if (plan.proposedHostTin != null) ...plan.proposedHostTin!.triangles,
      for (final pad in plan.isolatedPads)
        if (pad.tin != null) ...pad.tin!.triangles,
    ];
    if (triangles.isEmpty) return const [];

    final owners = <ArchitectTinTriangle, String>{};
    final proposedIds = <String>{
      if (sources != null)
        for (final boundary in project.proposedTerrain.boundaries) boundary.id,
    };
    if (sources != null) {
      for (final tri
          in plan.existingOutTin?.triangles ?? const <ArchitectTinTriangle>[]) {
        owners[tri] = selectionIdAt(
          project.existingTerrain,
          (tri.a + tri.b + tri.c) / 3,
          existingSelectionId,
        );
      }
      for (final tri
          in plan.proposedHostTin?.triangles ?? const <ArchitectTinTriangle>[]) {
        final point = (tri.a + tri.b + tri.c) / 3;
        var id = selectionIdAt(project.proposedTerrain, point, proposedSelectionId);
        if (id == proposedSelectionId) {
          for (final zone in plan.zones.reversed) {
            if (proposedIds.contains(zone.sourceBoundaryId) &&
                BimPolygonGeometry.contains(zone.outerPolygon, point)) {
              id = zone.sourceBoundaryId;
              break;
            }
          }
        }
        owners[tri] = id;
      }
      for (final pad in plan.isolatedPads) {
        for (final tri in pad.tin?.triangles ?? const <ArchitectTinTriangle>[]) {
          owners[tri] = pad.pad.id;
        }
      }
    }
    final terrain = ArchitectTerrainTin.buildSolidFromTriangles(
      triangles,
      topColor: topColor,
      sideColor: sideColor,
      bottomColor: bottomColor,
      retainingWallColor: retainingWallColor,
      skirtDepth: skirtDepth,
      sourceOf: sources == null ? null : (triangle) => owners[triangle],
      sources: sources,
    );
    for (final coping in retainingWallCopings(plan.zones, cutouts: [
      ...plan.proposedHolePolygons,
      ...buildingCutouts,
    ])) {
      final mesh = coping.mesh(retainingWallColor);
      terrain.addAll(mesh);
      if (sources != null) {
        for (final face in mesh) {
          sources[face] = proposedIds.contains(coping.sourceBoundaryId)
              ? coping.sourceBoundaryId
              : proposedSelectionId;
        }
      }
    }
    return terrain;
  }

  /// Slices the composite terrain along [start] -> [end] for Sections or
  /// Elevations, producing:
  /// - `finalSegments`: solid final ground line (stopping at [excludedIntervals]
  ///   and cutout holes).
  /// - `existingDiffSegments`: dashed original ground line ONLY where existing
  ///   elevation differs from final ground by more than [diffTolerance] (or under
  ///   [excludedIntervals] / cutout holes when [includeUnderExcluded] is true).
  static ArchitectCompositeProfileResult sliceCompositeProfiles({
    required ArchitectTerrainSurface existing,
    required ArchitectTerrainSurface proposed,
    required Offset start,
    required Offset end,
    bool existingVisible = true,
    bool proposedVisible = true,
    List<(double, double)> excludedIntervals = const [],
    double stationShift = 0.0,
    bool includeUnderExcluded = true,
    bool includePadSegments = false,
    double diffTolerance = defaultDiffTolerance,
    List<Offset>? overrideFinalProfile,
  }) {
    final totalLen = (end - start).distance;
    if (totalLen < 0.05) {
      return const ArchitectCompositeProfileResult(
        finalSegments: [],
        existingDiffSegments: [],
      );
    }

    final useEx = existingVisible && existing.isNotEmpty;
    final useProp = proposedVisible && proposed.isNotEmpty;
    if (!useEx &&
        !useProp &&
        (overrideFinalProfile == null || overrideFinalProfile.length < 2)) {
      return const ArchitectCompositeProfileResult(
        finalSegments: [],
        existingDiffSegments: [],
      );
    }

    final dir = (end - start) / totalLen;
    final plan = _buildPlan(
      existing: existing,
      proposed: proposed,
      useExisting: useEx,
      useProposed: useProp,
      buildingCutouts: const [],
    );
    final copings = overrideFinalProfile != null && overrideFinalProfile.length >= 2
        ? const <ArchitectTerrainWallCoping>[]
        : retainingWallCopings(plan.zones, cutouts: plan.proposedHolePolygons);

    // 1. Gather all candidate station values along [0, totalLen].
    final stations = <double>{0.0, totalLen};
    final step = (totalLen / 40.0).clamp(0.20, 0.85);
    for (var s = step; s < totalLen; s += step) {
      stations.add(s);
    }

    void addSurfaceStations(ArchitectTerrainSurface surf, ArchitectTerrainTin? tin) {
      if (surf.isEmpty) return;
      for (final c in surf.contours) {
        final pts = c.resolvedPolyline(samplesPerSpan: 6);
        final count = c.closed ? pts.length : pts.length - 1;
        for (var i = 0; i < count; i++) {
          final hit = _raySegmentIntersectionStation(
            start,
            dir,
            totalLen,
            pts[i],
            pts[(i + 1) % pts.length],
          );
          if (hit != null) stations.add(hit);
        }
      }
      for (final b in surf.boundaries) {
        for (var i = 0; i < b.polygon.length; i++) {
          final hit = _raySegmentIntersectionStation(
            start,
            dir,
            totalLen,
            b.polygon[i],
            b.polygon[(i + 1) % b.polygon.length],
          );
          if (hit != null) stations.add(hit);
        }
      }
      if (tin != null) {
        for (final hitPt in tin.intersectionStations(start, end)) {
          final s = (hitPt.dx - start.dx) * dir.dx + (hitPt.dy - start.dy) * dir.dy;
          if (s >= 0.0 && s <= totalLen) stations.add(s);
        }
      }
    }

    if (useEx) {
      addSurfaceStations(plan.effectiveExisting, plan.baseExistingTin);
      addSurfaceStations(plan.effectiveExisting, plan.existingOutTin);
    }
    if (useProp) {
      addSurfaceStations(plan.effectiveProposedHost, plan.proposedHostTin);
      for (final pad in plan.isolatedPads) {
        addSurfaceStations(pad.surface, pad.tin);
      }
    }
    for (final z in plan.zones) {
      for (final poly in [z.innerPolygon, z.outerPolygon]) {
        for (var i = 0; i < poly.length; i++) {
          final hit = _raySegmentIntersectionStation(
            start,
            dir,
            totalLen,
            poly[i],
            poly[(i + 1) % poly.length],
          );
          if (hit != null) stations.add(hit);
        }
      }
    }
    for (final coping in copings) {
      for (final loop in ArchitectPathSolid.contours(
        coping.footprint,
        preserveShortEdges: true,
      )) {
        for (var i = 0; i < loop.length; i++) {
          final hit = _raySegmentIntersectionStation(
            start, dir, totalLen, loop[i], loop[(i + 1) % loop.length],
          );
          if (hit != null) stations.add(hit);
        }
      }
    }
    if (overrideFinalProfile != null) {
      for (final p in overrideFinalProfile) {
        final s = p.dx - stationShift;
        if (s >= 0.0 && s <= totalLen) stations.add(s);
      }
    }

    // 2. Collect excluded intervals (building footprints + active cutout holes).
    final combinedExcluded = <(double, double)>[...excludedIntervals];
    void addHoleExclusions(List<List<Offset>> holes) {
      for (final hole in holes) {
        if (hole.length < 3) continue;
        final hits = <double>[];
        for (var i = 0; i < hole.length; i++) {
          final hit = _raySegmentIntersectionStation(
            start,
            dir,
            totalLen,
            hole[i],
            hole[(i + 1) % hole.length],
          );
          if (hit != null) hits.add(hit);
        }
        if (hits.length >= 2) {
          hits.sort();
          for (var i = 0; i + 1 < hits.length; i += 2) {
            combinedExcluded.add((hits[i], hits[i + 1]));
          }
        }
      }
    }

    if (useProp) {
      addHoleExclusions(plan.proposedHolePolygons);
    } else if (useEx) {
      addHoleExclusions([
        for (final b in existing.boundaries)
          if (b.isHole && b.polygon.length >= 3) b.polygon,
      ]);
    }

    for (final iv in combinedExcluded) {
      if (iv.$1 > 0.0 && iv.$1 < totalLen) stations.add(iv.$1);
      if (iv.$2 > 0.0 && iv.$2 < totalLen) stations.add(iv.$2);
    }

    double? evalOverride(double s) {
      final poly = overrideFinalProfile;
      if (poly == null || poly.length < 2) return null;
      final x = s + stationShift;
      if (x < poly.first.dx - 1e-4 || x > poly.last.dx + 1e-4) return null;
      for (var i = 0; i + 1 < poly.length; i++) {
        final a = poly[i];
        final b = poly[i + 1];
        if (x >= a.dx - 1e-4 && x <= b.dx + 1e-4) {
          final dx = b.dx - a.dx;
          if (dx.abs() < 1e-6) return a.dy;
          final t = ((x - a.dx) / dx).clamp(0.0, 1.0);
          return a.dy + (b.dy - a.dy) * t;
        }
      }
      return null;
    }

    bool isInExcluded(double s) {
      for (final iv in combinedExcluded) {
        if (s > iv.$1 + 1e-5 && s < iv.$2 - 1e-5) return true;
      }
      return false;
    }

    double? evalFinalAtStation(double s) {
      if (overrideFinalProfile != null && overrideFinalProfile.length >= 2) {
        return evalOverride(s);
      }
      if (isInExcluded(s)) return null;
      return plan.evaluateFinal(start + dir * s);
    }

    double? evalExistingAtStation(double s) {
      if (!useEx) return null;
      return plan.evaluateExisting(start + dir * s);
    }

    // 3. Insert exact cut-to-fill zero-crossing stations where z_ex == z_final.
    final sortedBase = _dedupeSortedStations(stations);
    if (useEx && (useProp || overrideFinalProfile != null)) {
      for (var i = 0; i + 1 < sortedBase.length; i++) {
        final s0 = sortedBase[i];
        final s1 = sortedBase[i + 1];
        if (s1 - s0 < 1e-3) continue;
        final probe0 = s0 + math.min(1e-4, (s1 - s0) * 0.1);
        final probe1 = s1 - math.min(1e-4, (s1 - s0) * 0.1);
        final zEx0 = evalExistingAtStation(probe0);
        final zEx1 = evalExistingAtStation(probe1);
        final zFin0 = evalFinalAtStation(probe0);
        final zFin1 = evalFinalAtStation(probe1);
        if (zEx0 == null || zEx1 == null || zFin0 == null || zFin1 == null) {
          continue;
        }
        final d0 = zEx0 - zFin0;
        final d1 = zEx1 - zFin1;
        if ((d0 > diffTolerance && d1 < -diffTolerance) ||
            (d0 < -diffTolerance && d1 > diffTolerance)) {
          final t = (-d0 / (d1 - d0)).clamp(0.0, 1.0);
          stations.add(probe0 + (probe1 - probe0) * t);
        }
      }
    }

    final sorted = _dedupeSortedStations(stations);

    double? evalDrawnProfile(double s) {
      final z = evalFinalAtStation(s);
      if (z == null) return null;
      final point = start + dir * s;
      for (final coping in copings) {
        if (coping.footprint.contains(point)) {
          return math.max(z, coping.topElevation);
        }
      }
      return z;
    }

    // 4. Build solid final profile segments (honoring vertical retaining steps!).
    final finalSegments = <List<Offset>>[];
    final padSegments = <String, List<(Offset, Offset)>>{};
    final trackPads = includePadSegments &&
        (plan.isolatedPads.isNotEmpty ||
            (useEx && existing.boundaries.any((b) => b.isFlatPad && !b.isHole)));
    if (overrideFinalProfile != null && overrideFinalProfile.length >= 2) {
      finalSegments.add(List<Offset>.of(overrideFinalProfile));
    } else {
      List<Offset>? currentFinal;
      for (var i = 0; i + 1 < sorted.length; i++) {
        final s0 = sorted[i];
        final s1 = sorted[i + 1];
        if (s1 - s0 < 1e-4) continue;
        final sMid = (s0 + s1) * 0.5;
        if (isInExcluded(sMid)) {
          if (currentFinal != null && currentFinal.length >= 2) {
            finalSegments.add(currentFinal);
          }
          currentFinal = null;
          continue;
        }
        final eps = math.min(1e-4, (s1 - s0) * 0.1);
        final z0 = evalDrawnProfile(s0 + eps);
        final z1 = evalDrawnProfile(s1 - eps);
        if (z0 == null || z1 == null) {
          if (currentFinal != null && currentFinal.length >= 2) {
            finalSegments.add(currentFinal);
          }
          currentFinal = null;
          continue;
        }
        final p0 = Offset(s0 + stationShift, z0);
        final p1 = Offset(s1 + stationShift, z1);
        if (trackPads) {
          final padId = plan.visiblePadIdAt(start + dir * sMid);
          if (padId != null) (padSegments[padId] ??= []).add((p0, p1));
        }
        if (currentFinal == null) {
          currentFinal = [p0, p1];
        } else {
          if ((currentFinal.last.dx - p0.dx).abs() > 1e-4 ||
              (currentFinal.last.dy - p0.dy).abs() > 1e-4) {
            currentFinal.add(p0);
          }
          currentFinal.add(p1);
        }
      }
      if (currentFinal != null && currentFinal.length >= 2) {
        finalSegments.add(currentFinal);
      }
    }

    // 5. Build filtered dashed Existing segments ONLY where differing or under building/hole.
    final existingDiffSegments = <List<Offset>>[];
    if (useEx) {
      List<Offset>? currentDiff;
      for (var i = 0; i + 1 < sorted.length; i++) {
        final s0 = sorted[i];
        final s1 = sorted[i + 1];
        if (s1 - s0 < 1e-4) continue;
        final eps = math.min(1e-4, (s1 - s0) * 0.1);
        final sMid = (s0 + s1) * 0.5;
        final zEx0 = evalExistingAtStation(s0 + eps);
        final zEx1 = evalExistingAtStation(s1 - eps);
        final zExMid = evalExistingAtStation(sMid);
        if (zEx0 == null || zEx1 == null || zExMid == null) {
          if (currentDiff != null && currentDiff.length >= 2) {
            existingDiffSegments.add(currentDiff);
          }
          currentDiff = null;
          continue;
        }

        final excludedMid = isInExcluded(sMid);
        final zFinMid = evalFinalAtStation(sMid);
        final zFin0 = evalFinalAtStation(s0 + eps);
        final zFin1 = evalFinalAtStation(s1 - eps);

        final bool keep;
        if (excludedMid) {
          keep = includeUnderExcluded;
        } else if (zFinMid == null) {
          keep = true;
        } else {
          final maxDiff = math.max(
            (zExMid - zFinMid).abs(),
            math.max(
              zFin0 != null ? (zEx0 - zFin0).abs() : 0.0,
              zFin1 != null ? (zEx1 - zFin1).abs() : 0.0,
            ),
          );
          keep = maxDiff > diffTolerance;
        }

        if (!keep) {
          if (currentDiff != null && currentDiff.length >= 2) {
            existingDiffSegments.add(currentDiff);
          }
          currentDiff = null;
          continue;
        }

        final p0 = Offset(s0 + stationShift, zEx0);
        final p1 = Offset(s1 + stationShift, zEx1);
        if (currentDiff == null) {
          currentDiff = [p0, p1];
        } else {
          if ((currentDiff.last - p0).distance > 1e-3) {
            if (currentDiff.length >= 2) {
              existingDiffSegments.add(currentDiff);
            }
            currentDiff = [p0, p1];
          } else {
            currentDiff.add(p1);
          }
        }
      }
      if (currentDiff != null && currentDiff.length >= 2) {
        existingDiffSegments.add(currentDiff);
      }
    }

    return ArchitectCompositeProfileResult(
      finalSegments: finalSegments,
      existingDiffSegments: existingDiffSegments,
      padSegments: padSegments,
    );
  }

  // ===========================================================================
  // INTERNAL COMPOSITE PLANNING & DAYLIGHT BATTER GEOMETRY
  // ===========================================================================

  static ({
    ArchitectTerrainSurface host,
    List<ArchitectTerrainModificationZone> zones,
    List<List<Offset>> holes,
    List<_IsolatedPadDraft> padDrafts,
    double? Function(Offset) evaluateSurroundingAt,
  })
  _resolveProposedLayout(
    ArchitectTerrainSurface proposed,
    _ExistingTerrainGeometry ground,
  ) {
    final explicitOuters = [
      for (final b in proposed.boundaries)
        if (!b.isHole && !b.isFlatPad && b.polygon.length >= 3) b,
    ];
    final pads = [
      for (final b in proposed.boundaries)
        if (b.isFlatPad && !b.isHole && b.polygon.length >= 3) b,
    ];
    final holes = [
      for (final b in proposed.boundaries)
        if (b.isHole && b.polygon.length >= 3) b,
    ];
    final proposedHolePolys = [for (final h in holes) h.polygon];

    // Assemble the proposed host surface (everything in Proposed EXCEPT
    // flat pads, which are isolated so retaining walls / batter slopes never
    // distort the surrounding TIN out to distant site corners).
    final hostBoundaries = <ArchitectTerrainBoundary>[];
    final hostSpots = <ArchitectTerrainSpot>[...proposed.spots];
    final zones = <ArchitectTerrainModificationZone>[];

    for (final bnd in explicitOuters) {
      final transition = bnd.effectiveEdgeTransition;
      if (transition == ArchitectTerrainEdgeTransition.slope &&
          ground.isActive) {
        final daylight = computeDaylightPolygon(
          innerPolygon: bnd.polygon,
          proposedElevationAtVertex: (i) => bnd.vertexElevationAt(i),
          existingElevationAt: ground.evaluateAt,
          slopeRatio: bnd.slopeRatio,
        );
        hostBoundaries.add(
          ArchitectTerrainBoundary(
            id: '${bnd.id}__daylight',
            polygon: daylight,
            elevation: bnd.elevation,
            autoInterpolateElevation: true,
            edgeTransition: ArchitectTerrainEdgeTransition.matchExisting,
            slopeRatio: bnd.slopeRatio,
          ),
        );
        for (var i = 0; i < bnd.polygon.length; i++) {
          hostSpots.add(
            ArchitectTerrainSpot(
              id: '${bnd.id}__crest_$i',
              position: bnd.polygon[i],
              elevation: bnd.vertexElevationAt(i),
            ),
          );
        }
        zones.add(
          ArchitectTerrainModificationZone(
            sourceBoundaryId: bnd.id,
            innerPolygon: bnd.polygon,
            outerPolygon: daylight,
            transition: transition,
            slopeRatio: bnd.slopeRatio,
          ),
        );
      } else {
        hostBoundaries.add(bnd);
        zones.add(
          ArchitectTerrainModificationZone(
            sourceBoundaryId: bnd.id,
            innerPolygon: bnd.polygon,
            outerPolygon: bnd.polygon,
            transition: transition,
            slopeRatio: bnd.slopeRatio,
          ),
        );
      }
    }

    // Proposed contours/spots with no explicit outer boundary and no pads -> auto-zone.
    if (explicitOuters.isEmpty &&
        pads.isEmpty &&
        holes.isEmpty &&
        (proposed.contours.isNotEmpty || proposed.spots.isNotEmpty)) {
      final b = proposed.bounds;
      if (b != null && !b.isEmpty) {
        final rect = b.inflate(1.5);
        final poly = [
          rect.topLeft,
          rect.topRight,
          rect.bottomRight,
          rect.bottomLeft,
        ];
        hostBoundaries.add(
          ArchitectTerrainBoundary(
            id: '${proposed.id}__auto_zone',
            polygon: poly,
            autoInterpolateElevation: true,
            edgeTransition: ArchitectTerrainEdgeTransition.matchExisting,
          ),
        );
        zones.add(
          ArchitectTerrainModificationZone(
            sourceBoundaryId: '${proposed.id}__auto_zone',
            innerPolygon: poly,
            outerPolygon: poly,
            transition: ArchitectTerrainEdgeTransition.matchExisting,
            slopeRatio: 1.5,
          ),
        );
      }
    }

    // Keep holes on host surface too.
    hostBoundaries.addAll(holes);
    for (final h in holes) {
      final c = _polygonCentroid(h.polygon);
      final insideHost = explicitOuters.any(
        (o) => BimPolygonGeometry.contains(o.polygon, c),
      );
      if (!insideHost) {
        zones.add(
          ArchitectTerrainModificationZone(
            sourceBoundaryId: h.id,
            innerPolygon: h.polygon,
            outerPolygon: h.polygon,
            transition: ArchitectTerrainEdgeTransition.retainingWall,
            slopeRatio: h.slopeRatio,
            isHoleOnly: true,
          ),
        );
      }
    }

    final hasHostSurface =
        hostBoundaries.any((b) => !b.isHole && !b.isFlatPad);
    final rawProposedHost = hasHostSurface
        ? proposed.copyWith(boundaries: hostBoundaries, spots: hostSpots)
        : const ArchitectTerrainSurface(state: ArchitectTerrainState.proposed);

    // A sloped pad needs surrounding elevations to locate its daylight ring.
    // Flat footprints can be resolved without ever sampling the host.
    late final baseProposedHostTin = rawProposedHost.isNotEmpty
        ? ArchitectTerrainTin.build(
            rawProposedHost,
            boundaryElevationAt: ground.isActive ? ground.evaluateAt : null,
            seamSplitSegments: ground.seamSplits,
          )
        : null;

    double? evalSurroundingForPad(Offset p) =>
        baseProposedHostTin?.evaluateElevationAt(p) ?? ground.evaluateAt(p);

    double? gradeAt(Offset p) =>
        baseProposedHostTin?.evaluateElevationAt(p) ??
        ground.tin?.evaluateElevationAt(p);

    final drafts = <ArchitectTerrainBoundary, _IsolatedPadDraft>{};
    final padZones =
        <ArchitectTerrainBoundary, ArchitectTerrainModificationZone>{};
    final automaticPads = pads.where(_isAutomaticPad).toList()
      ..sort((a, b) {
        final order = b.elevation.compareTo(a.elevation);
        return order == 0 ? a.id.compareTo(b.id) : order;
      });

    // Fit automatic slopes around explicit footprints and higher terraces first.
    for (final pad in [
      ...pads.where((p) => !_isAutomaticPad(p)),
      ...automaticPads,
    ]) {
      final transition = pad.effectiveEdgeTransition;
      final List<Offset> outerPoly;
      final ArchitectTerrainSurface padSurface;
      ArchitectAutomaticPadTransitions? automatic;

      if (_isAutomaticPad(pad)) {
        automatic = ArchitectAutomaticPadTransitions.resolve(
          pad,
          otherPads: [
            for (final neighbor in pads)
              if (neighbor != pad) neighbor,
          ],
          reservedFootprints: [
            ...proposedHolePolys,
            for (final neighbor in pads)
              if (neighbor != pad)
                drafts[neighbor]?.outerPoly ?? neighbor.polygon,
          ],
          gradeAt: gradeAt,
        );
        outerPoly = automatic.footprint;
      } else if (transition == ArchitectTerrainEdgeTransition.slope &&
          (ground.isActive || baseProposedHostTin != null)) {
        outerPoly = computeDaylightPolygon(
          innerPolygon: pad.polygon,
          proposedElevationAtVertex: (_) => pad.elevation,
          existingElevationAt: evalSurroundingForPad,
          slopeRatio: pad.slopeRatio,
        );
      } else {
        outerPoly = pad.polygon;
      }

      if (automatic?.slopes.isNotEmpty ?? !identical(outerPoly, pad.polygon)) {
        padSurface = ArchitectTerrainSurface(
          id: '${pad.id}__sloped_surface',
          state: ArchitectTerrainState.proposed,
          datumElevation: proposed.datumElevation,
          boundaries: [
            ArchitectTerrainBoundary(
              id: '${pad.id}__daylight',
              polygon: outerPoly,
              elevation: pad.elevation,
              autoInterpolateElevation: true,
              edgeTransition: ArchitectTerrainEdgeTransition.matchExisting,
              slopeRatio: pad.slopeRatio,
            ),
            pad,
          ],
        );
      } else {
        padSurface = ArchitectTerrainSurface(
          id: '${pad.id}__flat_surface',
          state: ArchitectTerrainState.proposed,
          datumElevation: proposed.datumElevation,
          boundaries: [
            ArchitectTerrainBoundary(
              id: '${pad.id}__outer',
              polygon: pad.polygon,
              elevation: pad.elevation,
              autoInterpolateElevation: false,
              edgeTransition: transition,
              slopeRatio: pad.slopeRatio,
            ),
            pad,
          ],
        );
      }

      drafts[pad] = (
        pad: pad,
        outerPoly: outerPoly,
        surface: padSurface,
        automatic: automatic,
      );
      padZones[pad] = ArchitectTerrainModificationZone(
        sourceBoundaryId: pad.id,
        innerPolygon: pad.polygon,
        outerPolygon: outerPoly,
        transition: transition,
        slopeRatio: pad.slopeRatio,
        automaticSlopes: automatic?.slopes ?? const {},
        automaticLevelEdges: automatic?.levelEdges ?? const {},
        manualRetainingEdges: {
          for (final entry in pad.edgeOverrides.entries)
            if (entry.value == ArchitectTerrainEdgeTransition.retainingWall)
              entry.key,
        },
        padElevation: pad.elevation,
      );
    }
    zones.addAll(pads.map((pad) => padZones[pad]!));

    return (
      host: rawProposedHost,
      zones: zones,
      holes: proposedHolePolys,
      padDrafts: [for (final pad in pads) drafts[pad]!],
      evaluateSurroundingAt: evalSurroundingForPad,
    );
  }

  static _CompositePlan _buildPlan({
    required ArchitectTerrainSurface existing,
    required ArchitectTerrainSurface proposed,
    required bool useExisting,
    required bool useProposed,
    required List<List<Offset>> buildingCutouts,
  }) {
    final ground = _ExistingTerrainGeometry(existing, useExisting: useExisting);

    if (!useProposed || proposed.isEmpty) {
      final exTin = !ground.isActive
          ? null
          : (buildingCutouts.isEmpty
                ? ground.tin
                : ArchitectTerrainTin.build(
                    existing,
                    extraCutouts: buildingCutouts,
                    cutoutElevationAt: ground.evaluateAt,
                  ));
      return _CompositePlan(
        effectiveExisting: existing,
        effectiveProposedHost: proposed,
        zones: const [],
        proposedHolePolygons: const [],
        baseExistingTin: ground.tin,
        existingOutTin: exTin,
        proposedHostTin: null,
        isolatedPads: const [],
        useExisting: ground.isActive,
        useProposed: false,
      );
    }

    // The existing grade remains a grading reference when its layer is hidden.
    final layoutGround = !ground.isActive && proposed.boundaries.any(_isAutomaticPad)
        ? _ExistingTerrainGeometry(existing, useExisting: true)
        : ground;
    final layout = _resolveProposedLayout(proposed, layoutGround);
    final rawProposedHost = layout.host;
    final zones = layout.zones;
    final proposedHolePolys = layout.holes;
    final isolatedPadDrafts = layout.padDrafts;
    final splitAtSeamEndpoints = isolatedPadDrafts.any((d) => d.automatic != null);

    // Collect shared seam split segments across host, existing, and pads.
    final padSeamSplits = <({Offset a, Offset b})>[
      for (final d in isolatedPadDrafts) ..._extractSurfaceSegments(d.surface),
    ];
    final proposedSeamSplits = rawProposedHost.isNotEmpty
        ? _extractSurfaceSegments(rawProposedHost)
        : const <({Offset a, Offset b})>[];
    final hostSeamSplits = [...proposedSeamSplits, ...padSeamSplits];
    final surroundingSeamSplits = [...ground.seamSplits, ...proposedSeamSplits];

    final modificationCutouts = [
      for (final z in zones)
        if (z.outerPolygon.length >= 3) z.outerPolygon,
    ];

    final existingOutTin = ground.isActive
        ? ArchitectTerrainTin.build(
            existing,
            extraCutouts: [...modificationCutouts, ...buildingCutouts],
            cutoutElevationAt: ground.evaluateAt,
            seamSplitSegments: hostSeamSplits,
            splitAtSeamEndpoints: splitAtSeamEndpoints,
          )
        : null;

    final proposedHostTin = rawProposedHost.isNotEmpty
        ? ArchitectTerrainTin.build(
            rawProposedHost,
            extraCutouts: [
              for (final draft in isolatedPadDrafts) draft.outerPoly,
              ...buildingCutouts,
            ],
            boundaryElevationAt: layoutGround.isActive ? layoutGround.evaluateAt : null,
            cutoutElevationAt: layout.evaluateSurroundingAt,
            seamSplitSegments: [...ground.seamSplits, ...padSeamSplits],
            splitAtSeamEndpoints: splitAtSeamEndpoints,
          )
        : null;

    final padMeshSeams = splitAtSeamEndpoints
        ? [...surroundingSeamSplits, ...padSeamSplits]
        : surroundingSeamSplits;
    final isolatedPads = <_IsolatedPadEntry>[];
    for (var i = 0; i < isolatedPadDrafts.length; i++) {
      final draft = isolatedPadDrafts[i];
      isolatedPads.add(
        _IsolatedPadEntry(
          pad: draft.pad,
          outerPolygon: draft.outerPoly,
          surface: draft.surface,
          tin: ArchitectTerrainTin.build(
            draft.surface,
            extraCutouts: [
              ...proposedHolePolys,
              ...buildingCutouts,
              if (splitAtSeamEndpoints)
                for (final higherPriority in isolatedPadDrafts.skip(i + 1))
                  if (_polygonsOverlap(
                    draft.outerPoly,
                    higherPriority.outerPoly,
                  ))
                    higherPriority.outerPoly,
            ],
            boundaryElevationAt: (point) =>
                draft.automatic?.terraceElevationAt(point) ??
                layout.evaluateSurroundingAt(point),
            cutoutElevationAt: (_) => draft.pad.elevation,
            seamSplitSegments: padMeshSeams,
            splitAtSeamEndpoints: splitAtSeamEndpoints,
          ),
        ),
      );
    }

    return _CompositePlan(
      effectiveExisting: existing,
      effectiveProposedHost: rawProposedHost,
      zones: zones,
      proposedHolePolygons: proposedHolePolys,
      baseExistingTin: ground.tin,
      existingOutTin: existingOutTin,
      proposedHostTin: proposedHostTin,
      isolatedPads: isolatedPads,
      useExisting: ground.isActive,
      useProposed: true,
    );
  }

  static bool _polygonsOverlap(List<Offset> a, List<Offset> b) {
    final first = Path()..addPolygon(a, true);
    final second = Path()..addPolygon(b, true);
    return first.getBounds().overlaps(second.getBounds()) &&
        !Path.combine(PathOperation.intersect, first, second).getBounds().isEmpty;
  }

  /// Computes an outward-offset daylight ring around [innerPolygon] where a
  /// batter slope of `1:[slopeRatio]` (vertical:horizontal) meets the existing
  /// terrain surface.
  static List<Offset> computeDaylightPolygon({
    required List<Offset> innerPolygon,
    required double Function(int vertexIndex) proposedElevationAtVertex,
    required double? Function(Offset) existingElevationAt,
    required double slopeRatio,
  }) {
    if (innerPolygon.length < 3) return innerPolygon;
    final ratio = slopeRatio.clamp(0.1, 20.0);

    // Ensure CCW order in XY so outward normal of edge a->b is (+dy, -dx).
    final area2 = _signedArea2(innerPolygon);
    final ccw = area2 >= 0
        ? innerPolygon
        : innerPolygon.reversed.toList();
    double zForCcwIndex(int i) => area2 >= 0
        ? proposedElevationAtVertex(i)
        : proposedElevationAtVertex(innerPolygon.length - 1 - i);

    final n = ccw.length;
    final out = <Offset>[];
    for (var i = 0; i < n; i++) {
      final prev = ccw[(i - 1 + n) % n];
      final curr = ccw[i];
      final next = ccw[(i + 1) % n];

      final e1 = curr - prev;
      final e2 = next - curr;
      final l1 = e1.distance;
      final l2 = e2.distance;
      final n1 = l1 > 1e-6 ? Offset(e1.dy / l1, -e1.dx / l1) : const Offset(1, 0);
      final n2 = l2 > 1e-6 ? Offset(e2.dy / l2, -e2.dx / l2) : n1;

      var miter = n1 + n2;
      final mLen = miter.distance;
      double miterScale;
      if (mLen < 1e-4) {
        miter = n1;
        miterScale = 1.0;
      } else {
        miter = miter / mLen;
        final dot = (miter.dx * n1.dx + miter.dy * n1.dy).clamp(0.5, 1.0);
        miterScale = (1.0 / dot).clamp(1.0, 2.0);
      }

      final zProp = zForCcwIndex(i);
      var zEx = existingElevationAt(curr) ?? zProp;
      var dist = ((zProp - zEx).abs() * ratio).clamp(0.15, 15.0);
      for (var iter = 0; iter < 2; iter++) {
        final probe = curr + miter * (dist * miterScale);
        final zProbe = existingElevationAt(probe);
        if (zProbe == null) break;
        zEx = zProbe;
        dist = ((zProp - zEx).abs() * ratio).clamp(0.15, 15.0);
      }
      out.add(curr + miter * (dist * miterScale));
    }

    return area2 >= 0 ? out : out.reversed.toList();
  }

  static List<({Offset a, Offset b})> _extractSurfaceSegments(
    ArchitectTerrainSurface surface,
  ) {
    final segs = <({Offset a, Offset b})>[];
    for (final c in surface.contours) {
      final pts = c.resolvedPolyline(samplesPerSpan: 6);
      final count = c.closed ? pts.length : pts.length - 1;
      for (var i = 0; i < count; i++) {
        segs.add((a: pts[i], b: pts[(i + 1) % pts.length]));
      }
    }
    for (final b in surface.boundaries) {
      for (var i = 0; i < b.polygon.length; i++) {
        segs.add((a: b.polygon[i], b: b.polygon[(i + 1) % b.polygon.length]));
      }
    }
    return segs;
  }

  static List<double> _dedupeSortedStations(Set<double> raw) {
    final list = raw.toList()..sort();
    final out = <double>[];
    for (final s in list) {
      if (out.isEmpty || (s - out.last).abs() > 1e-4) {
        out.add(s);
      }
    }
    return out;
  }

  static double _signedArea2(List<Offset> poly) {
    var sum = 0.0;
    for (var i = 0; i < poly.length; i++) {
      final a = poly[i];
      final b = poly[(i + 1) % poly.length];
      sum += a.dx * b.dy - b.dx * a.dy;
    }
    return sum;
  }

  static Offset _polygonCentroid(List<Offset> poly) {
    if (poly.isEmpty) return Offset.zero;
    var sx = 0.0;
    var sy = 0.0;
    for (final p in poly) {
      sx += p.dx;
      sy += p.dy;
    }
    return Offset(sx / poly.length, sy / poly.length);
  }

  static double? _raySegmentIntersectionStation(
    Offset origin,
    Offset dir,
    double maxLen,
    Offset a,
    Offset b,
  ) {
    final v1 = origin - a;
    final v2 = b - a;
    final v3 = Offset(-dir.dy, dir.dx);
    final dot = v2.dx * v3.dx + v2.dy * v3.dy;
    if (dot.abs() < 1e-9) return null;
    final t1 = (v2.dx * v1.dy - v2.dy * v1.dx) / dot;
    final t2 = (v1.dx * v3.dx + v1.dy * v3.dy) / dot;
    if (t1 >= 0.0 && t1 <= maxLen && t2 >= 0.0 && t2 <= 1.0) {
      return t1;
    }
    return null;
  }
}
