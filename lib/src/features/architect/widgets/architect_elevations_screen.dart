import 'package:kotoview/src/core/icons/app_icon.dart';
import '../rendering/architect_hatch_geometry.dart';
import '../models/architect_hatch_pattern.dart';
import 'architect_projection_drawing_menu.dart';
import '../rendering/architect_2d_painter.dart' show ArchitectTool;
import '../rendering/architect_vector_scene.dart';
import 'dart:math' as math;
import 'dart:ui' show ClipOp;
import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_elevation.dart';
import '../models/architect_project.dart';
import '../services/architect_building_elevation.dart';
import '../services/architect_command_controller.dart';
import 'architect_north_symbol_dialog.dart';
import 'architect_elevation_labels.dart';
import 'architect_view_plan.dart';
import 'architect_projection_editor.dart';
import 'architect_view_depth_dialog.dart';
import '../services/architect_view_placement.dart';
import '../services/architect_projection_loader.dart';
import 'architect_projection_status.dart';

enum _Placement { none, elevation, north }

/// Shares the workspace's history and autosave; orientations belong to the
/// project, not to individual storeys or to the 3D camera.
class ArchitectElevationsScreen extends StatefulWidget {
  final ArchitectCommandController controller;
  final String? initialSelectedId;
  final ValueChanged<String?>? onViewSelected;
  final ValueChanged<ArchitectTool>? onDraftRequested;
  final VoidCallback? onTerrainRequested;
  const ArchitectElevationsScreen({
    super.key,
    required this.controller,
    this.initialSelectedId,
    this.onViewSelected,
    this.onDraftRequested,
    this.onTerrainRequested,
  });
  @override
  State<ArchitectElevationsScreen> createState() => _ElevationsState();
}

class _ElevationsState extends State<ArchitectElevationsScreen> {
  String? _selectedId;
  String? get selectedId => _selectedId;
  set selectedId(String? value) {
    _selectedId = value;
    widget.onViewSelected?.call(value);
  }

  bool plan = true;
  _Placement placement = _Placement.none;
  Offset? first, second;
  String? editingId;
  final planTransform = TransformationController();
  final elevationTransform = TransformationController();
  late final ArchitectProjectionLoader<ArchitectBuildingElevation>
  _geometryLoader = ArchitectProjectionLoader<ArchitectBuildingElevation>(() {
    if (mounted) setState(() {});
  });
  ArchitectProject get project => widget.controller.project;
  ArchitectElevation? get selected =>
      project.elevations.where((e) => e.id == selectedId).firstOrNull;

  @override
  void initState() {
    super.initState();
    selectedId =
        project.elevations
            .where((e) => e.id == widget.initialSelectedId)
            .firstOrNull
            ?.id ??
        project.elevations.firstOrNull?.id;
    if (selectedId == null) placement = _Placement.elevation;
    widget.controller.addListener(changed);
  }

  void changed() {
    if (!mounted) return;
    setState(() {
      if (selected == null) selectedId = project.elevations.firstOrNull?.id;
      if (selectedId == null) plan = true;
    });
  }

  @override
  void dispose() {
    _geometryLoader.dispose();
    widget.controller.removeListener(changed);
    planTransform.dispose();
    elevationTransform.dispose();
    super.dispose();
  }

  void begin(_Placement mode, {bool edit = false}) => setState(() {
    placement = mode;
    editingId = edit ? selectedId : null;
    first = second = null;
    plan = true;
    planTransform.value = Matrix4.identity();
  });
  void cancel() => setState(() {
    placement = _Placement.none;
    first = second = null;
    editingId = null;
  });
  void update(ArchitectElevation value) {
    selectedId = value.id;
    widget.controller.commit(
      project.copyWith(
        elevations: [
          for (final e in project.elevations)
            if (e.id == value.id) value else e,
          if (!project.elevations.any((e) => e.id == value.id)) value,
        ],
      ),
    );
    elevationTransform.value = Matrix4.identity();
  }

  void planTap(Offset point, double scale) {
    if (placement == _Placement.none) {
      final north = project.northSymbol;
      if (north != null && (point - north.position).distance < 30 / scale) {
        rotateNorth();
        return;
      }
      ArchitectElevation? hit;
      var best = 24 / scale;
      for (final e in project.elevations) {
        final delta = point - e.start;
        final t = (delta.dx * e.axis.dx + delta.dy * e.axis.dy)
            .clamp(0.0, e.length)
            .toDouble();
        final distance = (point - e.start - e.axis * t).distance;
        if (distance < best) {
          best = distance;
          hit = e;
        }
      }
      if (hit != null) setState(() => selectedId = hit!.id);
      return;
    }
    if (first == null) {
      setState(() => first = point);
      return;
    }
    if ((point - first!).distance < .01) return;
    if (placement == _Placement.north) {
      final delta = point - first!;
      widget.controller.commit(
        project.copyWith(
          northSymbol: (project.northSymbol ?? ArchitectNorthSymbol(position: first!))
              .copyWith(position: first!, angle: math.atan2(delta.dx, -delta.dy)),
        ),
      );
      cancel();
      return;
    }
    if (second == null) {
      final end = point;
      if ((end - first!).distance >= .01) setState(() => second = end);
      return;
    }
    final view = ArchitectViewPlacement.resolve(first!, second!, point);
    if (view == null) return;
    final previous = project.elevations
        .where((e) => e.id == editingId)
        .firstOrNull;
    update(
      previous?.copyWith(
            start: first!,
            end: second!,
            steps: [
              for (final p in previous.steps)
                Offset(
                  p.dx * (second! - first!).distance / previous.length,
                  p.dy,
                ),
            ],
            viewSide: view.side,
            viewDepth: view.depth,
          ) ??
          ArchitectElevation(
            id: editingId ?? ArchitectElementId.next('facade'),
            start: first!,
            end: second!,
            viewSide: view.side,
            viewDepth: view.depth,
          ),
    );
    cancel();
    setState(() => plan = false);
  }

  Future<void> rotateNorth() async {
    final north = project.northSymbol;
    if (north == null) {
      begin(_Placement.north);
      return;
    }
    final result = await showArchitectNorthProperties(context, project);
    if (result != null && mounted && identical(project.northSymbol, north)) {
      widget.controller.commit(project.copyWith(northSymbol: result));
    }
  }

  Future<void> changeDepth() async {
    final value = selected;
    if (value == null) return;
    final result = await showArchitectViewDepth(
      context,
      project,
      value.viewDepth,
      minimumDepth:
          value.steps.fold(0.0, (double a, p) => math.max(a, p.dy)) + .01,
    );
    if (mounted && result != null) {
      update(
        value.copyWith(
          viewDepth: result.depth,
          clearViewDepth: result.depth == null,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, value = selected;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.architectFacades),
        actions: [
          if (value != null && widget.onDraftRequested != null)
            ArchitectProjectionDrawingMenu(
              onTerrain: widget.onTerrainRequested == null
                  ? null
                  : () {
                      widget.onTerrainRequested!();
                      Navigator.pop(context);
                    },
              onSelected: (tool) {
                widget.onDraftRequested!(tool);
                Navigator.pop(context);
              },
            ),
          IconButton(
            key: const ValueKey('architect-facade-new'),
            tooltip: l.architectFacadeNew,
            onPressed: () => begin(_Placement.elevation),
            icon: const AppIcon(AppIconId.add),
          ),
          IconButton(
            key: const ValueKey('architect-north'),
            tooltip: l.architectNorth,
            onPressed: rotateNorth,
            icon: const AppIcon(AppIconId.compass),
          ),
          IconButton(
            key: const ValueKey('architect-facade-undo'),
            tooltip: l.architectZoneUndoAction,
            onPressed: widget.controller.canUndo
                ? () {
                    cancel();
                    widget.controller.undo();
                  }
                : null,
            icon: const AppIcon(AppIconId.undo),
          ),
          PopupMenuButton<String>(
            onSelected: (action) {
              if (action == 'edit') begin(_Placement.elevation, edit: true);
              if (action == 'depth') changeDepth();
              if (action == 'flip' && value != null) {
                update(value.copyWith(viewSide: -value.viewSide));
              }
              if (action == 'north') begin(_Placement.north);
              if (action == 'redo') {
                cancel();
                widget.controller.redo();
              }
              if (action == 'delete' && value != null) {
                cancel();
                widget.controller.commit(
                  project.copyWith(
                    elevations: project.elevations
                        .where((e) => e.id != value.id)
                        .toList(),
                  ),
                );
              }
            },
            itemBuilder: (_) => [
              if (value != null) ...[
                PopupMenuItem(
                  value: 'depth',
                  child: AppMenuLabel(
                    icon: AppIconId.dimension,
                    child: Text(l.architectViewDepth),
                ),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: AppMenuLabel(
                    icon: AppIconId.edit,
                    child: Text(l.architectFacadeEdit),
                ),
                ),
                PopupMenuItem(
                  value: 'flip',
                  child: AppMenuLabel(
                    icon: AppIconId.flipHorizontal,
                    child: Text(l.architectFacadeReverse),
                ),
                ),
                PopupMenuItem(value: 'delete', child: AppMenuLabel(
                    icon: AppIconId.delete,
                    child: Text(l.delete),
                  ),
                ),
              ],
              PopupMenuItem(value: 'north', child: AppMenuLabel(
                  icon: AppIconId.compass,
                  child: Text(l.architectNorthPlace),
                ),
              ),
              PopupMenuItem(
                value: 'redo',
                enabled: widget.controller.canRedo,
                child: AppMenuLabel(
                  icon: AppIconId.redo,
                  child: Text(l.architectZoneRedoAction),
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: value?.id,
                      hint: Text(l.architectFacadeNew),
                      items: [
                        for (var i = 0; i < project.elevations.length; i++)
                          DropdownMenuItem(
                            value: project.elevations[i].id,
                            child: Text(
                              '${i + 1}. ${architectElevationLabel(l, project.elevations[i], project.northSymbol?.angle ?? 0)}',
                            ),
                          ),
                      ],
                      onChanged: (id) {
                        cancel();
                        setState(() {
                          selectedId = id;
                          plan = false;
                          elevationTransform.value = Matrix4.identity();
                        });
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: l.stairSectionReset,
                    onPressed: () {
                      planTransform.value = Matrix4.identity();
                      elevationTransform.value = Matrix4.identity();
                    },
                    icon: const AppIcon(AppIconId.fitView),
                  ),
                  TextButton(
                    key: const ValueKey('architect-facade-plan-toggle'),
                    onPressed: value == null || placement != _Placement.none
                        ? null
                        : () => setState(() => plan = !plan),
                    child: Text(
                      plan ? l.architectFacade : l.architectFacadePlan,
                    ),
                  ),
                ],
              ),
            ),
            if (placement != _Placement.none)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          placement == _Placement.north
                              ? (first == null
                                    ? l.architectNorthPositionHint
                                    : l.architectNorthDirectionHint)
                              : first == null
                              ? l.architectFacadeStartHint
                              : second == null
                              ? l.architectViewEndHint
                              : l.architectViewDirectionHint,
                        ),
                      ),
                      TextButton(onPressed: cancel, child: Text(l.cancel)),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (_, constraints) {
                  final size = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  if (plan) {
                    final bounds = ArchitectViewPlan.bounds(project);
                    final scale =
                        math.min(
                          size.width / bounds.width,
                          size.height / bounds.height,
                        ) *
                        .85;
                    return ArchitectViewPlan(
                      project: project,
                      surfaceKey: 'architect-facade-plan',
                      transform: planTransform,
                      first: first,
                      second: second,
                      placing: placement != _Placement.none,
                      north: placement == _Placement.north,
                      selectedElevation: selectedId,
                      onPoint: (point) => planTap(
                        point,
                        scale * planTransform.value.getMaxScaleOnAxis(),
                      ),
                    );
                  }
                  if (value == null) {
                    return Center(child: Text(l.architectFacadeStartHint));
                  }
                  final source = project;
                  _geometryLoader.ensure(
                    source,
                    value.id,
                    () => ArchitectBuildingElevation.buildAsync(source, value),
                  );
                  Widget status() => ArchitectProjectionStatus(
                    failed: _geometryLoader.failed,
                    onRetry: () => setState(_geometryLoader.invalidate),
                  );
                  final geometry = _geometryLoader.data;
                  if (geometry == null) return status();
                  final bounds = geometry.bounds.inflate(.6);
                  final scale =
                      math.min(
                        size.width / bounds.width,
                        size.height / bounds.height,
                      ) *
                      .9;
                  final viewKey = 'elevation:${value.id}';
                  final drawing = ColoredBox(
                    color: Colors.white,
                    child: geometry.faces.isEmpty && geometry.terrain.isEmpty
                        ? Center(
                            child: Text(
                              l.architectFacadeEmpty,
                              style: const TextStyle(color: Colors.black87),
                            ),
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              InteractiveViewer(
                                transformationController: elevationTransform,
                                minScale: .25,
                                maxScale: 20,
                                child: CustomPaint(
                                  key: const ValueKey(
                                    'architect-facade-drawing',
                                  ),
                                  size: size,
                                  painter: ArchitectFacadePainter(
                                    geometry,
                                    bounds.center,
                                    scale,
                                    textScope: ArchitectTextScope(
                                      project.document,
                                      viewKey,
                                      project.document.annotationScaleFor(
                                        viewKey,
                                        project.dimensionScale.denominator,
                                      ),
                                      scale,
                                    ),
                                    fontFamily: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium?.fontFamily,
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: AnimatedBuilder(
                                  animation: elevationTransform,
                                  builder: (_, _) => ArchitectProjectionEditor(
                                    key: ValueKey(
                                      'elevation-editor:${value.id}',
                                    ),
                                    controller: widget.controller,
                                    paths: geometry.elementPaths,
                                    origin: value.centre,
                                    right: value.right,
                                    elevation: true,
                                    scale:
                                        scale *
                                        elevationTransform.value
                                            .getMaxScaleOnAxis(),
                                    toView: (p) {
                                      final local = elevationTransform.toScene(
                                        p,
                                      );
                                      return bounds.center +
                                          Offset(
                                            (local.dx - size.width / 2) / scale,
                                            -(local.dy - size.height / 2) /
                                                scale,
                                          );
                                    },
                                    toScreen: (p) => MatrixUtils.transformPoint(
                                      elevationTransform.value,
                                      size.center(Offset.zero) +
                                          Offset(
                                            (p.dx - bounds.center.dx) * scale,
                                            -(p.dy - bounds.center.dy) * scale,
                                          ),
                                    ),
                                    onNavigate: (delta, factor, focal) =>
                                        navigateArchitectProjection(
                                          elevationTransform,
                                          delta,
                                          factor,
                                          focal,
                                        ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  );
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: _geometryLoader.loading,
                          child: drawing,
                        ),
                      ),
                      if (_geometryLoader.loading || _geometryLoader.failed)
                        Positioned.fill(child: status()),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ArchitectFacadePainter extends CustomPainter {
  final ArchitectBuildingElevation geometry;
  final Offset centre;
  final double scale;
  final Color fill, stroke;
  final String? fontFamily;
  final ArchitectTextScope? textScope;
  ArchitectFacadePainter(
    this.geometry,
    this.centre,
    this.scale, {
    this.fill = const Color(0xfffafafa),
    this.stroke = const Color(0xff222222),
    this.fontFamily,
    this.textScope,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final scope = textScope;
    if (scope == null) {
      _paint(canvas, size);
    } else {
      scope.run(() => _paint(canvas, size));
    }
  }

  void _paint(Canvas canvas, Size size) {
    final matrix = Matrix4.identity()
      ..setEntry(0, 0, scale)
      ..setEntry(1, 1, -scale)
      ..setEntry(0, 3, size.width / 2 - centre.dx * scale)
      ..setEntry(1, 3, size.height / 2 + centre.dy * scale);
    canvas.clipRect(Offset.zero & size);
    // All fills precede all strokes, so shared depth boundaries remain crisp.
    for (final face in geometry.faces) {
      architectDrawingSources(
        canvas,
        geometry.elementPaths.entries
            .where((e) => e.value.getBounds().overlaps(face.getBounds()))
            .map((e) => e.key),
        'elevationFace',
      );
      // Visibility has already removed hidden faces; keep the paper transparent.
    }
    for (final face in geometry.faces) {
      canvas.drawPath(
        face.transform(matrix.storage),
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..strokeJoin = StrokeJoin.round,
      );
    }
    final symbolPaint = Paint()
      ..color = stroke.withValues(alpha: .8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9;
    for (final operation in geometry.operations) {
      canvas.save();
      canvas.clipPath(operation.clip.transform(matrix.storage));
      architectDrawStyledPath(
        canvas,
        operation.lines.transform(matrix.storage),
        symbolPaint,
        lineType: 'HIDDEN',
        dashPattern: const [4.0, 3.0],
      );
      canvas.restore();
    }
    if (geometry.terrain.length >= 2) {
      final ground = geometry.terrain;
      final band = Path()
        ..addPolygon([
          ...ground,
          for (final p in ground.reversed) p - const Offset(0, .35),
        ], true);
      final screenBand = band.transform(matrix.storage);
      canvas.save();
      canvas.clipPath(screenBand);
      canvas.drawPath(
        ArchitectHatchGeometry.path(
          boundary: screenBand,
          pattern: ArchitectHatchPattern.presets.firstWhere(
            (p) => p.id == 'earth',
          ),
          unitsPerMm: ArchitectTextScope.current == null
              ? 3
              : ArchitectTextScope.current!.denominator / 1000 * scale,
        ),
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = .65,
      );
      canvas.restore();
      canvas.drawPath(
        (Path()..addPolygon(ground, false)).transform(matrix.storage),
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    }
    final existingSegments = geometry.existingTerrainSegments.isNotEmpty
        ? geometry.existingTerrainSegments
        : (geometry.existingTerrain.length >= 2
              ? [geometry.existingTerrain]
              : const <List<Offset>>[]);
    if (existingSegments.isNotEmpty) {
      final dashPaint = Paint()
        ..color = stroke.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05;
      for (final seg in existingSegments) {
        if (seg.length < 2) continue;
        final exPath = (Path()..addPolygon(seg, false))
            .transform(matrix.storage);
        architectDrawStyledPath(
          canvas,
          exPath,
          dashPaint,
          lineType: 'DASHED',
          dashPattern: const [8.0, 5.0],
        );
      }
    }
    final symbols = <({String id, Offset start, Offset end, Path roof, Rect label, ArchitectTextPainter text})>[];
    Offset screen(Offset p) => MatrixUtils.transformPoint(matrix, p);
    String format(double value) => (value - value.round()).abs() < .05
        ? value.round().toString()
        : value.toStringAsFixed(1);
    for (final slope in geometry.slopes) {
      final roof = geometry.elementPaths[slope.id];
      if (roof == null || !roof.contains((slope.start + slope.end) / 2)) {
        continue;
      }
      final a = screen(slope.start), b = screen(slope.end);
      if ((b - a).distance < 8) continue;
      final text = ArchitectTextPainter(
        elementId: 'slope',
        role: ArchitectAnnotationRole.dimension,
        modelScale: 1 / scale,
        text: TextSpan(
          text: '${format(slope.percent)}%\n${format(slope.degrees)}°',
          style: TextStyle(color: stroke, fontSize: 12, fontFamily: fontFamily),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      var box = Rect.fromCenter(
        center: (a + b) / 2,
        width: text.width + 6,
        height: text.height + 4,
      );
      final delta = b - a;
      if (delta.distance < box.size.longestSide + 16) {
        box = box.shift(delta.dx.abs() > delta.dy.abs()
            ? Offset(0, -box.height / 2 - 7 - delta.dy.abs() / 2)
            : Offset(box.width / 2 + 7 + delta.dx.abs() / 2, 0));
      }
      bool overlaps(Rect label) => symbols.any((s) => s.label.overlaps(label));
      if (overlaps(box)) {
        final clearance = box.height + 2;
        final alternative = [
          box.shift(Offset(0, -clearance)),
          box.shift(Offset(0, clearance)),
        ].where((label) => !overlaps(label)).firstOrNull;
        if (alternative == null) continue;
        box = alternative;
      }
      symbols.add((
        id: slope.id,
        start: a,
        end: b,
        roof: roof.transform(matrix.storage),
        label: box,
        text: text,
      ));
    }
    for (final symbol in symbols) {
      final a = symbol.start, b = symbol.end;
      final length = (b - a).distance;
      final u = (b - a) / length;
      final head = math.min(7.0, length * .35);
      final base = b - u * head;
      final normal = Offset(-u.dy, u.dx) * (head * 3 / 7);
      canvas.save();
      architectDrawingSources(canvas, {symbol.id}, 'roofSlope');
      canvas.clipPath(symbol.roof);
      final bounds = Rect.fromPoints(a, b).inflate(head);
      for (final other in symbols) {
        if (bounds.overlaps(other.label)) {
          canvas.clipRect(other.label, clipOp: ClipOp.difference);
        }
      }
      canvas.drawLine(a, b, symbolPaint);
      canvas.drawPath(
        Path()
          ..moveTo((base + normal).dx, (base + normal).dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo((base - normal).dx, (base - normal).dy),
        symbolPaint,
      );
      canvas.restore();
    }
    for (final symbol in symbols) {
      architectDrawingSources(canvas, {symbol.id}, 'roofSlope');
      symbol.text.paint(canvas, symbol.label.topLeft + const Offset(3, 2));
    }
  }

  @override
  bool shouldRepaint(covariant ArchitectFacadePainter oldDelegate) =>
      textScope != oldDelegate.textScope ||
      fill != oldDelegate.fill ||
      stroke != oldDelegate.stroke ||
      fontFamily != oldDelegate.fontFamily ||
      geometry != oldDelegate.geometry ||
      centre != oldDelegate.centre ||
      scale != oldDelegate.scale;
}
