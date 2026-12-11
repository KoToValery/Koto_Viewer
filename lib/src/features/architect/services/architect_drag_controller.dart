import 'architect_underlay_clip.dart';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart';

import '../../bim_projects/models/bim_coordinate_frame.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../dxf_viewer/models/dxf_models.dart';
import '../../dxf_viewer/rendering/dxf_snap_helper.dart';
import '../models/architect_project.dart';
import '../models/architect_elevation.dart';
import '../rendering/architect_snap_helper.dart';
import 'architect_view_placement.dart';

/// Phase of the interactive 2-point snap Drag workflow.
enum ArchitectDragPhase { idle, pickingBasePoint, draggingToTarget }

/// Manages interactive 2-point snap & drag workflow for any architectural element:
/// - Walls, furniture/components, slabs, columns, beams, roofs, zones, openings, CAD primitives
/// - CAD underlays and Raster underlays
///
/// Interaction lifecycle:
/// 1. Phase [pickingBasePoint]:
///    - Shows default offset leader handle with grip dot ("изнесена линия с точка").
///    - Aims anywhere on or outside the selected element(s), without moving them.
///    - A tap or precision-hold release locks the base; navigation keeps it unpicked.
///    - Pan and zoom stay available before either point is picked.
/// 2. Phase [draggingToTarget]:
///    - Base point is locked. Rubber-band leader line connects base point to target.
///    - Distance and angle badge (`L=...m  ...°`) and magnetic guides.
///    - Snaps to all other elements in the project (`excludedIds: selectedElementIds`).
///    - Live ghost preview updates in real-time.
///    - Navigation preserves the base and any previously placed target.
/// 3. Commit:
///    - Commits the displacement strictly to the architectural model via CommandController / Underlay config.
class ArchitectDragController extends ChangeNotifier {
  bool _usesWallCores(ArchitectProject project) => !_isUnderlay;
  ArchitectDragPhase _phase = ArchitectDragPhase.idle;

  Set<String> _elementIds = {};
  bool _isUnderlay = false;
  bool _isCadUnderlay = false;
  String? _rasterId;
  String _underlayName = '';
  String _storeyId = '';
  double _unitsPerMeter = 1.0;
  bool _invertCadY = false;
  double _cadRotationRadians = 0;

  Offset? _originalCadOrigin;
  Offset? _originalRasterPosition;

  Offset? _defaultHandleAnchor;
  Offset? _defaultHandleGrip;
  bool _showBaseHandle = true;

  Offset? _basePointModel;
  Offset? _basePointCad;
  Offset? _currentPointModel;
  String? _currentSnapLabel;
  bool _isSnapped = false;
  List<(Offset, Offset)> _magneticGuides = const [];

  ArchitectDragPhase get phase => _phase;
  bool get isIdle => _phase == ArchitectDragPhase.idle;
  bool get isPickingBasePoint => _phase == ArchitectDragPhase.pickingBasePoint;
  bool get isDraggingToTarget => _phase == ArchitectDragPhase.draggingToTarget;
  bool get isActive => !isIdle;

  Set<String> get elementIds => _elementIds;
  bool get isUnderlay => _isUnderlay;
  bool get isCadUnderlay => _isCadUnderlay;
  String? get rasterId => _rasterId;
  String get underlayName => _underlayName;
  String get storeyId => _storeyId;
  double get unitsPerMeter => _unitsPerMeter;

  Offset? get defaultHandleAnchor => _defaultHandleAnchor;
  Offset? get defaultHandleGrip => _defaultHandleGrip;
  bool get showBaseHandle => _showBaseHandle;

  Offset? get basePointModel => _basePointModel;
  Offset? get basePointCad => _basePointCad;
  Offset? get currentPointModel => _currentPointModel;
  String? get currentSnapLabel => _currentSnapLabel;
  bool get isSnapped => _isSnapped;
  List<(Offset, Offset)> get magneticGuides => _magneticGuides;

  Offset? get deltaModel {
    if (!isDraggingToTarget ||
        _basePointModel == null ||
        _currentPointModel == null) {
      return null;
    }
    return _currentPointModel! - _basePointModel!;
  }

  double get distanceMeters => deltaModel?.distance ?? 0.0;

  double get angleDeg {
    final d = deltaModel;
    if (d == null || d.distance < 1e-7) return 0.0;
    final deg = math.atan2(d.dy, d.dx) * 180.0 / math.pi;
    return deg < 0 ? deg + 360.0 : deg;
  }

  /// Ghost CAD frame for CAD underlay during drag.
  BimCoordinateFrame? get ghostCadFrame {
    if (!isDraggingToTarget ||
        !_isUnderlay ||
        !_isCadUnderlay ||
        _basePointCad == null ||
        _currentPointModel == null) {
      return null;
    }
    return _frameAt(_currentPointModel!);
  }

  BimCoordinateFrame _frameAt(Offset target) => BimCoordinateFrame(
    unitsPerMeter: _unitsPerMeter,
    invertY: _invertCadY,
    rotationRadians: _cadRotationRadians,
  ).placing(_basePointCad ?? _originalCadOrigin ?? Offset.zero, target);

  /// Ghost top-left position for raster underlay during drag.
  Offset? get ghostRasterPosition {
    if (!isDraggingToTarget ||
        !_isUnderlay ||
        _isCadUnderlay ||
        _originalRasterPosition == null) {
      return null;
    }
    final d = deltaModel ?? Offset.zero;
    return _originalRasterPosition! + d;
  }

  /// Starts the Drag session.
  void startDrag({
    Set<String> elementIds = const {},
    bool isUnderlay = false,
    bool isCadUnderlay = false,
    String? rasterId,
    String underlayName = '',
    String storeyId = '',
    double unitsPerMeter = 1.0,
    bool invertCadY = false,
    double cadRotationRadians = 0,
    Offset? originalCadOrigin,
    Offset? originalRasterPosition,
    Offset? defaultAnchor,
    double handleOffsetLength = 50.0,
    double zoomScale = 1.0,
  }) {
    _phase = ArchitectDragPhase.pickingBasePoint;
    _elementIds = Set<String>.from(elementIds);
    _isUnderlay = isUnderlay;
    _isCadUnderlay = isCadUnderlay;
    _rasterId = rasterId;
    _underlayName = underlayName;
    _storeyId = storeyId;
    _unitsPerMeter = unitsPerMeter.isFinite && unitsPerMeter > 0 ? unitsPerMeter : 1.0;
    _invertCadY = invertCadY;
    _cadRotationRadians = cadRotationRadians;
    _originalCadOrigin = originalCadOrigin;
    _originalRasterPosition = originalRasterPosition;

    _defaultHandleAnchor = defaultAnchor;
    _showBaseHandle = true;
    if (defaultAnchor != null) {
      final length = handleOffsetLength > 0 ? handleOffsetLength : 48.0;
      final scale = math.max(zoomScale, 1e-4);
      // Offset upward-right by default (screen coordinates: negative Y, positive X)
      final offsetModel = Offset(
        length * 0.7071 / scale,
        -length * 0.7071 / scale,
      );
      _defaultHandleGrip = defaultAnchor + offsetModel;
    } else {
      _defaultHandleGrip = null;
    }

    _basePointModel = null;
    _basePointCad = null;
    _currentPointModel = null;
    _currentSnapLabel = null;
    _isSnapped = false;
    _magneticGuides = const [];
    notifyListeners();
  }

  /// Updates pointer hover while in [pickingBasePoint].
  /// Snaps to the element(s) being dragged (walls, furniture, underlays, etc.).
  void updateBaseHover(
    Offset rawModelPoint, {
    required ArchitectProject project,
    double scale = 1.0,
    DxfDocument? dxfDoc,
    BimCoordinateFrame? frame,
    Map<String, bool> visibility = const {},
    ArchitectRasterUnderlay? raster,
    bool snapToDefaultGrip = true,
    bool relocateHandle = false,
    bool showHandle = true,
  }) {
    if (_phase != ArchitectDragPhase.pickingBasePoint) return;
    _showBaseHandle = showHandle;

    final tolerance = (22.0 / math.max(scale, 1e-4)).clamp(0.08, 0.60);
    final baseMask = !_isUnderlay
        ? null
        : _isCadUnderlay
        ? ArchitectUnderlayClip.of(project)
        : raster != null && raster.hasActiveMask
        ? raster.maskPolygon
        : null;
    if (snapToDefaultGrip &&
        _defaultHandleGrip != null &&
        ArchitectUnderlayClip.contains(
          baseMask,
          _defaultHandleAnchor ?? _defaultHandleGrip!,
        ) &&
        (rawModelPoint - _defaultHandleGrip!).distance <= tolerance) {
      _currentPointModel = _defaultHandleAnchor ?? _defaultHandleGrip;
      _currentSnapLabel = 'Grip';
      _isSnapped = true;
      _magneticGuides = const [];
      notifyListeners();
      return;
    }

    if (_isUnderlay) {
      _resolveUnderlayBaseSnap(
        rawModelPoint,
        project: project,
        dxfDoc: dxfDoc,
        frame: frame ?? const BimCoordinateFrame(),
        visibility: visibility,
        raster: raster,
        scale: scale,
      );
    } else {
      _resolveElementBaseSnap(rawModelPoint, project: project, scale: scale);
    }
    // A base may also be an existing point elsewhere in the drawing.
    if (!_isSnapped) {
      final snap = ArchitectSnapHelper.snapFree(
        rawPoint: rawModelPoint,
        project: project,
        tolerance: tolerance,
        magnetic: true,
        wallCoresOnly: _usesWallCores(project),
        underlay: _isCadUnderlay ? null : dxfDoc,
        frame: frame ?? const BimCoordinateFrame(),
        visibility: visibility,
      );
      _currentPointModel = snap.point;
      _currentSnapLabel = snap.snapLabel;
      _isSnapped = snap.isSnapped;
      _magneticGuides = snap.magneticGuides;
    }
    if (relocateHandle &&
        _defaultHandleAnchor != null &&
        _defaultHandleGrip != null &&
        _currentPointModel != null) {
      final offset = _defaultHandleGrip! - _defaultHandleAnchor!;
      _defaultHandleAnchor = _currentPointModel;
      _defaultHandleGrip = _currentPointModel! + offset;
    }
    notifyListeners();
  }

  void _resolveElementBaseSnap(
    Offset rawModelPoint, {
    required ArchitectProject project,
    required double scale,
  }) {
    final tolerance = (22.0 / math.max(scale, 1e-4)).clamp(0.08, 0.60);
    final north = project.northSymbol;
    if (_elementIds.contains(ArchitectNorthSymbol.id) &&
        north != null &&
        (north.position - rawModelPoint).distance <= tolerance) {
      _currentPointModel = north.position;
      _currentSnapLabel = 'Center';
      _isSnapped = true;
      _magneticGuides = const [];
      return;
    }

    // Prefer features of the selected elements before other drawing geometry.
    if (_elementIds.isNotEmpty) {
      final snap = ArchitectSnapHelper.snapFree(
        rawPoint: rawModelPoint,
        project: project,
        tolerance: tolerance,
        magnetic: true,
        wallCoresOnly: _usesWallCores(project),
        alignment: false,
        includedIds: _elementIds,
      );
      if (snap.isSnapped) {
        _currentPointModel = snap.point;
        _currentSnapLabel = snap.snapLabel;
        _isSnapped = true;
        _magneticGuides = const [];
        return;
      }
    }

    _currentPointModel = rawModelPoint;
    _currentSnapLabel = null;
    _isSnapped = false;
    _magneticGuides = const [];
  }

  void _resolveUnderlayBaseSnap(
    Offset rawModelPoint, {
    required ArchitectProject project,
    DxfDocument? dxfDoc,
    required BimCoordinateFrame frame,
    required Map<String, bool> visibility,
    ArchitectRasterUnderlay? raster,
    required double scale,
  }) {
    final tolModel = (22.0 / math.max(scale, 1e-4)).clamp(0.08, 0.60);

    if (_isCadUnderlay && dxfDoc != null) {
      final mask = ArchitectUnderlayClip.of(project);
      bool visible(Offset point) => ArchitectUnderlayClip.contains(mask, point);
      final originModel = frame.toModel(Offset.zero);
      if (visible(originModel) &&
          (rawModelPoint - originModel).distance <= tolModel) {
        _currentPointModel = originModel;
        _currentSnapLabel = 'Origin (0,0)';
        _isSnapped = true;
        _magneticGuides = const [];
        return;
      }
      final centerModel = frame.toModel(dxfDoc.bounds.center);
      if (visible(centerModel) &&
          (rawModelPoint - centerModel).distance <= tolModel) {
        _currentPointModel = centerModel;
        _currentSnapLabel = 'Center';
        _isSnapped = true;
        _magneticGuides = const [];
        return;
      }
      final cadPoint = frame.toCad(rawModelPoint);
      final tolCad = tolModel * frame.unitsPerMeter;
      final snap = DxfSnapHelper.findSnapPoint(
        document: dxfDoc,
        cadPoint: cadPoint,
        toleranceCad: tolCad,
        includeIntersections: true,
        pointFilter: (point) => visible(frame.toModel(point)),
        layerVisibility: visibility,
      );
      if (snap != null) {
        _currentPointModel = frame.toModel(snap.point);
        _currentSnapLabel = snap.type.label;
        _isSnapped = true;
        _magneticGuides = const [];
        return;
      }
    } else if (!_isCadUnderlay && raster != null) {
      final mask = raster.hasActiveMask ? raster.maskPolygon : null;
      final corners = [
        ...raster.localCorners,
        raster.pixelToLocal(
          Offset(raster.imageWidthPx / 2, raster.imageHeightPx / 2),
        ),
      ];
      final labels = ['Corner', 'Corner', 'Corner', 'Corner', 'Center'];
      for (var i = 0; i < corners.length; i++) {
        if (ArchitectUnderlayClip.contains(mask, corners[i]) &&
            (rawModelPoint - corners[i]).distance <= tolModel) {
          _currentPointModel = corners[i];
          _currentSnapLabel = labels[i];
          _isSnapped = true;
          _magneticGuides = const [];
          return;
        }
      }
      for (final edge in ArchitectUnderlayClip.segments([
        for (var i = 0; i < 4; i++) (corners[i], corners[(i + 1) % 4]),
      ], mask)) {
        final a = edge.$1, b = edge.$2;
        final midpoint = (a + b) / 2;
        final nearest = BimLineGeometry.closest(rawModelPoint, a, b);
        final atMidpoint = (rawModelPoint - midpoint).distance <= tolModel;
        if (atMidpoint || (rawModelPoint - nearest).distance <= tolModel) {
          _currentPointModel = atMidpoint ? midpoint : nearest;
          _currentSnapLabel = atMidpoint ? 'Midpoint' : 'Edge';
          _isSnapped = true;
          _magneticGuides = const [];
          return;
        }
      }
    }

    _currentPointModel = rawModelPoint;
    _currentSnapLabel = null;
    _isSnapped = false;
    _magneticGuides = const [];
  }

  /// Locks in the chosen base point and transitions to [draggingToTarget].
  void grabBasePoint(Offset basePoint, {BimCoordinateFrame? frame}) {
    _basePointModel = basePoint;
    if (_isUnderlay && _isCadUnderlay && frame != null) {
      _basePointCad = frame.toCad(basePoint);
      _invertCadY = frame.invertY;
      _cadRotationRadians = frame.rotationRadians;
      _unitsPerMeter = frame.unitsPerMeter;
    }
    _currentPointModel = basePoint;
    _phase = ArchitectDragPhase.draggingToTarget;
    _isSnapped = false;
    _currentSnapLabel = null;
    _magneticGuides = const [];
    notifyListeners();
  }

  /// Updates pointer position and snaps target to all other architectural geometry.
  void updateTargetHover(
    Offset rawModelPoint, {
    required ArchitectProject project,
    double scale = 1.0,
    DxfDocument? dxfDoc,
    BimCoordinateFrame frame = const BimCoordinateFrame(),
    Map<String, bool> visibility = const {},
    bool magnetic = true,
    bool ortho = false,
    bool verticalOnly = false,
    ArchitectSnapResult? Function(Offset delta, double tolerance)? snapTranslation,
    String? orthoLabel,
    String? ridgeLabel,
  }) {
    if (_phase != ArchitectDragPhase.draggingToTarget ||
        _basePointModel == null) {
      return;
    }

    final base = _basePointModel!;
    final constrained = ortho || verticalOnly;
    Offset constrainOrtho(Offset p) {
      if (verticalOnly) return Offset(base.dx, p.dy);
      final dx = p.dx - base.dx;
      final dy = p.dy - base.dy;
      return dx.abs() >= dy.abs()
          ? Offset(p.dx, base.dy)
          : Offset(base.dx, p.dy);
    }

    final effectiveRaw = constrained ? constrainOrtho(rawModelPoint) : rawModelPoint;
    final tolerance = (22.0 / math.max(scale, 1e-4)).clamp(0.08, 0.60);
    final translationSnap = magnetic
        ? snapTranslation?.call(effectiveRaw - base, tolerance)
        : null;
    if (translationSnap != null) {
      _currentPointModel = base + translationSnap.point;
      _isSnapped = true;
      _currentSnapLabel = translationSnap.snapLabel;
      _magneticGuides = translationSnap.magneticGuides;
      notifyListeners();
      return;
    }
    if (magnetic && !_isUnderlay && _elementIds.length == 1) {
      final section = project.sections
          .where((section) => section.id == _elementIds.single)
          .firstOrNull;
      if (section != null) {
        final delta = effectiveRaw - base;
        final ridge = ArchitectViewPlacement.snapSectionTranslation(
          project,
          section,
          delta,
          tolerance,
          moveDirection: constrained
              ? (delta.dy == 0 ? const Offset(1, 0) : const Offset(0, 1))
              : null,
        );
        if (ridge != null) {
          _currentPointModel = base + ridge.delta;
          _currentSnapLabel = ridgeLabel;
          _isSnapped = true;
          _magneticGuides = [ridge.ridge];
          notifyListeners();
          return;
        }
      }
    }

    // Snap to the project excluding the element(s) being moved
    final snap = ArchitectSnapHelper.snapWithAnchor(
      anchor: base,
      rawPoint: effectiveRaw,
      project: project,
      tolerance: tolerance,
      magnetic: magnetic,
      wallCoresOnly: _usesWallCores(project),
      alignment: true,
      excludedIds: _elementIds,
      underlay: _isCadUnderlay ? null : dxfDoc,
      frame: frame,
      visibility: visibility,
    );

    if (constrained) {
      final target = constrainOrtho(snap.point);
      _currentPointModel = target;
      _isSnapped = true;
      _currentSnapLabel = snap.snapLabel ?? orthoLabel;
      _magneticGuides =
          snap.magneticGuides.isNotEmpty ? snap.magneticGuides : [(base, target)];
    } else {
      _currentPointModel = snap.point;
      _isSnapped = snap.isSnapped;
      _currentSnapLabel = snap.snapLabel;
      _magneticGuides = snap.magneticGuides;
    }
    notifyListeners();
  }

  /// Calculates the new CAD origin and translated mask.
  ({double newOriginX, double newOriginY, List<Offset>? translatedMask})
  computeCadPlacement({
    required Offset targetPointModel,
    List<Offset>? existingMask,
  }) {
    final origin = _frameAt(targetPointModel).origin;

    List<Offset>? translatedMask;
    final d = targetPointModel - (_basePointModel ?? targetPointModel);
    if (existingMask != null && existingMask.isNotEmpty) {
      translatedMask = [for (final pt in existingMask) pt + d];
    }

    return (
      newOriginX: origin.dx,
      newOriginY: origin.dy,
      translatedMask: translatedMask,
    );
  }

  /// Calculates the new Raster position and translated mask.
  ({Offset newPosition, List<Offset>? translatedMask}) computeRasterPlacement({
    required Offset targetPointModel,
    List<Offset>? existingMask,
  }) {
    final orig = _originalRasterPosition ?? Offset.zero;
    final d = targetPointModel - (_basePointModel ?? targetPointModel);
    final newPos = orig + d;

    List<Offset>? translatedMask;
    if (existingMask != null && existingMask.isNotEmpty) {
      translatedMask = [for (final pt in existingMask) pt + d];
    }

    return (newPosition: newPos, translatedMask: translatedMask);
  }

  /// Cancels the Drag session and resets state.
  void cancel() {
    _phase = ArchitectDragPhase.idle;
    _elementIds = {};
    _isUnderlay = false;
    _isCadUnderlay = false;
    _rasterId = null;
    _defaultHandleAnchor = null;
    _defaultHandleGrip = null;
    _basePointModel = null;
    _basePointCad = null;
    _currentPointModel = null;
    _currentSnapLabel = null;
    _isSnapped = false;
    _magneticGuides = const [];
    notifyListeners();
  }

  void reset() => cancel();
}
