// === SECTION: ARCHITECT DECORATIVE DRAFTING OVERLAY ===
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'architect_draft_action_button.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/interaction/bim_overlay_keyboard_actions.dart';
import '../models/architect_contour.dart';
import '../models/architect_project.dart';
import '../rendering/architect_2d_painter.dart';
import '../rendering/architect_offset_grip.dart';
import '../rendering/architect_snap_helper.dart';
import '../services/architect_command_controller.dart';
import '../services/architect_decorative_geometry.dart';
import '../services/architect_element_tool.dart';
import '../services/architect_polygon_geometry.dart';
import '../services/architect_profile_draft_geometry.dart';
import '../services/architect_profile_snap.dart';
import '../services/architect_projection_editing.dart';
import 'architect_profile_segment_input.dart';
import 'architect_profile_shape_menu.dart';
import 'architect_transform_point_input.dart';

class ArchitectDecorativeDraftingOverlay extends StatefulWidget {
  final ArchitectCommandController controller;
  final ArchitectElementTool elementTool;
  final ArchitectTool activeTool;
  final Map<String, Path> paths;
  final Map<String, Path> roofProfiles;
  final Iterable<Path> sectionLayers;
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
    this.sectionLayers = const [],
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
  ArchitectSnapResult? _aim;
  Offset? get _cursorView => _aim?.point;
  bool _isSemiArch = false;
  bool _invalidProfile = false;
  String? _presetId;

  ArchitectProject get _project => widget.controller.project;
  ArchitectProfileShape get _shape => widget.elementTool.decorativeProfileShape;
  bool get _customProfile =>
      widget.activeTool == ArchitectTool.decorativeProfile &&
      widget.elementTool.activeDecorativePreset == null;
  bool get _strip => _customProfile && _shape == ArchitectProfileShape.strip;
  bool get _tracing =>
      _customProfile && (_shape == ArchitectProfileShape.freeform || _strip);
  bool get _canFinish => _tracing && _points.length >= (_strip ? 2 : 3);

  void _attachKeyboardActions() {
    widget.keyboardActions?.attach(
      this,
      onConfirm: () {
        if (_canFinish) {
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
    _presetId = widget.elementTool.activeDecorativePreset?.id;
    _attachKeyboardActions();
  }

  @override
  void didUpdateWidget(covariant ArchitectDecorativeDraftingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.keyboardActions != oldWidget.keyboardActions) {
      oldWidget.keyboardActions?.detach(this);
      _attachKeyboardActions();
    }
    final presetId = widget.elementTool.activeDecorativePreset?.id;
    if (oldWidget.activeTool != widget.activeTool ||
        oldWidget.elevation != widget.elevation ||
        _presetId != presetId) {
      _presetId = presetId;
      _points.clear();
      _aim = null;
      _isSemiArch = false;
      _invalidProfile = false;
    }
  }

  @override
  void dispose() {
    widget.keyboardActions?.detach(this);
    super.dispose();
  }

  ArchitectSnapResult _resolveSnap(Offset raw, bool _) =>
      ArchitectProfileSnap.resolve(
        raw: raw,
        scale: widget.scale,
        anchors: [_points.lastOrNull, _points.firstOrNull].nonNulls,
        closeAt: _tracing && _points.length >= 3 ? _points.first : null,
        paths: [
          ...widget.paths.values,
          ...widget.roofProfiles.values,
          ...widget.sectionLayers,
        ],
      );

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
        if (!_tracing && _points.isNotEmpty) {
          _commitTwoPointTool(_points.first, pt);
          return;
        }
        if (_canFinish && _points.length >= 3 && pt == _points.first) {
          _commitProfile(closed: true);
          return;
        }
        if (_points.contains(pt)) return;
        setState(() {
          _invalidProfile = false;
          _points.add(pt);
          _aim = ArchitectSnapResult(point: pt);
        });
      case ArchitectTool.decorativeFrame:
      case ArchitectTool.decorativeArc:
      case ArchitectTool.decorativeVoid:
        if (_points.isEmpty) {
          setState(() {
            _points.add(pt);
            _aim = ArchitectSnapResult(point: pt);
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
            material: preset.material,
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
            material: preset.material,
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
        customColor: preset.customColor,
        showOnPlan: preset.showOnPlan,
      ),
    );
  }

  void _commitProfile({bool closed = false}) {
    if (_strip) {
      final dimensions = widget.elementTool.decorativeStripDimensions;
      final strip = ArchitectProfileDraftGeometry.strip(
        _points,
        dimensions.dx,
        closed: closed,
      );
      if (strip == null) {
        setState(() => _invalidProfile = true);
        return;
      }
      _commitContour(strip.outer, holes: strip.holes, extrusion: dimensions.dy);
      return;
    }
    if (!BimPolygonGeometry.valid(_points)) {
      setState(() => _invalidProfile = true);
      return;
    }
    _commitContour(List.of(_points));
  }

  void _commitContour(
    List<Offset> contour, {
    List<List<Offset>> holes = const [],
    double? frameWidth,
    double? extrusion,
  }) {
    final id = ArchitectElementId.next('decor');
    final created = widget.elevation
        ? ArchitectDecorativeGeometry.createFromElevation(
            id: id,
            project: _project,
            viewOrigin: widget.origin,
            viewRight: widget.right,
            viewInward: widget.inward,
            viewContour: contour,
            viewHoles: holes,
            depth: extrusion ?? widget.elementTool.decorativeDepth,
            frameWidth: frameWidth,
            normalOffset: widget.elementTool.decorativeNormalOffset,
          )
        : ArchitectDecorativeGeometry.createFromSection(
            id: id,
            project: _project,
            sectionOrigin: widget.origin,
            sectionRight: widget.right,
            viewProfile: contour,
            sectionHoles: holes,
            spanLength: extrusion ?? widget.elementTool.decorativeSpanLength,
            frameWidth: frameWidth,
            normalOffset: widget.elementTool.decorativeNormalOffset,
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
    if (_rectangular) {
      final minimum = _customProfile ? .01 : .02;
      if (rect.width < minimum || rect.height < minimum) return;
      final fw = widget.elementTool.decorativeFrameWidth;
      final frameWidth =
          widget.activeTool == ArchitectTool.decorativeFrame &&
              fw > 1e-4 &&
              fw * 2 < math.min(rect.width, rect.height)
          ? fw
          : null;
      _commitContour(
        ArchitectProfileDraftGeometry.rectangle(p1, p2),
        frameWidth: frameWidth,
      );
    } else if ((p2 - p1).distance >= (_customProfile ? .005 : .02)) {
      _commitContour(
        ArchitectProfileDraftGeometry.circle(p1, p2, semicircle: _isSemiArch),
      );
    }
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
      _aim = null;
    });
  }

  bool get _rectangular =>
      widget.activeTool == ArchitectTool.decorativeFrame ||
      widget.activeTool == ArchitectTool.decorativeVoid ||
      (_customProfile && _shape == ArchitectProfileShape.rectangle);

  Future<void> _promptExactPoint() async {
    final anchor = _points.last;
    final aim = _cursorView ?? anchor;
    final shape = _shape;
    final tool = widget.activeTool;
    final unit = _project.units;
    final decimals = _project.distanceDecimals;
    final l = context.l10n;
    final point = _rectangular
        ? await showArchitectProfileCornerInput(
            context,
            anchor: anchor,
            aim: aim,
            unit: unit,
            decimals: decimals,
            minimum: tool == ArchitectTool.decorativeVoid
                ? .01
                : _customProfile
                ? .01
                : .02,
          )
        : await showArchitectProfileSegmentInput(
            context,
            title: _tracing ? l.architectDecorativeLength : l.architectRadius,
            anchor: anchor,
            aim: aim,
            unit: unit,
            decimals: decimals,
            minimum: _tracing
                ? .0001
                : _customProfile
                ? .005
                : .02,
          );
    if (mounted &&
        point != null &&
        _points.lastOrNull == anchor &&
        _shape == shape &&
        widget.activeTool == tool) {
      _acceptPoint(point);
    }
  }

  Future<void> _promptStripDimensions() async {
    final l = context.l10n;
    final dimensions = await showArchitectProfileDimensions(
      context,
      title: l.architectDecorativeStrip,
      firstLabel: l.architectDecorativeWidth,
      secondLabel: l.architectDecorativeDepth,
      metres: widget.elementTool.decorativeStripDimensions,
      unit: _project.units,
      decimals: _project.distanceDecimals,
      minimum: .005,
      secondMinimum: widget.elevation ? .005 : .02,
    );
    if (mounted && dimensions != null && _strip) {
      setState(() {
        widget.elementTool.decorativeStripDimensions = dimensions;
        _invalidProfile = false;
      });
    }
  }

  String _hintText(AppLocalizations l) {
    if (_customProfile) {
      return switch (_shape) {
        ArchitectProfileShape.freeform => l.architectDecorativeHintProfile,
        ArchitectProfileShape.rectangle => l.architectMaskRectangleHint,
        ArchitectProfileShape.circle => l.architectDecorativeHintArc,
        ArchitectProfileShape.strip => l.architectDecorativeHintStrip,
      };
    }
    return switch (widget.activeTool) {
      ArchitectTool.decorativeFrame => l.architectDecorativeHintFrame,
      ArchitectTool.decorativeArc => l.architectDecorativeHintArc,
      ArchitectTool.decorativeVoid => l.architectDecorativeHintVoid,
      _ => l.architectDecorativeHintProfile,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;

    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: CustomPaint(
            painter: _DecorativeDraftPainter(
              activeTool: widget.activeTool,
              points: _points,
              cursorView: _cursorView,
              frameWidth: widget.activeTool == ArchitectTool.decorativeFrame
                  ? widget.elementTool.decorativeFrameWidth
                  : 0,
              tracing: _tracing,
              rectangular: _rectangular,
              stripWidth: _strip
                  ? widget.elementTool.decorativeStripDimensions.dx
                  : null,
              isSemiArch: _isSemiArch,
              toScreen: widget.toScreen,
              unit: _project.units,
              decimals: _project.distanceDecimals,
            ),
          ),
        ),
        ArchitectTransformPointInput(
          key: ValueKey((widget.activeTool, _shape, _presetId)),
          toModel: widget.toView,
          toScreen: widget.toScreen,
          snap: _resolveSnap,
          onAim: (result) => setState(() => _aim = result),
          onPick: (result) => _acceptPoint(result.point),
          onNavigate: (delta, factor, focal) =>
              widget.onNavigate?.call(delta, factor, focal),
          offsetGripLength: widget.handleLength,
          planTouchLift: true,
          draftAim: _aim,
          localizeSnap: (_) => null,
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
                      Tooltip(
                        message: _hintText(l),
                        child: const Icon(Icons.help_outline, size: 18),
                      ),
                      if (_customProfile)
                        ArchitectProfileShapeMenu(
                          key: const ValueKey('decorative-profile-shape'),
                          selected: _shape,
                          onSelected: (shape) {
                            if (_shape == shape) return;
                            setState(() {
                              widget.elementTool.decorativeProfileShape = shape;
                              _points.clear();
                              _aim = null;
                              _invalidProfile = false;
                            });
                          },
                        ),
                      if (_strip)
                        IconButton(
                          key: const ValueKey('decorative-strip-dimensions'),
                          tooltip: l.architectSheetDimensions,
                          onPressed: _promptStripDimensions,
                          icon: const Icon(Icons.tune),
                        ),
                      if (_invalidProfile)
                        Text(
                          _strip
                              ? l.architectDecorativeInvalidStrip
                              : l.architectDecorativeInvalidProfile,
                        ),
                      if (widget.activeTool == ArchitectTool.decorativeArc)
                        FilterChip(
                          visualDensity: VisualDensity.compact,
                          selected: _isSemiArch,
                          label: Text(l.architectToolDecorativeArc),
                          onSelected: (v) => setState(() => _isSemiArch = v),
                        ),
                      if (_points.isNotEmpty)
                        IconButton(
                          key: const ValueKey('decorative-draft-exact'),
                          tooltip: l.architectFenestrationExactDimension,
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.calculate_outlined, size: 16),
                          onPressed: _promptExactPoint,
                        ),
                      if (_points.isNotEmpty)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: l.commandIconUndo,
                          onPressed: () => setState(() {
                            _points.removeLast();
                            _invalidProfile = false;
                            _aim = null;
                          }),
                          icon: const AppIcon(AppIconId.undo, size: 18),
                        ),
                      if (_cursorView != null &&
                          _cursorView != _points.lastOrNull)
                        IconButton(
                          key: const ValueKey('decorative-draft-point'),
                          tooltip: l.architectDecorativePlacePoint,
                          onPressed: () => _acceptPoint(_cursorView!),
                          icon: const Icon(Icons.add_location_alt_outlined),
                        ),
                      ArchitectDraftActionButton(
                        tooltip: l.cancel,
                        onPressed: () => widget.onFinish(null),
                      ),
                      if (_canFinish)
                        ArchitectDraftActionButton(
                          buttonKey: const ValueKey('decorative-draft-finish'),
                          onPressed: _commitProfile,
                          confirm: true,
                          tooltip: l.architectDimensionFinish,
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
}

class _DecorativeDraftPainter extends CustomPainter {
  final ArchitectTool activeTool;
  final List<Offset> points;
  final Offset? cursorView;
  final double frameWidth;
  final bool tracing;
  final bool rectangular;
  final double? stripWidth;
  final bool isSemiArch;
  final Offset Function(Offset) toScreen;
  final ArchitectUnit unit;
  final int decimals;

  const _DecorativeDraftPainter({
    required this.activeTool,
    required this.points,
    required this.cursorView,
    required this.frameWidth,
    required this.tracing,
    required this.rectangular,
    required this.stripWidth,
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
    if (points.isNotEmpty) {
      if (tracing) {
        final previewPts = [
          ...points,
          if (cursorView != null && cursorView != points.last) cursorView!,
        ];
        final screenPts = previewPts.map(toScreen).toList();
        final width = stripWidth;
        if (width != null && previewPts.length >= 2) {
          final closed =
              previewPts.length >= 4 && previewPts.last == previewPts.first;
          final band = ArchitectProfileDraftGeometry.strip(
            closed ? points : previewPts,
            width,
            closed: closed,
          );
          if (band != null) {
            final path = ArchitectContour.path(
              band.outer.map(toScreen).toList(),
              [for (final hole in band.holes) hole.map(toScreen).toList()],
            );
            canvas.drawPath(path, fillPaint);
            canvas.drawPath(path, strokePaint);
          }
        } else if (screenPts.length >= 3) {
          final poly = Path()..addPolygon(screenPts, true);
          canvas.drawPath(poly, fillPaint);
        }
        for (var i = 0; i + 1 < screenPts.length; i++) {
          canvas.drawLine(screenPts[i], screenPts[i + 1], strokePaint);
        }
        // Closing dashed line preview
        if (width == null && screenPts.length >= 3) {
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
      } else if (rectangular && cursorView != null) {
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
      } else if (cursorView != null) {
        final center = points.first;
        final radius = (cursorView! - center).distance;
        final viewPts = ArchitectProfileDraftGeometry.circle(
          center,
          cursorView!,
          semicircle: isSemiArch,
        );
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
      textDirection: TextDirection.ltr,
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
