import '../services/architect_ellipse_geometry.dart';
import 'dart:math' as math;
import 'dart:ui';
import '../models/architect_project.dart';
import '../models/architect_elements.dart';
import '../models/architect_wall.dart';
import 'architect_zone_painter_helper.dart';

class ArchitectSceneGeometry {
  static final _wallBounds = Expando<Rect>();

  static Rect wallBounds(ArchitectWall wall) =>
      _wallBounds[wall] ??= boundsOf(wall.polygonCorners);
  static Rect boundsOf(Iterable<Offset> points) {
    final values = points.toList();
    if (values.isEmpty) return Rect.zero;
    var rect = Rect.fromPoints(values.first, values.first);
    for (final point in values.skip(1)) {
      rect = Rect.fromLTRB(
        math.min(rect.left, point.dx),
        math.min(rect.top, point.dy),
        math.max(rect.right, point.dx),
        math.max(rect.bottom, point.dy),
      );
    }
    return rect;
  }

  static Rect projectBounds(ArchitectProject project) => boundsOf([
    for (final e in project.elevations) ...[e.start, e.end],
    if (project.northSymbol != null) project.northSymbol!.position,
    for (final surface in [project.existingTerrain, project.proposedTerrain]) ...[
      for (final b in surface.boundaries) ...b.polygon,
      for (final c in surface.contours) ...c.points,
      for (final s in surface.spots) s.position,
    ],
    for (final a in project.gridAxes) ...[a.start, a.end],
    for (final s in project.storeys) ...[
      for (final w in s.walls) ...w.polygonCorners,
      for (final z in s.zones) ...[
        ...z.polygon,
        ?z.manualStampCenter,
      ],
      for (final c in s.columns) ...[
        c.position - Offset(c.width, c.depth),
        c.position + Offset(c.width, c.depth),
      ],
      for (final b in s.beams) ...b.polygonCorners,
      for (final slab in s.slabs) ...slab.polygon,
      for (final drain in s.floorDrains) ...drain.polygon,
      for (final roof in s.roofs) ...roof.points,
      for (final opening in s.openings) ...opening.boundary,
      for (final component in s.components)
        if (component.isVisible) ...component.worldPolygonCorners,
      for (final stair in s.stairs) ...[
        stair.displayBounds.topLeft,
        stair.displayBounds.bottomRight,
      ],
      for (final dim in s.dimensions) ...[
        ...dim.witnessPoints,
        if (dim.isCurved && dim.arc != null)
          for (var i = 0; i <= 8; i++) dim.arcPointAt(i / 8)
        else ...[
          dim.lineStart,
          dim.lineEnd,
        ],
      ],
      for (final e in s.elevationMarkers) e.position,
      for (final e in s.annotations) e.position,
      for (final p in s.pathways) ...p.points,
      for (final v in s.vegetation) ...[
        v.position - Offset(v.crownDiameter * 0.5, v.crownDiameter * 0.5),
        v.position + Offset(v.crownDiameter * 0.5, v.crownDiameter * 0.5),
        ...v.points,
      ],
      for (final f in s.siteFences) ...f.points,
      for (final st in s.streets) ...st.points,
      ...?s.siteParcel?.vertices,
      for (final e in s.cadPrimitives) ...[
        if (e.type == CadPrimitiveType.ellipse) ...[
          ArchitectEllipseGeometry.fromPrimitive(e).bounds.topLeft,
          ArchitectEllipseGeometry.fromPrimitive(e).bounds.bottomRight,
        ] else if (e.type == CadPrimitiveType.circle) ...[
          e.startPoint -
              Offset(
                (e.endPoint - e.startPoint).distance,
                (e.endPoint - e.startPoint).distance,
              ),
          e.startPoint +
              Offset(
                (e.endPoint - e.startPoint).distance,
                (e.endPoint - e.startPoint).distance,
              ),
        ] else if (e.type == CadPrimitiveType.polyline)
          ...e.linePoints
        else if (e.isPolygon)
          ...e.polygonCorners
        else ...[
          e.startPoint,
          e.endPoint,
        ],
      ],
    ],
  ]);

  static ArchitectProject visible(
    ArchitectProject project,
    Rect view,
    double scale,
  ) {
    final expanded = view.inflate(80 / scale);
    bool intersects(Iterable<Offset> points, [double margin = 0]) =>
        boundsOf(points).inflate(math.max(margin, 1e-9)).overlaps(expanded);
    final s = project.activeStorey;
    final filtered = s.copyWith(
      walls: s.walls
          .where((e) => wallBounds(e).inflate(1e-9).overlaps(expanded))
          .toList(),
      zones: s.zones
          .where(
            (zone) =>
                intersects(zone.polygon) ||
                (zone.stampOffset != null &&
                    ArchitectZonePainterHelper.roomStampBounds(
                      zone,
                    ).overlaps(expanded)),
          )
          .toList(),
      columns: s.columns
          .where((e) => intersects([e.position], math.max(e.width, e.depth)))
          .toList(),
      beams: s.beams.where((e) => intersects(e.polygonCorners)).toList(),
      slabs: s.slabs.where((e) => intersects(e.polygon)).toList(),
      roofs: s.roofs
          .where(
            (e) => intersects(
              [...e.points, for (final a in e.slopeArrows) a.position],
              1.0,
            ),
          )
          .toList(),
      floorDrains: s.floorDrains.where((e) => intersects(e.polygon)).toList(),
      openings: s.openings.where((e) => intersects(e.boundary)).toList(),
      pathways: s.pathways
          .where(
            (e) => intersects(
              [...e.points, for (final a in e.slopeArrows) a.position],
              math.max(e.totalWidth, 1.0),
            ),
          )
          .toList(),
      vegetation: s.vegetation
          .where(
            (e) => e.points.isNotEmpty
                ? intersects(e.points, e.crownDiameter)
                : intersects([e.position], e.crownDiameter),
          )
          .toList(),
      siteFences: s.siteFences
          .where((e) => intersects(e.points, e.thickness))
          .toList(),
      stairs: s.stairs
          .where(
            (e) => intersects([
              e.displayBounds.topLeft,
              e.displayBounds.bottomRight,
            ]),
          )
          .toList(),
      dimensions: s.dimensions
          .where(
            (e) => intersects([...e.witnessPoints, e.lineStart, e.lineEnd]),
          )
          .toList(),
      // Text can extend far beyond its anchor; leave it to canvas clipping.
      cadPrimitives: s.cadPrimitives
          .where(
            (e) => e.type == CadPrimitiveType.ellipse
                ? ArchitectEllipseGeometry.fromPrimitive(
                    e,
                  ).bounds.inflate(1e-9).overlaps(expanded)
                : e.type == CadPrimitiveType.circle
                ? intersects([
                    e.startPoint,
                  ], (e.endPoint - e.startPoint).distance)
                : intersects(
                    e.type == CadPrimitiveType.polyline
                        ? e.linePoints
                        : e.isPolygon
                        ? e.polygonCorners
                        : [e.startPoint, e.endPoint],
                  ),
          )
          .toList(),
    );
    return project
        .updateActiveStorey(filtered)
        .copyWithGridAxes(
          project.gridAxes.where((a) => intersects([a.start, a.end])).toList(),
        );
  }
}
