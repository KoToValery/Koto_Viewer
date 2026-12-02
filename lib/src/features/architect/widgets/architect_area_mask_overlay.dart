import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/geometry/bim_polygon_geometry.dart';
import '../../bim_editing/interaction/bim_overlay_keyboard_actions.dart';
import '../rendering/architect_snap_helper.dart';
import '../services/architect_polygon_editor.dart';
import 'architect_transform_point_input.dart';

enum ArchitectMaskShape { rectangle, polygon }

/// Edits an exterior crop or a set of interior exclusions with the drawing
/// viewport's point picking and the shared polygon grips.
class ArchitectAreaMaskOverlay extends StatefulWidget {
  const ArchitectAreaMaskOverlay({
    super.key,
    required this.regions,
    required this.toModel,
    required this.toScreen,
    required this.scale,
    required this.snap,
    required this.onNavigate,
    required this.onApply,
    required this.onCancel,
    this.localizeSnap,
    this.singleRegion = false,
    this.initialShape,
    this.option,
    this.toolbarRightInset = 8,
    this.keyboardActions,
  });

  final List<List<Offset>> regions;
  final Offset Function(Offset) toModel, toScreen;
  final double scale, toolbarRightInset;
  final ArchitectSnapResult Function(Offset, bool, Offset?) snap;
  final String? Function(String?)? localizeSnap;
  final void Function(Offset, double, Offset) onNavigate;
  final ValueChanged<List<List<Offset>>> onApply;
  final VoidCallback onCancel;
  final bool singleRegion;
  final ArchitectMaskShape? initialShape;
  final Widget? option;
  final BimOverlayKeyboardActions? keyboardActions;

  @override
  State<ArchitectAreaMaskOverlay> createState() => _AreaMaskState();
}

class _AreaMaskState extends State<ArchitectAreaMaskOverlay> {
  late final _regions = widget.regions.toList();
  late ArchitectMaskShape? _shape =
      widget.initialShape ??
      (_regions.isEmpty ? ArchitectMaskShape.rectangle : null);
  late int? _selected = _regions.isEmpty ? null : 0;
  final _points = <Offset>[];
  final _editor = ArchitectPolygonEditor();
  Offset? _aim;
  bool _changed = false;
  bool _invalid = false;

  void _attachKeyboardActions() {
    widget.keyboardActions?.attach(
      this,
      onConfirm: () {
        if (_editor.active || !((_shape == null && _changed) || _hasDraft)) {
          return false;
        }
        _apply();
        return true;
      },
      onCancel: () {
        if (_editor.active) {
          setState(_editor.cancel);
          return true;
        }
        widget.onCancel();
        return true;
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _attachKeyboardActions();
  }

  @override
  void didUpdateWidget(covariant ArchitectAreaMaskOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.keyboardActions != widget.keyboardActions) {
      oldWidget.keyboardActions?.detach(this);
      _attachKeyboardActions();
    }
  }

  @override
  void dispose() {
    widget.keyboardActions?.detach(this);
    super.dispose();
  }

  List<Offset> _rectangle(Offset a, Offset b) {
    final rect = Rect.fromPoints(a, b);
    return [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
  }

  bool get _hasDraft =>
      _shape == ArchitectMaskShape.polygon && _points.length >= 3;

  void _start(ArchitectMaskShape shape) => setState(() {
    _editor.cancel();
    _points.clear();
    _shape = shape;
    _selected = null;
    _aim = null;
    _invalid = false;
  });

  bool _addRegion(List<Offset> ring) {
    _invalid = !BimPolygonGeometry.valid(ring);
    if (_invalid) return false;
    if (widget.singleRegion) _regions.clear();
    _regions.add(List.unmodifiable(ring));
    _selected = _regions.length - 1;
    _points.clear();
    _shape = null;
    _changed = true;
    return true;
  }

  void _pick(Offset point) {
    _invalid = false;
    if (_shape == ArchitectMaskShape.rectangle) {
      if (_points.isEmpty) {
        _points.add(point);
      } else {
        _addRegion(_rectangle(_points.first, point));
      }
      return;
    }
    if (_shape == ArchitectMaskShape.polygon) {
      if (_hasDraft && _points.first == point) {
        _addRegion(_points);
      } else if (_points.lastOrNull != point && _points.length < 2048) {
        _points.add(point);
      }
      return;
    }
    if (_editor.active) {
      if (_editor.invalid) {
        _invalid = true;
      } else {
        final preview = _editor.preview!;
        _changed |= !listEquals(preview, _regions[_selected!]);
        _regions[_selected!] = List.unmodifiable(preview);
        _editor.cancel();
      }
      return;
    }
    final selected = _selected;
    if (selected != null &&
        _editor.start(
          'mask',
          _regions[selected],
          point,
          widget.scale,
          offsetLengthPx: 0,
          mode: BimPolygonEdgeMode.extendCatheti,
        )) {
      return;
    }
    for (var i = _regions.length - 1; i >= 0; i--) {
      if (BimPolygonGeometry.contains(_regions[i], point)) {
        _selected = i;
        return;
      }
    }
  }

  void _aimAt(Offset point) {
    _aim = point;
    if (!_editor.active) return;
    _editor.update(point, (target) => widget.snap(target, false, null), 0);
    _invalid = _editor.invalid;
  }

  ArchitectSnapResult _snap(Offset raw, bool touch) {
    if (_hasDraft && (_points.first - raw).distance * widget.scale <= 14) {
      return ArchitectSnapResult(point: _points.first, isSnapped: true);
    }
    // Grips already snap inside the polygon editor using their true position.
    if (_shape == null) return ArchitectSnapResult(point: raw);
    return widget.snap(raw, touch, _points.lastOrNull);
  }

  void _apply() {
    if (_hasDraft && !_addRegion(_points)) {
      setState(() {});
      return;
    }
    if (_changed) widget.onApply(List.unmodifiable(_regions));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final aim = _aim;
    final draft =
        _shape == ArchitectMaskShape.rectangle &&
            _points.isNotEmpty &&
            aim != null
        ? _rectangle(_points.first, aim)
        : [..._points, if (_points.isNotEmpty && aim != null) aim];
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _MaskGuidePainter(
                rings: [
                  for (final (i, ring) in _regions.indexed)
                    (i == _selected ? _editor.preview ?? ring : ring)
                        .map(widget.toScreen)
                        .toList(),
                ],
                draft: draft.map(widget.toScreen).toList(),
                selected: _selected,
                rectangle: _shape == ArchitectMaskShape.rectangle,
                color: _invalid ? colors.error : colors.primary,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: ArchitectTransformPointInput(
            key: const ValueKey('architect-area-mask-input'),
            toModel: widget.toModel,
            toScreen: widget.toScreen,
            snap: _snap,
            localizeSnap: widget.localizeSnap ?? (_) => null,
            onAim: (result) => setState(() => _aimAt(result.point)),
            onPick: (result) => setState(() => _pick(result.point)),
            singlePointerPan: true,
            onNavigate: widget.onNavigate,
          ),
        ),
        Positioned(
          top: 8,
          left: 8,
          right: widget.toolbarRightInset,
          child: Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 3,
              borderRadius: BorderRadius.circular(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: const ValueKey('architect-mask-rectangle'),
                            tooltip: l.architectMaskRectangleHint,
                            isSelected: _shape == ArchitectMaskShape.rectangle,
                            onPressed: () =>
                                _start(ArchitectMaskShape.rectangle),
                            icon: const AppIcon(AppIconId.rectangle),
                          ),
                          IconButton(
                            key: const ValueKey('architect-mask-polygon'),
                            tooltip: l.architectUnderlayMaskPolyPrompt,
                            isSelected: _shape == ArchitectMaskShape.polygon,
                            onPressed: () => _start(ArchitectMaskShape.polygon),
                            icon: const AppIcon(AppIconId.polygon),
                          ),
                          ?widget.option,
                          if (_points.isNotEmpty)
                            IconButton(
                              tooltip: l.architectZoneUndoPoint,
                              onPressed: () => setState(() {
                                _points.removeLast();
                                _invalid = false;
                              }),
                              icon: const AppIcon(AppIconId.undo),
                            ),
                          if (_shape == null && _selected != null) ...[
                            Tooltip(
                              message: l.architectMaskGripHint,
                              triggerMode: TooltipTriggerMode.tap,
                              child: const Icon(Icons.info_outline, size: 18),
                            ),
                            if (!widget.singleRegion)
                              IconButton(
                                key: const ValueKey('architect-mask-remove'),
                                tooltip: l.delete,
                                onPressed: _editor.active
                                    ? null
                                    : () => setState(() {
                                        _regions.removeAt(_selected!);
                                        _selected = null;
                                        _changed = true;
                                      }),
                                icon: const AppIcon(AppIconId.delete),
                              ),
                          ],
                          IconButton(
                            key: const ValueKey('architect-mask-cancel'),
                            tooltip: l.cancel,
                            onPressed: widget.onCancel,
                            icon: const AppIcon(AppIconId.close),
                          ),
                          IconButton.filled(
                            key: const ValueKey('architect-mask-save'),
                            tooltip: l.applyAction,
                            onPressed:
                                !_editor.active &&
                                    ((_shape == null && _changed) || _hasDraft)
                                ? _apply
                                : null,
                            icon: const AppIcon(AppIconId.confirm),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_invalid)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(l.architectSheetCropInvalid),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MaskGuidePainter extends CustomPainter {
  const _MaskGuidePainter({
    required this.rings,
    required this.draft,
    required this.selected,
    required this.rectangle,
    required this.color,
  });
  final List<List<Offset>> rings;
  final List<Offset> draft;
  final int? selected;
  final bool rectangle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color.withValues(alpha: .12);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final grip = Paint()..color = color;
    for (final (i, ring) in rings.indexed) {
      final path = Path()..addPolygon(ring, true);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
      if (i != selected) continue;
      for (final (j, point) in ring.indexed) {
        canvas.drawCircle(point, 4, grip);
        final middle = (point + ring[(j + 1) % ring.length]) / 2;
        canvas.drawRect(
          Rect.fromCenter(center: middle, width: 7, height: 7),
          grip,
        );
      }
    }
    if (draft.isNotEmpty) {
      final path = Path()..addPolygon(draft, rectangle);
      if (rectangle) canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
      for (final point in draft) {
        canvas.drawCircle(point, 3, grip);
      }
    }
  }

  @override
  bool shouldRepaint(_MaskGuidePainter oldDelegate) => true;
}
