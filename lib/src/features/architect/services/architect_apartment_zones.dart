import 'dart:ui';
import '../models/architect_wall.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../models/architect_zone.dart';
import '../models/architect_project.dart';
import '../../../core/l10n/generated/app_localizations.dart';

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
      final offset =
          wall.centerLineOffset +
          (exterior
              ? wall.exteriorSign * wall.thickness / 2
              : -wall.exteriorSign * wall.coreAsymmetry / 2);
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
