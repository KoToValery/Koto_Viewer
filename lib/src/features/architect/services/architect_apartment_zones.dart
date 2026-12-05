import 'dart:ui';
import '../models/architect_wall.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../models/architect_zone.dart';
import '../models/architect_project.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../rendering/architect_wall_network.dart';

class ArchitectZoneScheduleGroup {
  final ArchitectZone? apartment;
  final List<ArchitectZone> rooms;
  const ArchitectZoneScheduleGroup(this.apartment, this.rooms);
  String get id => apartment?.id ?? 'unassigned';
  double get netArea => rooms.fold(0, (area, room) => area + room.area);
  String title(AppLocalizations l) => apartment == null
      ? l.architectUnassignedRooms
      : '${l.architectApartment} ${apartment!.number}${apartment!.name.isEmpty || apartment!.name == l.architectApartment ? '' : ' · ${apartment!.name}'}';
  ArchitectStorey tableStorey(ArchitectStorey storey, AppLocalizations l) =>
      storey.copyWith(
        name: apartment == null && !storey.zones.any((z) => z.isApartment)
            ? storey.name
            : title(l),
        zones: rooms,
      );
}

class ArchitectApartmentZones {
  static final _exteriorCorners = Expando<List<Offset>>();

  static double _exteriorFaceOffset(ArchitectWall wall) =>
      wall.centerLineOffset + wall.exteriorSign * wall.thickness / 2;

  /// Match the mitres of the rendered wall body, including asymmetric finish.
  static Offset? snapExteriorCorner(
    Offset raw,
    List<ArchitectWall> walls,
    double tolerance,
  ) {
    final corners = _exteriorCorners[walls] ??= _wallExteriorCorners(walls);
    Offset? nearest;
    var closest = tolerance * tolerance;
    for (final corner in corners) {
      final distance = (corner - raw).distanceSquared;
      if (distance <= closest) {
        nearest = corner;
        closest = distance;
      }
    }
    return nearest;
  }

  static List<Offset> _wallExteriorCorners(List<ArchitectWall> walls) {
    final faces = [
      for (final wall in walls)
        if (wall.isExterior && !wall.isCurved && !wall.isDetached)
          (
            wall: wall,
            start: wall.startPoint +
                wall.normalVector * _exteriorFaceOffset(wall),
            end: wall.endPoint +
                wall.normalVector * _exteriorFaceOffset(wall),
          ),
    ];
    final corners = <Offset>[];
    for (var i = 0; i < faces.length; i++) {
      final a = faces[i];
      for (var j = i + 1; j < faces.length; j++) {
        final b = faces[j];
        final corner = BimLineGeometry.intersection(
          a.start, a.end, b.start, b.end,
        );
        if (corner == null) continue;
        final joins = ArchitectWallNetwork.junctions([a.wall, b.wall]);
        if (joins.any(
          (join) => join.$1.any(
            (point) => (point - corner).distanceSquared < 1e-14,
          ),
        )) {
          corners.add(corner);
        }
      }
    }
    return corners;
  }

  /// Only the requested measurement lines participate: exterior faces and
  /// interior core axes. Do not silently snap a gross outline to a clear face.
  static Offset? snapBoundary(
    Offset raw,
    List<ArchitectWall> walls,
    double tolerance,
  ) {
    Offset? best;
    var bestScore = double.infinity;
    final priorityMargin = tolerance / 4;
    final nearby = <({Offset start, Offset end, bool exterior})>[];

    void consider(
      Offset point,
      double distance, {
      required bool exterior,
      bool junction = false,
    }) {
      // Favour a nearby exterior face. A junction gets only a small advantage
      // over a projection so it cannot pull the pointer far along the face.
      final score =
          distance +
          (exterior ? 0 : priorityMargin) -
          (junction ? priorityMargin : 0);
      if (score <= bestScore) {
        best = point;
        bestScore = score;
      }
    }

    for (final wall in walls) {
      final exterior = wall.isExterior;
      final offset = exterior
          ? _exteriorFaceOffset(wall)
          : wall.centerLineOffset - wall.exteriorSign * wall.coreAsymmetry / 2;
      final arc = wall.arc;
      final a =
          arc?.pointAt(0, leftOffset: offset) ??
          wall.startPoint + wall.normalVector * offset;
      final b =
          arc?.pointAt(1, leftOffset: offset) ??
          wall.endPoint + wall.normalVector * offset;
      final point = arc == null
          ? BimLineGeometry.closest(raw, a, b)
          : arc.pointAt(arc.parameter(raw).clamp(0.0, 1.0), leftOffset: offset);
      final distance = (point - raw).distance;
      if (distance > tolerance) continue;
      consider(point, distance, exterior: exterior);
      if (arc == null) {
        nearby.add((start: a, end: b, exterior: exterior));
      }
    }
    for (var i = 0; i < nearby.length; i++) {
      final first = nearby[i];
      for (var j = i + 1; j < nearby.length; j++) {
        final second = nearby[j];
        final exterior = first.exterior || second.exterior;
        final point = BimLineGeometry.intersection(
          first.start,
          first.end,
          second.start,
          second.end,
        );
        if (point == null) continue;
        final distance = (point - raw).distance;
        if (distance <= (exterior ? tolerance : tolerance / 2)) {
          consider(point, distance, exterior: exterior, junction: true);
        }
      }
    }
    return best;
  }

  static List<ArchitectZoneScheduleGroup> groups(ArchitectStorey storey) {
    final apartments = storey.zones.where((z) => z.isApartment).toList()
      ..sort((a, b) => a.number.compareTo(b.number));
    final ids = apartments.map((a) => a.id).toSet();
    final rooms = storey.zones.where((z) => !z.isApartment).toList();
    final unassigned = rooms
        .where((r) => !ids.contains(r.apartmentId))
        .toList();
    return [
      if (unassigned.isNotEmpty || apartments.isEmpty)
        ArchitectZoneScheduleGroup(null, unassigned),
      for (final apartment in apartments)
        ArchitectZoneScheduleGroup(
          apartment,
          rooms.where((r) => r.apartmentId == apartment.id).toList(),
        ),
    ];
  }
}
