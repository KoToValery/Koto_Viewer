// === SECTION: ARCHITECT DECORATIVE DRAFTING OVERLAY ===
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/interaction/bim_overlay_keyboard_actions.dart';
import '../models/architect_project.dart';
import '../rendering/architect_2d_painter.dart';
import '../rendering/architect_offset_grip.dart';
import '../rendering/architect_snap_helper.dart';
import '../services/architect_command_controller.dart';
import '../services/architect_decorative_geometry.dart';
import '../services/architect_element_tool.dart';
import '../services/architect_polygon_geometry.dart';
import '../services/architect_projection_editing.dart';
import 'architect_dialog.dart';
import 'architect_numeric_keypad.dart';

class ArchitectDecorativeDraftingOverlay extends StatefulWidget {
  final ArchitectCommandController controller;
  final ArchitectElementTool elementTool;
  final ArchitectTool activeTool;
  final Map<String, Path> paths;
  final Map<String, Path> roofProfiles;
  final Offset origin;
  final Offset right;
  final Offset inward;
  final bool elevation;
  final Offset Function(Offset) toView;
  final Offset Function(Offset) toScreen;
  final void Function(Offset, double, Offset)? onNavigate;
  final double scale;
  final double handleLength;
  final ValueChanged<String?> onFinish;
  final BimOverlayKeyboardActions? keyboardActions;

  const ArchitectDecorativeDraftingOverlay({
    super.key,
    required this.controller,
    required this.elementTool,
    required this.activeTool,
    required this.paths,
    this.roofProfiles = const {},
    required this.origin,
    required this.right,
    required this.inward,
    required this.elevation,
    required this.toView,
    required this.toScreen,
    this.onNavigate,
    required this.scale,
    this.handleLength = ArchitectOffsetGrip.defaultLength,
    required this.onFinish,
    this.keyboardActions,
  });

  @override
  State<ArchitectDecorativeDraftingOverlay> createState() =>
      _ArchitectDecorativeDraftingOverlayState();
}

class _ArchitectDecorativeDraftingOverlayState
    extends State<ArchitectDecorativeDraftingOverlay> {
  final List<Offset> _points = [];
  Offset? _cursorView;
  Offset? _snappedPoint;
  List<(Offset, Offset)> _guides = const [];
  bool _isSemiArch = false;
  double _lastScale = 1.0;
  Offset? _touchLeader;
  Offset _aimFromPointer = Offset.zero;
  bool _touch = false;
  bool _navigating = false;
  bool _invalidProfile = false;

  ArchitectOffsetGrip? get _grip {
    final cursor = _cursorView;
    final leader = _touchLeader;
    return cursor == null || leader == null
        ? null
        : ArchitectOffsetGrip(widget.toScreen(cursor), leader);
  }

  ArchitectProject get _project => widget.controller.project;

  void _attachKeyboardActions() {
    widget.keyboardActions?.attach(
      this,
      onConfirm: () {
        if (widget.activeTool == ArchitectTool.decorativeProfile &&
            widget.elementTool.activeDecorativePreset == null &&
            _points.length >= 3) {
          _commitProfile();
          return true;
        }
        final cursor = _cursorView;
        if (cursor == null) return false;
        _acceptPoint(cursor);
        return true;
      },
      onCancel: () {
        widget.onFinish(null);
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
  void didUpdateWidget(covariant ArchitectDecorativeDraftingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.keyboardActions != oldWidget.keyboardActions) {
      oldWidget.keyboardActions?.detach(this);
      _attachKeyboardActions();
    }
    if (oldWidget.activeTool != widget.activeTool ||
        oldWidget.elevation != widget.elevation) {
      _points.clear();
      _cursorView = null;
      _snappedPoint = null;
      _guides = const [];
      _touchLeader = null;
      _invalidProfile = false;
    }
  }

  @override
  void dispose() {
    widget.keyboardActions?.detach(this);
    super.dispose();
  }

  /// Resolves magnetic vertex/midpoint/orthogonal snap in (X, Z) view coordinates.
  Offset _resolveSnap(Offset rawView) {
    _guides = const [];
    final snapRadius = 12.0 / widget.scale;
    Offset? bestPoint;
    double bestDist = snapRadius;

    // 1. Snap to first drafted point to close polygon
    if (_points.length >= 3) {
      final d = (rawView - _points.first).distance;
      if (d <= snapRadius * 1.3) {
        _snappedPoint = _points.first;
        return _points.first;
      }
    }

    // 2. Snap to vertices and corners of visible projection paths
    for (final path in [
      ...widget.paths.values,
      ...widget.roofProfiles.values,
    ]) {
      final b = path.getBounds();
      for (final corner in [
        b.topLeft,
        b.topRight,
        b.bottomRight,
        b.bottomLeft,
        b.center,
        Offset(b.center.dx, b.top),
        Offset(b.center.dx, b.bottom),
        Offset(b.left, b.center.dy),
        Offset(b.right, b.center.dy),
      ]) {
        final d = (rawView - corner).distance;
        if (d < bestDist) {
          bestDist = d;
          bestPoint = corner;
        }
      }
      for (final metric in path.computeMetrics()) {
        if (metric.length <= 1e-4) continue;
        for (final frac in const [0.0, 0.5, 1.0]) {
          final tangent = metric.getTangentForOffset(metric.length * frac);
          if (tangent == null) continue;
          final d = (rawView - tangent.position).distance;
          if (d < bestDist) {
            bestDist = d;
            bestPoint = tangent.position;
          }
        }
      }
    }

    if (bestPoint != null) {
      _snappedPoint = bestPoint;
      return bestPoint;
    }

    // Keep an object snap exact. Otherwise compare the first and last point
    // using the same direction guides as the drawing tools.
    var closest = 8.0 / widget.scale;
    for (final anchor in {_points.firstOrNull, _points.lastOrNull}.nonNulls) {
      final delta = rawView - anchor;
      final snap = ArchitectSnapHelper.snapDirection(
        anchor: anchor,
        delta: delta,
        scale: widget.scale,
      );
      final gap = (snap.point - delta).distance;
      if (snap.isSnapped && gap < closest) {
        closest = gap;
        bestPoint = anchor + snap.point;
        _guides = snap.magneticGuides;
      }
    }
    _snappedPoint = bestPoint;
    return bestPoint ?? rawView;
  }

  void _acceptPoint(Offset pt) {
    // Preset placement if a template is active
    final preset = widget.elementTool.activeDecorativePreset;
    if (preset != null &&
        widget.activeTool == ArchitectTool.decorativeProfile) {
      _placePresetAt(pt, preset);
      return;
    }

    switch (widget.activeTool) {
      case ArchitectTool.decorativeProfile:
        if (_points.length >= 3 && pt == _points.first) {
          _commitProfile();
          return;
        }
        if (_points.contains(pt)) return;
        setState(() {
          _invalidProfile = false;
          _points.add(pt);
          _cursorView = pt;
          _guides = const [];
        });
      case ArchitectTool.decorativeFrame:
      case ArchitectTool.decorativeArc:
      case ArchitectTool.decorativeVoid:
        if (_points.isEmpty) {
          setState(() {
            _points.add(pt);
            _cursorView = pt;
            _guides = const [];
          });
        } else {
          final p1 = _points.first;
          if ((pt - p1).distance >= 0.02) {
            _commitTwoPointTool(p1, pt);
          }
        }
      default:
        break;
    }
  }

  void _placePresetAt(Offset viewPt, ArchitectDecorativeElement preset) {
    final id = ArchitectElementId.next('decor');
    final w = preset.spanLength;
    final depth = widget.elementTool.decorativeDepth;
    final span = widget.elementTool.decorativeSpanLength;
    final List<Offset> viewContour = [
      for (final p in preset.frontPolygon)
        Offset(viewPt.dx - w / 2 + p.dx, viewPt.dy + p.dy),
    ];
    final created = widget.elevation
        ? ArchitectDecorativeGeometry.createFromElevation(
            id: id,
            project: _project,
            viewOrigin: widget.origin,
            viewRight: widget.right,
            viewInward: widget.inward,
            viewContour: viewContour,
            viewHoles: [
              for (final hole in preset.frontHoles)
                [
                  for (final p in hole)
                    Offset(viewPt.dx - w / 2 + p.dx, viewPt.dy + p.dy),
                ],
            ],
            depth: depth,
            normalOffset: widget.elementTool.decorativeNormalOffset,
            frameWidth: preset.frameWidth,
            material: widget.elementTool.decorativeMaterial,
            name: preset.name,
          )
        : ArchitectDecorativeGeometry.createFromSection(
            id: id,
            project: _project,
            sectionOrigin: widget.origin,
            sectionRight: widget.right,
            viewProfile: [
              for (final p in preset.sidePolygon)
                Offset(viewPt.dx + p.dx, viewPt.dy + p.dy),
            ],
            sectionHoles: [
              for (final hole in preset.sideHoles)
                [for (final p in hole) viewPt + p],
            ],
            spanLength: span,
            frameWidth: preset.frameWidth,
            normalOffset: widget.elementTool.decorativeNormalOffset,
            material: widget.elementTool.decorativeMaterial,
            name: preset.name,
          );
    final profile = widget.elevation
        ? preset.withDepth(depth)
        : preset.withWidth(span);
    final withProfile = widget.elevation
        ? created.element.copyWith(
            sidePolygon: profile.sidePolygon,
            sideHoles: profile.sideHoles,
          )
        : created.element.copyWith(
            frontPolygon: profile.frontPolygon,
            frontHoles: profile.frontHoles,
          );
    _create(
      created.storeyId,
      withProfile.copyWith(
        presetId: preset.presetId,
        frontRotation: preset.frontRotation,
        frontMirrored: preset.frontMirrored,
        projectionTransform: preset.projectionTransform,
        showOnPlan: preset.showOnPlan,
      ),
    );
  }

  void _commitProfile() {
    if (!BimPolygonGeometry.valid(_points)) {
      setState(() => _invalidProfile = true);
      return;
    }
    final id = ArchitectElementId.next('decor');
    final created = widget.elevation
        ? ArchitectDecorativeGeometry.createFromElevation(
            id: id,
            project: _project,
            viewOrigin: widget.origin,
            viewRight: widget.right,
            viewInward: widget.inward,
            viewContour: List<Offset>.from(_points),
            depth: widget.elementTool.decorativeDepth,
            normalOffset: widget.elementTool.decorativeNormalOffset,
            material: widget.elementTool.decorativeMaterial,
          )
        : ArchitectDecorativeGeometry.createFromSection(
            id: id,
            project: _project,
            sectionOrigin: widget.origin,
            sectionRight: widget.right,
            viewProfile: List<Offset>.from(_points),
            spanLength: widget.elementTool.decorativeSpanLength,
            normalOffset: widget.elementTool.decorativeNormalOffset,
            material: widget.elementTool.decorativeMaterial,
          );
    _create(created.storeyId, created.element);
  }

  void _create(String storeyId, ArchitectDecorativeElement element) {
    widget.controller.execute(
      CreateArchitectDecorativeElement(storeyId: storeyId, element: element),
    );
    widget.onFinish(element.id);
  }

  void _commitTwoPointTool(Offset p1, Offset p2) {
    final rect = Rect.fromPoints(p1, p2);
    if (widget.activeTool == ArchitectTool.decorativeVoid) {
      _commitVoidCutout(rect);
      return;
    }

    List<Offset> contour;
    double? frameW;
    if (widget.activeTool == ArchitectTool.decorativeFrame) {
      if (rect.width < 0.02 || rect.height < 0.02) return;
      contour = [
        Offset(rect.left, rect.top),
        Offset(rect.right, rect.top),
        Offset(rect.right, rect.bottom),
        Offset(rect.left, rect.bottom),
      ];
      final fw = widget.elementTool.decorativeFrameWidth;
      frameW = (fw > 1e-4 && fw * 2 < math.min(rect.width, rect.height))
          ? fw
          : null;
    } else {
      // Circle or Semicircular Arch
      final radius = (p2 - p1).distance;
      if (radius < 0.02) return;
      if (_isSemiArch) {
        const steps = 20;
        contour = [
          for (var i = 0; i <= steps; i++)
            Offset(
              p1.dx + radius * math.cos(math.pi * (1.0 - i / steps)),
              p1.dy + radius * math.sin(math.pi * (1.0 - i / steps)),
            ),
        ];
      } else {
        const steps = 28;
        contour = [
          for (var i = 0; i < steps; i++)
            Offset(
              p1.dx + radius * math.cos(2 * math.pi * i / steps),
              p1.dy + radius * math.sin(2 * math.pi * i / steps),
            ),
        ];
      }
    }

    final id = ArchitectElementId.next('decor');
    final created = widget.elevation
        ? ArchitectDecorativeGeometry.createFromElevation(
            id: id,
            project: _project,
            viewOrigin: widget.origin,
            viewRight: widget.right,
            viewInward: widget.inward,
            viewContour: contour,
            depth: widget.elementTool.decorativeDepth,
            normalOffset: widget.elementTool.decorativeNormalOffset,
            frameWidth: frameW,
            material: widget.elementTool.decorativeMaterial,
          )
        : ArchitectDecorativeGeometry.createFromSection(
            id: id,
            project: _project,
            sectionOrigin: widget.origin,
            sectionRight: widget.right,
            viewProfile: contour,
            spanLength: widget.elementTool.decorativeSpanLength,
            normalOffset: widget.elementTool.decorativeNormalOffset,
            frameWidth: frameW,
            material: widget.elementTool.decorativeMaterial,
          );
    _create(created.storeyId, created.element);
  }

  void _commitVoidCutout(Rect viewRect) {
    if (viewRect.width < 0.01 || viewRect.height < 0.01) return;
    final center = viewRect.center;
    final hits = ArchitectProjectionEditing.pickAll(
      _project,
      widget.paths,
      center,
      20.0 / widget.scale,
    );
    for (final hitId in hits) {
      final ref = ArchitectProjectionEditing.find(_project, hitId);
      if (ref == null || !ref.isDecorative) continue;
      final decor = ref.storey.decorativeElements.firstWhere(
        (d) => d.id == hitId,
      );
      final bounds = ArchitectDecorativeGeometry.viewBounds(
        ref.storey,
        decor,
        widget.origin,
        widget.right,
      );
      final localHole = [
        Offset(viewRect.left - bounds.left, viewRect.top - bounds.top),
        Offset(viewRect.right - bounds.left, viewRect.top - bounds.top),
        Offset(viewRect.right - bounds.left, viewRect.bottom - bounds.top),
        Offset(viewRect.left - bounds.left, viewRect.bottom - bounds.top),
      ];
      final updated = widget.elevation
          ? decor.copyWith(frontHoles: [...decor.frontHoles, localHole])
          : decor.copyWith(sideHoles: [...decor.sideHoles, localHole]);
      widget.controller.execute(
        UpdateArchitectDecorativeElement(
          storeyId: ref.storey.id,
          element: updated,
        ),
      );
      widget.onFinish(decor.id);
      return;
    }
    setState(() {
      _points.clear();
      _cursorView = null;
      _snappedPoint = null;
      _guides = const [];
    });
  }

  bool get _rectangular =>
      widget.activeTool == ArchitectTool.decorativeFrame ||
      widget.activeTool == ArchitectTool.decorativeVoid;

  Future<void> _promptExactPoint() async {
    if (_points.isEmpty) return;
    final last = _points.last;
    final delta = (_cursorView ?? last) - last;
    final unit = _project.units;
    final l = context.l10n;
    final decimals = math.max(
      _project.distanceDecimals,
      architectNumericDecimals(unit),
    );
    String initial(double metres) =>
        formatArchitectNumericValue(unit.toUnit(metres), decimals: decimals);
    if (!_rectangular) {
      final result = await ArchitectNumericKeypad.showInputDialog(
        context,
        title: widget.activeTool == ArchitectTool.decorativeArc
            ? l.architectRadius
            : l.architectDecorativeLength,
        initialText: initial(delta.distance),
        unitLabel: unit.symbol,
        decimals: decimals,
        min: unit.toUnit(
          widget.activeTool == ArchitectTool.decorativeArc ? .02 : .0001,
        ),
        applyLabel: l.save,
      );
      if (!mounted || result == null) return;
      final direction = delta.distance > 1e-6
          ? delta / delta.distance
          : const Offset(1, 0);
      _acceptPoint(last + direction * unit.fromUnit(result));
      return;
    }

    final min = unit.toUnit(
      widget.activeTool == ArchitectTool.decorativeVoid ? .01 : .02,
    );
    final form = GlobalKey<FormState>();
    var width = unit.toUnit(delta.dx.abs()),
        height = unit.toUnit(delta.dy.abs());
    final result = await showDialog<Offset>(
      context: context,
      builder: (ctx) => architectAlertDialog(
        title: Text(l.architectSheetDimensions),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (label, metres, setValue)
                  in <(String, double, ValueChanged<double>)>[
                    (
                      l.architectDecorativeWidth,
                      delta.dx.abs(),
                      (value) => width = value,
                    ),
                    (
                      l.architectDecorativeHeight,
                      delta.dy.abs(),
                      (value) => height = value,
                    ),
                  ])
                ArchitectNumericFormField(
                  title: label,
                  decoration: InputDecoration(
                    labelText: label,
                    suffixText: unit.symbol,
                  ),
                  unitLabel: unit.symbol,
                  initialValue: initial(metres),
                  decimals: decimals,
                  min: min,
                  validator: (text) {
                    final value = double.tryParse(text ?? '');
                    return value != null && value.isFinite && value >= min
                        ? null
                        : l.roofUiNumericInvalid;
                  },
                  onSaved: (text) => setValue(double.parse(text!)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              form.currentState!.save();
              Navigator.pop(
                ctx,
                Offset(
                  unit.fromUnit(width) * (delta.dx < 0 ? -1 : 1),
                  unit.fromUnit(height) * (delta.dy < 0 ? -1 : 1),
                ),
              );
            },
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (mounted && result != null) _acceptPoint(last + result);
  }

  String _hintText(AppLocalizations l) {
    if (!widget.elevation &&
        widget.activeTool == ArchitectTool.decorativeProfile) {
      return l.architectDecorativeHintSection;
    }
    return switch (widget.activeTool) {
      ArchitectTool.decorativeProfile => l.architectDecorativeHintFacade,
      ArchitectTool.decorativeFrame => l.architectDecorativeHintFrame,
      ArchitectTool.decorativeArc => l.architectDecorativeHintArc,
      ArchitectTool.decorativeVoid => l.architectDecorativeHintVoid,
      _ => l.architectDecorativeHintFacade,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;

    return Stack(
      fit: StackFit.expand,
      children: [
        Listener(
          onPointerDown: (event) {
            if (_navigating) return;
            _touch = event.kind == PointerDeviceKind.touch;
            final grip = _grip;
            _aimFromPointer =
                _touch && grip != null && grip.hit(event.localPosition)
                ? grip.anchor - event.localPosition
                : -ArchitectOffsetGrip.diagonal(
                    _touch ? widget.handleLength : 0,
                  );
          },
          onPointerHover: (event) {
            final viewPt = widget.toView(event.localPosition);
            setState(() {
              _touch = false;
              _touchLeader = null;
              _cursorView = _resolveSnap(viewPt);
            });
          },
          onPointerSignal: widget.onNavigate == null
              ? null
              : (event) {
                  if (event is PointerScrollEvent) {
                    widget.onNavigate!(
                      Offset.zero,
                      event.scrollDelta.dy < 0 ? 1.1 : 1 / 1.1,
                      event.localPosition,
                    );
                  }
                },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              final grip = _grip;
              if (_touch && grip != null && grip.hit(details.localPosition)) {
                _acceptPoint(_cursorView!);
              } else {
                final pt = _resolveSnap(widget.toView(details.localPosition));
                if (_touch) {
                  setState(() {
                    _cursorView = pt;
                    _touchLeader = widget.handleLength > 0
                        ? ArchitectOffsetGrip.diagonal(widget.handleLength)
                        : null;
                  });
                } else {
                  _acceptPoint(pt);
                }
              }
            },
            onScaleStart: (details) {
              _lastScale = 1.0;
              _navigating = details.pointerCount > 1;
              if (details.pointerCount == 1) {
                _aim(details.localFocalPoint);
              }
            },
            onScaleUpdate: (details) {
              if (details.pointerCount >= 2) {
                _navigating = true;
                widget.onNavigate?.call(
                  details.focalPointDelta,
                  details.scale / _lastScale,
                  details.localFocalPoint,
                );
                _lastScale = details.scale;
                return;
              }
              if (!_navigating) _aim(details.localFocalPoint);
            },
            onScaleEnd: (_) => _navigating = false,
            child: CustomPaint(
              painter: _DecorativeDraftPainter(
                activeTool: widget.activeTool,
                points: _points,
                cursorView: _cursorView,
                snappedPoint: _snappedPoint,
                guides: _guides,
                grip: _grip,
                frameWidth: widget.elementTool.decorativeFrameWidth,
                isSemiArch: _isSemiArch,
                toScreen: widget.toScreen,
                unit: _project.units,
                decimals: _project.distanceDecimals,
              ),
            ),
          ),
        ),

        // Top HUD bar with hint, arch toggle, segment length input, undo/finish
        Positioned(
          top: 8,
          left: 12,
          right: 12,
          child: SafeArea(
            bottom: false,
            child: Center(
              child: Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Icon(Icons.architecture, size: 18, color: colors.primary),
                      Tooltip(
                        message: _hintText(l),
                        child: const Icon(Icons.help_outline, size: 18),
                      ),
                      if (_invalidProfile)
                        Text(l.architectDecorativeInvalidProfile),
                      if (widget.activeTool == ArchitectTool.decorativeArc)
                        FilterChip(
                          visualDensity: VisualDensity.compact,
                          selected: _isSemiArch,
                          label: Text(l.architectToolDecorativeArc),
                          onSelected: (v) => setState(() => _isSemiArch = v),
                        ),
                      if (_points.isNotEmpty && _cursorView != null)
                        ActionChip(
                          key: const ValueKey('decorative-draft-exact'),
                          tooltip: l.architectFenestrationExactDimension,
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(
                            Icons.calculate_outlined,
                            size: 16,
                          ),
                          label: Text(
                            _rectangular
                                ? l.architectSheetDimensions
                                : _project.formatLength(
                                    (_cursorView! - _points.last).distance,
                                  ),
                          ),
                          onPressed: _promptExactPoint,
                        ),
                      if (_points.isNotEmpty)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: l.commandIconUndo,
                          onPressed: () => setState(() {
                            _points.removeLast();
                            _invalidProfile = false;
                            _guides = const [];
                            _snappedPoint = null;
                          }),
                          icon: const AppIcon(AppIconId.undo, size: 18),
                        ),
                      if (_touch && _cursorView != null)
                        IconButton(
                          key: const ValueKey('decorative-draft-point'),
                          tooltip: l.architectDecorativePlacePoint,
                          onPressed: () => _acceptPoint(_cursorView!),
                          icon: const Icon(Icons.add_location_alt_outlined),
                        ),
                      if (_points.length >= 3 &&
                          widget.activeTool == ArchitectTool.decorativeProfile)
                        FilledButton.tonalIcon(
                          key: const ValueKey('decorative-draft-finish'),
                          onPressed: _commitProfile,
                          icon: const AppIcon(AppIconId.confirm, size: 16),
                          label: Text(l.architectDimensionFinish),
                        ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: l.cancel,
                        onPressed: () => widget.onFinish(null),
                        icon: const AppIcon(AppIconId.close, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _aim(Offset screen) {
    setState(() {
      _cursorView = _resolveSnap(widget.toView(screen + _aimFromPointer));
      _touchLeader = _touch && widget.handleLength > 0
          ? ArchitectOffsetGrip.diagonal(widget.handleLength)
          : null;
    });
  }
}

class _DecorativeDraftPainter extends CustomPainter {
  final ArchitectTool activeTool;
  final List<Offset> points;
  final Offset? cursorView;
  final Offset? snappedPoint;
  final List<(Offset, Offset)> guides;
  final ArchitectOffsetGrip? grip;
  final double frameWidth;
  final bool isSemiArch;
  final Offset Function(Offset) toScreen;
  final ArchitectUnit unit;
  final int decimals;

  const _DecorativeDraftPainter({
    required this.activeTool,
    required this.points,
    required this.cursorView,
    required this.snappedPoint,
    required this.guides,
    required this.grip,
    required this.frameWidth,
    required this.isSemiArch,
    required this.toScreen,
    required this.unit,
    required this.decimals,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = const Color(0xFF00838F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final fillPaint = Paint()
      ..color = const Color(0x2600ACC1)
      ..style = PaintingStyle.fill;
    final guidePaint = Paint()
      ..color = const Color(0xB000838F)
      ..strokeWidth = 1;
    for (final (from, to) in guides) {
      canvas.drawLine(toScreen(from), toScreen(to), guidePaint);
    }

    if (points.isNotEmpty) {
      if (activeTool == ArchitectTool.decorativeProfile) {
        final previewPts = [...points, ?cursorView];
        final screenPts = previewPts.map(toScreen).toList();
        if (screenPts.length >= 3) {
          final poly = Path()..addPolygon(screenPts, true);
          canvas.drawPath(poly, fillPaint);
        }
        for (var i = 0; i + 1 < screenPts.length; i++) {
          canvas.drawLine(screenPts[i], screenPts[i + 1], strokePaint);
        }
        // Closing dashed line preview
        if (screenPts.length >= 3) {
          canvas.drawLine(
            screenPts.last,
            screenPts.first,
            Paint()
              ..color = const Color(0x8800838F)
              ..strokeWidth = 1.2,
          );
        }
        for (var i = 0; i < points.length; i++) {
          final sPt = toScreen(points[i]);
          canvas.drawCircle(
            sPt,
            i == 0 ? 6.0 : 4.0,
            Paint()
              ..color = i == 0
                  ? const Color(0xFF00ACC1)
                  : const Color(0xFF006064),
          );
        }
      } else if ((activeTool == ArchitectTool.decorativeFrame ||
              activeTool == ArchitectTool.decorativeVoid) &&
          cursorView != null) {
        final p1 = points.first;
        final p2 = cursorView!;
        final rectScreen = Rect.fromPoints(toScreen(p1), toScreen(p2));
        final isVoid = activeTool == ArchitectTool.decorativeVoid;
        final path = Path()..addRect(rectScreen);
        if (!isVoid && frameWidth > 1e-4) {
          final rView = Rect.fromPoints(p1, p2);
          if (rView.width > frameWidth * 2 && rView.height > frameWidth * 2) {
            final innerView = rView.deflate(frameWidth);
            final innerScreen = Rect.fromPoints(
              toScreen(innerView.topLeft),
              toScreen(innerView.bottomRight),
            );
            path.fillType = PathFillType.evenOdd;
            path.addRect(innerScreen);
          }
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = isVoid
                ? const Color(0x33D32F2F)
                : const Color(0x2600ACC1),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = isVoid ? const Color(0xFFD32F2F) : const Color(0xFF00838F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        final wMetres = (p2.dx - p1.dx).abs();
        final hMetres = (p2.dy - p1.dy).abs();
        _drawDimensionBadge(
          canvas,
          rectScreen.center,
          '${unit.format(wMetres, decimals: decimals)} × ${unit.format(hMetres, decimals: decimals)}',
        );
      } else if (activeTool == ArchitectTool.decorativeArc &&
          cursorView != null) {
        final center = points.first;
        final radius = (cursorView! - center).distance;
        const steps = 28;
        final viewPts = [
          for (var i = 0; i <= steps; i++)
            if (isSemiArch)
              Offset(
                center.dx + radius * math.cos(math.pi * (1.0 - i / steps)),
                center.dy + radius * math.sin(math.pi * (1.0 - i / steps)),
              )
            else
              Offset(
                center.dx + radius * math.cos(2 * math.pi * i / steps),
                center.dy + radius * math.sin(2 * math.pi * i / steps),
              ),
        ];
        final screenPts = viewPts.map(toScreen).toList();
        final path = Path()..addPolygon(screenPts, true);
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
        _drawDimensionBadge(
          canvas,
          toScreen(center),
          'R = ${unit.format(radius, decimals: decimals)}',
        );
      }
    }

    // Draw magnetic snap indicator
    if (snappedPoint != null) {
      final at = toScreen(snappedPoint!);
      final snapPaint = Paint()
        ..color = const Color(0xFF00ACC1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawRect(
        Rect.fromCenter(center: at, width: 12, height: 12),
        snapPaint,
      );
      canvas.drawLine(
        at - const Offset(8, 0),
        at + const Offset(8, 0),
        snapPaint,
      );
      canvas.drawLine(
        at - const Offset(0, 8),
        at + const Offset(0, 8),
        snapPaint,
      );
    }
    grip?.paint(canvas);
  }

  void _drawDimensionBadge(Canvas canvas, Offset center, String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF004D40),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    final box = Rect.fromCenter(
      center: center,
      width: tp.width + 10,
      height: tp.height + 6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(4)),
      Paint()..color = const Color(0xF0FFFFFF),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(4)),
      Paint()
        ..color = const Color(0xFF00838F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    tp.paint(canvas, Offset(box.left + 5, box.top + 3));
  }

  @override
  bool shouldRepaint(covariant _DecorativeDraftPainter oldDelegate) => true;
}
