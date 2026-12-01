import 'dart:math' as math;
import 'dart:ui';

import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/geometry/bim_transform_2d.dart';
import '../models/architect_landscape_models.dart';

typedef ArchitectPathwayEndpointUpdate = ({Offset start, Offset end});

class ArchitectPathwayJointAngle {
  final ArchitectPathway selected;
  final ArchitectPathway neighbor;
  final bool selectedAtStart;
  final bool neighborAtStart;

  const ArchitectPathwayJointAngle({
    required this.selected,
    required this.neighbor,
    required this.selectedAtStart,
    required this.neighborAtStart,
  });

  Offset get vertex => _endpoint(selected, selectedAtStart);
  Offset get selectedRay => _outwardRay(selected, selectedAtStart);
  Offset get neighborRay => _outwardRay(neighbor, neighborAtStart);
  double get _radians => _signedAngle(selectedRay, neighborRay);
  double get degrees => _radians.abs() * 180 / math.pi;
}

/// Edits the neighbor around the shared reference-line vertex while holding the
/// selected pathway fixed. Whole branches rotate rigidly away from that vertex.
abstract final class ArchitectPathwayAngleEdit {
  static const _joinTolerance = 1e-3;
  static const _minLength = 0.05;

  static List<ArchitectPathwayJointAngle> joints(
    ArchitectPathway selected,
    List<ArchitectPathway> pathways,
  ) {
    if (!selected.isSegment || selected.chordLength < _minLength) return [];
    return [
      for (final atStart in [true, false])
        for (final next in _neighbors(selected, atStart, pathways))
          ArchitectPathwayJointAngle(
            selected: selected,
            neighbor: next.pathway,
            selectedAtStart: atStart,
            neighborAtStart: next.atStart,
          ),
    ];
  }

  /// Returns a single atomic set of endpoints, or null if the requested angle
  /// cannot fit the fixed connections and existing right or straight angles.
  static Map<String, ArchitectPathwayEndpointUpdate>? updates(
    ArchitectPathwayJointAngle joint,
    List<ArchitectPathway> pathways,
    double degrees,
  ) {
    if (!degrees.isFinite || degrees <= 0 || degrees > 180) return null;
    final oldAngle = joint._radians;
    final radians = degrees * math.pi / 180;
    final delta = (oldAngle < 0 ? -radians : radians) - oldAngle;
    if (delta.abs() < 1e-9) return {};

    final pivot = _endpoint(joint.neighbor, joint.neighborAtStart);
    final anchored = {
      joint.selected.id,
      for (final other in joints(joint.selected, pathways))
        if (other.neighbor.id != joint.neighbor.id) other.neighbor.id,
    };
    final branch = {joint.neighbor.id: joint.neighbor};
    final pending = [joint.neighbor];
    while (pending.isNotEmpty) {
      final path = pending.removeLast();
      for (final atStart in [true, false]) {
        if ((_endpoint(path, atStart) - pivot).distance < _joinTolerance) {
          continue;
        }
        for (final next in _neighbors(path, atStart, pathways)) {
          final neighbor = next.pathway;
          if (anchored.contains(neighbor.id)) {
            return _fitClosedJoint(joint, pathways, anchored, pivot, delta);
          }
          if (branch.containsKey(neighbor.id)) continue;
          branch[neighbor.id] = neighbor;
          pending.add(neighbor);
        }
      }
    }

    return {
      for (final path in branch.values)
        path.id: (
          start: BimTransform2D.rotate(path.startPoint, pivot, delta),
          end: BimTransform2D.rotate(path.endPoint, pivot, delta),
        ),
    };
  }

  /// Carry the rotation through already aligned corners of a closed chain.
  /// At a free corner, slide along the following leg to close the chain
  /// without changing the bearing of that leg or the anchored endpoints.
  static Map<String, ArchitectPathwayEndpointUpdate>? _fitClosedJoint(
    ArchitectPathwayJointAngle joint,
    List<ArchitectPathway> pathways,
    Set<String> anchored,
    Offset pivot,
    double delta,
  ) {
    if (joint.neighbor.isCurved) return null;
    final moving = <String, ArchitectPathway>{
      joint.neighbor.id: joint.neighbor,
    };
    var current = joint.neighbor;
    var farAtStart = !joint.neighborAtStart;
    while (true) {
      final contacts = _neighbors(current, farAtStart, pathways).toList();
      if (contacts.length != 1) return null;
      final contact = contacts.single;
      final next = contact.pathway;
      if (next.id == joint.selected.id || moving.containsKey(next.id)) {
        return null;
      }
      final farAngle = _signedAngle(
        _outwardRay(current, farAtStart),
        _outwardRay(next, contact.atStart),
      ).abs();
      final isAligned =
          (farAngle - math.pi / 2).abs() < 1e-6 ||
          (farAngle - math.pi).abs() < 1e-6;
      if (!isAligned && !next.isCurved) {
        final solution = _slideClosedJoint(
          joint,
          moving.values,
          current,
          farAtStart,
          next,
          contact.atStart,
          pivot,
          delta,
        );
        if (solution != null) return solution;
      }
      if (anchored.contains(next.id)) return null;
      moving[next.id] = next;
      current = next;
      farAtStart = !contact.atStart;
    }
  }

  static Map<String, ArchitectPathwayEndpointUpdate>? _slideClosedJoint(
    ArchitectPathwayJointAngle joint,
    Iterable<ArchitectPathway> moving,
    ArchitectPathway last,
    bool lastAtStart,
    ArchitectPathway next,
    bool nextAtStart,
    Offset pivot,
    double delta,
  ) {
    Offset turn(Offset point) => BimTransform2D.rotate(point, pivot, delta);
    final turned = turn(_endpoint(last, lastAtStart));
    final fixed = _endpoint(next, !nextAtStart);
    bool keepsNextBearing(Offset hit) =>
        BimLineGeometry.dot(fixed - hit, _outwardRay(next, nextAtStart)) >=
        _minLength;

    // Stretch the last straight leg along its new bearing to keep the
    // already aligned angle where it meets the preceding leg.
    if (!last.isCurved) {
      final near = turn(_endpoint(last, !lastAtStart));
      final ray = (turned - near) / last.chordLength;
      final hit = BimLineGeometry.intersection(
        near,
        turned,
        next.startPoint,
        next.endPoint,
      );
      if (hit != null &&
          hit.isFinite &&
          keepsNextBearing(hit) &&
          BimLineGeometry.dot(hit - near, ray) >= _minLength) {
        return {
          for (final path in moving)
            path.id: (
              start: path.id == last.id && lastAtStart
                  ? hit
                  : turn(path.startPoint),
              end: path.id == last.id && !lastAtStart
                  ? hit
                  : turn(path.endPoint),
            ),
          next.id: _replaceEndpoint(next, nextAtStart, hit),
        };
      }
    }

    // Alternatively, stretch the first leg by sliding the rotated branch.
    final direction = BimTransform2D.rotate(
      joint.neighborRay,
      Offset.zero,
      delta,
    );
    final hit = BimLineGeometry.intersection(
      turned,
      turned + direction,
      next.startPoint,
      next.endPoint,
    );
    if (hit == null || !hit.isFinite || !keepsNextBearing(hit)) return null;
    final shift = hit - turned;
    final rootLength =
        joint.neighbor.chordLength + BimLineGeometry.dot(shift, direction);
    if (rootLength < _minLength) return null;
    Offset move(Offset endpoint) => turn(endpoint) + shift;
    return {
      for (final path in moving)
        path.id: (
          start: path.id == joint.neighbor.id && joint.neighborAtStart
              ? pivot
              : move(path.startPoint),
          end: path.id == joint.neighbor.id && !joint.neighborAtStart
              ? pivot
              : move(path.endPoint),
        ),
      next.id: _replaceEndpoint(next, nextAtStart, hit),
    };
  }

  static Iterable<({ArchitectPathway pathway, bool atStart})> _neighbors(
    ArchitectPathway path,
    bool atStart,
    List<ArchitectPathway> pathways,
  ) sync* {
    if (!(atStart ? path.connectStart : path.connectEnd)) return;
    final vertex = _endpoint(path, atStart);
    for (final other in pathways) {
      if (other.id == path.id ||
          !other.isSegment ||
          other.chordLength < _minLength) {
        continue;
      }
      if (other.connectStart &&
          (other.startPoint - vertex).distance < _joinTolerance) {
        yield (pathway: other, atStart: true);
      }
      if (other.connectEnd &&
          (other.endPoint - vertex).distance < _joinTolerance) {
        yield (pathway: other, atStart: false);
      }
    }
  }
}

Offset _endpoint(ArchitectPathway path, bool atStart) =>
    atStart ? path.startPoint : path.endPoint;

Offset _outwardRay(ArchitectPathway path, bool atStart) =>
    atStart ? path.tangentAt(0) : -path.tangentAt(1);

double _signedAngle(Offset from, Offset to) =>
    math.atan2(BimLineGeometry.cross(from, to), BimLineGeometry.dot(from, to));

ArchitectPathwayEndpointUpdate _replaceEndpoint(
  ArchitectPathway path,
  bool atStart,
  Offset point,
) => (
  start: atStart ? point : path.startPoint,
  end: atStart ? path.endPoint : point,
);
