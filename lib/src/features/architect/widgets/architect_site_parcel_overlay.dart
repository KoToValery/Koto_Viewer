import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/geometry/bim_polygon_geometry.dart';
import '../../bim_editing/interaction/bim_overlay_keyboard_actions.dart';
import '../../bim_editing/interaction/bim_pointer_interaction.dart';
import '../../bim_editing/properties/bim_numeric_rule.dart';
import '../../bim_editing/widgets/bim_numeric_keypad.dart';
import '../models/architect_project.dart';
import '../rendering/architect_snap_helper.dart';
import '../services/architect_site_underlay_pick.dart';
import 'architect_canvas_hint.dart';
import 'architect_draft_action_button.dart';
import 'architect_transform_point_input.dart';

class ArchitectSiteParcelOverlay extends StatefulWidget {
  final ArchitectProject project;
  final bool editingSetbacks;
  final double scale;
  final Offset Function(Offset) toModel, toScreen;
  final ArchitectTransformSnap snap;
  final List<ArchitectSiteBoundarySide> Function(Offset, bool)? pickSides;
  final ArchitectSiteParcel? Function(ArchitectSiteBoundarySide)? traceContour;
  final void Function(Offset, double, Offset) onNavigate;
  final ValueChanged<ArchitectSiteParcel> onCommit;
  final ValueChanged<List<ArchitectSiteSegment>?> onSetbackPreview;
  final VoidCallback onCancel;
  final BimOverlayKeyboardActions? keyboardActions;

  const ArchitectSiteParcelOverlay({
    super.key,
    required this.project,
    required this.editingSetbacks,
    required this.scale,
    required this.toModel,
    required this.toScreen,
    required this.snap,
    required this.onNavigate,
    required this.onCommit,
    required this.onSetbackPreview,
    required this.onCancel,
    this.pickSides,
    this.traceContour,
    this.keyboardActions,
  });

  @override
  State<ArchitectSiteParcelOverlay> createState() => _ParcelOverlayState();
}

class _ParcelOverlayState extends State<ArchitectSiteParcelOverlay> {
  late final List<Offset> _vertices = [
    ...?widget.project.activeStorey.siteParcel?.vertices,
  ];
  ArchitectSiteParcel? get _parcel => widget.project.activeStorey.siteParcel;
  Offset? _aim;
  int? _vertex, _side;
  bool _dialogOpen = false, _invalid = false;
  bool _manual = false;
  final _segmentKeyboardActions = BimOverlayKeyboardActions();

  bool get _usesSegmentMode =>
      !widget.editingSetbacks &&
      _parcel == null &&
      widget.pickSides != null &&
      !_manual;

  void _attachKeyboardActions() {
    widget.keyboardActions?.attach(
      this,
      onConfirm: () {
        if (_dialogOpen) return false;
        if (_usesSegmentMode) return _segmentKeyboardActions.confirm();
        if (!widget.editingSetbacks && _vertices.length >= 3 && _vertex == null) {
          _finish();
          return true;
        }
        return false;
      },
      onCancel: () {
        if (_dialogOpen) return false;
        if (_usesSegmentMode) return _segmentKeyboardActions.cancel();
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
  void didUpdateWidget(covariant ArchitectSiteParcelOverlay oldWidget) {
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

  double _tolerance(bool touch) => (touch ? 12 : 8) / widget.scale;

  ArchitectSnapResult _resolve(Offset raw, bool touch) {
    final tolerance = _tolerance(touch);
    if (widget.editingSetbacks) {
      final hit = BimLineGeometry.insertion(_vertices, raw, closed: true);
      _side = hit != null && hit.distance <= tolerance ? hit.edge : null;
      return ArchitectSnapResult(
        point: _side == null ? raw : hit!.point,
        isSnapped: _side != null,
      );
    }
    if (_parcel != null && _vertex == null) {
      final nearest = _nearestVertex(raw, tolerance);
      return ArchitectSnapResult(
        point: nearest == null ? raw : _vertices[nearest],
        isSnapped: nearest != null,
      );
    }
    if (_parcel == null &&
        _vertices.length >= 3 &&
        (_vertices.first - raw).distance <= tolerance) {
      return ArchitectSnapResult(point: _vertices.first, isSnapped: true);
    }
    return widget.snap(raw, touch);
  }

  int? _nearestVertex(Offset raw, double tolerance) {
    int? nearest;
    for (var i = 0; i < _vertices.length; i++) {
      final distance = (raw - _vertices[i]).distance;
      if (distance > tolerance) continue;
      nearest = i;
      tolerance = distance;
    }
    return nearest;
  }

  void _finish() {
    final parcel =
        _parcel?.withVertices(_vertices) ?? ArchitectSiteParcel(_vertices);
    if (!BimPolygonGeometry.valid(_vertices) ||
        (parcel.setbacks.isNotEmpty &&
            (parcel.trimmedSetbacks.isEmpty ||
                parcel.setbacks.entries.any(
                  (e) => parcel.setbackSegments(e.key, e.value).isEmpty,
                )))) {
      setState(() => _invalid = true);
      return;
    }
    widget.onCommit(parcel);
  }

  void _pick(Offset point) {
    if (widget.editingSetbacks) {
      if (_side != null && !_dialogOpen) _editSetback(_side!);
      return;
    }
    if (_parcel == null && _vertices.length >= 3 && point == _vertices.first) {
      _finish();
      return;
    }
    setState(() {
      _invalid = false;
      if (_parcel == null) {
        if (!_vertices.contains(point)) _vertices.add(point);
      } else if (_vertex != null) {
        _vertices[_vertex!] = point;
        _vertex = null;
      } else {
        _vertex = _nearestVertex(point, 1e-8);
      }
    });
  }

  Future<void> _editSetback(int index) async {
    final parcel = _parcel!;
    final l = context.l10n;
    final unit = widget.project.units;
    final current = parcel.boundarySetback(index);
    final hasSetback = parcel.hasBoundarySetback(index);
    final rule = BimNumericRule(unitToModel: unit.scaleToMeters);
    var input = current == null
        ? ''
        : (current / unit.scaleToMeters).toStringAsFixed(4);
    var starting = current != null;
    var valid = current != null && parcel.hasTrimmedBoundarySetback(index);
    setState(() => _dialogOpen = true);
    final result = await showDialog<double>(
      context: context,
      barrierColor: Colors.black26,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) {
          final distance = starting ? current : rule.parse(input);
          void handleKey(String key) {
            refresh(() {
              input = BimNumericKeypad.edit(
                starting && key != '⌫' ? '' : input,
                key,
                decimals: 4,
              );
              starting = false;
              final value = rule.parse(input);
              final candidate = parcel.withBoundarySetback(
                index,
                value,
              );
              valid =
                  value != null &&
                  candidate.hasTrimmedBoundarySetback(index);
              widget.onSetbackPreview(
                valid ? candidate.trimmedSetbacks : null,
              );
            });
          }

          return Focus(
            autofocus: true,
            onKeyEvent: (_, event) {
              if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
                return KeyEventResult.ignored;
              }
              if (BimNumericKeypad.isCancelKey(event.logicalKey)) {
                Navigator.pop(dialogContext);
                return KeyEventResult.handled;
              }
              if (BimNumericKeypad.isConfirmKey(event.logicalKey)) {
                final currentDistance = starting ? current : rule.parse(input);
                if (valid && currentDistance != null) {
                  Navigator.pop(dialogContext, currentDistance);
                }
                return KeyEventResult.handled;
              }
              if (BimNumericKeypad.isClearKey(event.logicalKey)) {
                refresh(() {
                  input = '';
                  starting = false;
                  valid = false;
                  widget.onSetbackPreview(null);
                });
                return KeyEventResult.handled;
              }
              final mapped = BimNumericKeypad.keyFromEvent(event, decimals: 4);
              if (mapped == null) return KeyEventResult.ignored;
              handleKey(mapped);
              return KeyEventResult.handled;
            },
            child: AlertDialog(
              alignment: Alignment.bottomCenter,
              constraints: const BoxConstraints(maxWidth: 320),
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              title: Text(l.architectSiteSetback),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: l.bimOffsetDistance,
                        suffixText: unit.symbol,
                        errorText: input.isNotEmpty && !valid
                            ? l.architectSiteInvalidSetback
                            : null,
                      ),
                      child: Text(
                        input.isEmpty ? ' ' : input,
                        key: const ValueKey('architect-site-setback-distance'),
                      ),
                    ),
                    BimNumericKeypad(
                      keyPrefix: 'architect-site-setback-key',
                      decimals: 4,
                      onKey: handleKey,
                    ),
                  ],
                ),
              ),
              actions: [
                if (hasSetback)
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, 0.0),
                    child: Text(l.delete),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l.cancel),
                ),
                FilledButton(
                  onPressed: valid
                      ? () => Navigator.pop(dialogContext, distance)
                      : null,
                  child: Text(l.applyAction),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (!mounted) return;
    widget.onSetbackPreview(null);
    setState(() {
      _dialogOpen = false;
      _side = null;
    });
    if (result != null && identical(parcel, _parcel)) {
      widget.onCommit(
        parcel.withBoundarySetback(index, result == 0 ? null : result),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pickSides = widget.pickSides;
    if (!widget.editingSetbacks && _parcel == null && pickSides != null) {
      return IndexedStack(
        index: _manual ? 1 : 0,
        sizing: StackFit.expand,
        children: [
          _ParcelSegmentOverlay(
            toModel: widget.toModel,
            toScreen: widget.toScreen,
            pickSides: pickSides,
            traceContour: widget.traceContour,
            onNavigate: widget.onNavigate,
            onCommit: widget.onCommit,
            onCancel: widget.onCancel,
            onManual: () => setState(() => _manual = true),
            keyboardActions: _segmentKeyboardActions,
          ),
          _pointOverlay(
            onAutomatic: () => setState(() {
              _manual = false;
              _aim = null;
            }),
          ),
        ],
      );
    }
    return _pointOverlay();
  }

  Widget _pointOverlay({VoidCallback? onAutomatic}) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final editing = _parcel != null;
    final draft = List<Offset>.of(_vertices);
    if (!widget.editingSetbacks && _aim != null) {
      if (_vertex != null) {
        draft[_vertex!] = _aim!;
      } else if (!editing && draft.isNotEmpty && draft.last != _aim) {
        draft.add(_aim!);
      }
    }
    final parcel = _parcel;
    final edges = _side == null ? null : parcel?.boundarySideEdges(_side!);
    final side = edges == null
        ? null
        : [
            widget.toScreen(parcel!.side(edges.first).$1),
            for (final edge in edges) widget.toScreen(parcel.side(edge).$2),
          ];
    final hint = _invalid
        ? l.architectSiteParcelInvalid
        : widget.editingSetbacks
        ? l.architectSitePickBoundary
        : !editing
        ? l.architectSiteParcelTrace
        : _vertex == null
        ? l.architectSiteParcelEdit
        : l.architectSiteParcelMoveVertex;
    final anchor = widget.editingSetbacks ? null : _vertices.lastOrNull;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _ParcelPreview(
                widget.editingSetbacks
                    ? []
                    : draft.map(widget.toScreen).toList(),
                editing,
                side,
                _invalid ? colors.error : colors.primary,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: ArchitectTransformPointInput(
            key: const ValueKey('architect-site-parcel-input'),
            toModel: widget.toModel,
            toScreen: widget.toScreen,
            snap: _resolve,
            localizeSnap: (_) => null,
            onAim: (snap) => setState(() => _aim = snap.point),
            onPick: (snap) => _pick(snap.point),
            onNavigate: widget.onNavigate,
            pickingEnabled: !_dialogOpen,
            singlePointerPan: true,
          ),
        ),
        _ParcelToolbar(
          help: !editing && widget.pickSides == null
              ? l.architectSiteParcelCalibrationHint
              : hint,
          error: _invalid ? hint : null,
          mode: onAutomatic == null
              ? null
              : TextButton(
                  key: const ValueKey('architect-site-parcel-automatic'),
                  onPressed: onAutomatic,
                  child: Text(l.architectSiteParcelSideMode),
                ),
          onUndo: !editing && _vertices.isNotEmpty
              ? () => setState(() {
                  _vertices.removeLast();
                  _aim = null;
                  _invalid = false;
                })
              : null,
        ),
        _ParcelDraftControls(
          anchor: anchor == null ? null : widget.toScreen(anchor),
          onCancel: widget.onCancel,
          onConfirm:
              !widget.editingSetbacks &&
                  _vertices.length >= 3 &&
                  _vertex == null
              ? _finish
              : null,
          confirmKey: const ValueKey('architect-site-parcel-apply'),
          confirmTooltip: editing ? l.applyAction : l.architectSiteParcelClose,
        ),
      ],
    );
  }
}

class _ParcelSegmentOverlay extends StatefulWidget {
  final Offset Function(Offset) toModel, toScreen;
  final List<ArchitectSiteBoundarySide> Function(Offset, bool) pickSides;
  final ArchitectSiteParcel? Function(ArchitectSiteBoundarySide)? traceContour;
  final void Function(Offset, double, Offset) onNavigate;
  final ValueChanged<ArchitectSiteParcel> onCommit;
  final VoidCallback onCancel, onManual;
  final BimOverlayKeyboardActions? keyboardActions;

  const _ParcelSegmentOverlay({
    required this.toModel,
    required this.toScreen,
    required this.pickSides,
    required this.traceContour,
    required this.onNavigate,
    required this.onCommit,
    required this.onCancel,
    required this.onManual,
    this.keyboardActions,
  });

  @override
  State<_ParcelSegmentOverlay> createState() => _ParcelSegmentOverlayState();
}

typedef _ParcelDraft = ({
  List<Offset> vertices,
  Set<int> arcInteriorVertices,
  bool closed,
});

class _ParcelSegmentOverlayState extends State<_ParcelSegmentOverlay> {
  final _history = <_ParcelDraft>[
    (vertices: const [], arcInteriorVertices: const {}, closed: false),
  ];
  ArchitectSiteBoundarySide? _candidate;
  _ParcelDraft? _next;
  Offset _aim = Offset.zero;
  bool _reviewing = false, _lifted = false, _incompatible = false;

  void _attachKeyboardActions() {
    widget.keyboardActions?.attach(
      this,
      onConfirm: () {
        if (!_reviewing) return false;
        _accept();
        return true;
      },
      onCancel: () {
        if (_reviewing) {
          setState(_clearReview);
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
  void didUpdateWidget(covariant _ParcelSegmentOverlay oldWidget) {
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

  List<Offset> get _vertices => _history.last.vertices;

  ArchitectSnapResult get _snap => ArchitectSnapResult(
    point: _candidate?.snapPoint ?? _aim,
    isSnapped: _candidate != null,
  );

  ArchitectSnapResult _resolve(Offset raw, bool touch) {
    _aim = raw;
    _incompatible = false;
    final choices = widget.pickSides(raw, touch);
    _candidate = choices.firstOrNull;
    _next = null;
    for (final side in choices) {
      final next = _including(side.points);
      if (next != null) {
        _candidate = side;
        _next = next;
        break;
      }
    }
    return _snap;
  }

  void _review({required bool lifted}) {
    final candidate = _candidate;
    final contour = _vertices.isEmpty && candidate != null
        ? widget.traceContour?.call(candidate)
        : null;
    setState(() {
      if (contour != null && candidate != null) {
        _next = (
          vertices: contour.vertices,
          arcInteriorVertices: contour.arcInteriorVertices,
          closed: true,
        );
        _candidate = ArchitectSiteBoundarySide([
          ...contour.vertices,
          contour.vertices.first,
        ], candidate.snapPoint);
      }
      _reviewing = _next != null;
      _incompatible = _candidate != null && !_reviewing;
      _lifted = lifted;
    });
  }

  void _clearReview() {
    _reviewing = false;
    _candidate = null;
    _next = null;
    _lifted = false;
    _incompatible = false;
  }

  _ParcelDraft? _including(List<Offset> side) {
    if (_vertices.isEmpty) {
      final closed = ArchitectSiteUnderlayPick.sameEndpoint(
        side.first,
        side.last,
      );
      final vertices = closed ? side.sublist(0, side.length - 1) : side;
      if (closed && !BimPolygonGeometry.valid(vertices)) return null;
      return (
        vertices: vertices,
        arcInteriorVertices: {for (var i = 1; i < side.length - 1; i++) i},
        closed: closed,
      );
    }

    return _join(_vertices, side, prepend: false) ??
        _join(_vertices, side, prepend: true);
  }

  _ParcelDraft? _join(
    List<Offset> vertices,
    List<Offset> side, {
    required bool prepend,
  }) {
    final end = prepend ? vertices.first : vertices.last;
    final start = prepend ? vertices.last : vertices.first;
    final fromFirst = (side.first - end).distanceSquared;
    final fromLast = (side.last - end).distanceSquared;
    if (!ArchitectSiteUnderlayPick.sameEndpoint(side.first, end) &&
        !ArchitectSiteUnderlayPick.sameEndpoint(side.last, end)) {
      return null;
    }

    final extension = (fromFirst <= fromLast ? side : side.reversed)
        .skip(1)
        .toList();
    final closed = ArchitectSiteUnderlayPick.sameEndpoint(
      extension.last,
      start,
    );
    if (closed) extension.removeLast();
    final next = prepend
        ? [...extension.reversed, ...vertices]
        : [...vertices, ...extension];
    if (closed && !BimPolygonGeometry.valid(next)) return null;
    if (next.length > 2048) return null;

    final adjacentSide = prepend ? 0 : vertices.length - 2;
    final neighbor = prepend ? vertices[1] : vertices[adjacentSide];
    final incoming = end - neighbor;
    final outgoing = (extension.firstOrNull ?? start) - end;
    if (outgoing.distance < BimPolygonGeometry.epsilon ||
        (BimLineGeometry.dot(incoming, outgoing) < 0 &&
            BimLineGeometry.cross(incoming, outgoing).abs() <=
                BimPolygonGeometry.epsilon * incoming.distance)) {
      return null;
    }

    if (!closed) {
      var previous = end;
      for (final point in extension) {
        if ((point - previous).distance < BimPolygonGeometry.epsilon) {
          return null;
        }
        for (var i = 0; i < vertices.length - 1; i++) {
          if (previous == end && i == adjacentSide) continue;
          if (BimPolygonGeometry.segmentsIntersect(
            vertices[i],
            vertices[i + 1],
            previous,
            point,
          )) {
            return null;
          }
        }
        previous = point;
      }
    }
    final shift = prepend ? extension.length : 0;
    // The points between the original CAD endpoints belong to a single arc.
    final firstInterior = prepend ? (closed ? 0 : 1) : vertices.length;
    final lastInterior = firstInterior + side.length - 2;
    final interiors = {
      for (final i in _history.last.arcInteriorVertices) i + shift,
      for (var i = firstInterior; i < lastInterior; i++) i,
    };
    return (
      vertices: next,
      arcInteriorVertices: closed
          ? ArchitectSiteUnderlayPick.groupedInteriorVertices(next, interiors)
          : interiors,
      closed: closed,
    );
  }

  void _accept() {
    final next = _next;
    if (!_reviewing || next == null) return;
    setState(() {
      if (!next.closed) _history.add(next);
      _clearReview();
    });
    if (next.closed) {
      widget.onCommit(
        ArchitectSiteParcel(
          next.vertices,
          arcInteriorVertices: next.arcInteriorVertices,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final candidate = _candidate;
    final hint = _incompatible
        ? l.architectSiteParcelSideDoesNotFit
        : _vertices.isEmpty
        ? l.architectSitePickBoundary
        : l.architectSiteParcelConnectSide;

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _ParcelPreview(
                _vertices.map(widget.toScreen).toList(),
                false,
                candidate?.points.map(widget.toScreen).toList(),
                colors.primary,
                highlightSide: true,
              ),
              key: const ValueKey('architect-site-parcel-segment-preview'),
            ),
          ),
        ),
        Positioned.fill(
          child: ArchitectTransformPointInput(
            key: const ValueKey('architect-site-parcel-input'),
            toModel: widget.toModel,
            toScreen: widget.toScreen,
            snap: _resolve,
            localizeSnap: (_) => null,
            onAim: (_) => setState(() {}),
            onPick: (_) => _review(lifted: false),
            onHeldPick: (_) => _review(lifted: true),
            onNavigate: widget.onNavigate,
            pickingEnabled: !_reviewing,
            singlePointerPan: true,
          ),
        ),
        if (_reviewing)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                key: const ValueKey('architect-site-parcel-review-marker'),
                painter: ArchitectTransformSnapPainter(
                  result: _snap,
                  toScreen: widget.toScreen,
                  touch: _lifted
                      ? widget.toScreen(_aim) +
                            const Offset(
                              0,
                              BimPointerInteraction.touchClearancePx,
                            )
                      : null,
                ),
              ),
            ),
          ),
        if (!_reviewing)
          _ParcelToolbar(
            help: hint,
            error: _incompatible ? hint : null,
            mode: TextButton(
              key: const ValueKey('architect-site-parcel-manual'),
              onPressed: widget.onManual,
              child: Text(l.architectSiteParcelPointMode),
            ),
            onUndo: _vertices.isEmpty
                ? null
                : () => setState(() {
                    _history.removeLast();
                    _clearReview();
                  }),
          ),
        _ParcelDraftControls(
          anchor: _reviewing
              ? widget.toScreen(_snap.point)
              : _vertices.isEmpty
              ? null
              : widget.toScreen(_vertices.last),
          cancelKey: _reviewing
              ? const ValueKey('architect-site-parcel-reject-side')
              : null,
          cancelTooltip: _reviewing ? l.architectSiteParcelRejectSide : null,
          onCancel: _reviewing ? () => setState(_clearReview) : widget.onCancel,
          onConfirm: _reviewing ? _accept : null,
          confirmKey: const ValueKey('architect-site-parcel-accept-side'),
          confirmTooltip: _next?.closed == true
              ? l.architectSiteParcelClose
              : l.architectSiteParcelConfirmSide,
        ),
      ],
    );
  }
}

class _ParcelDraftControls extends StatelessWidget {
  final Offset? anchor;
  final Key? cancelKey, confirmKey;
  final String? cancelTooltip;
  final String confirmTooltip;
  final VoidCallback onCancel;
  final VoidCallback? onConfirm;

  const _ParcelDraftControls({
    required this.anchor,
    required this.onCancel,
    required this.confirmTooltip,
    this.cancelKey,
    this.confirmKey,
    this.cancelTooltip,
    this.onConfirm,
  });

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = onConfirm == null ? 40.0 : 84.0;
        final point = anchor ?? const Offset(7, 100);
        final topLimit = math.max(4.0, constraints.maxHeight - 40);
        return Stack(
          children: [
            Positioned(
              left: (point.dx + 1).clamp(
                4.0,
                math.max(4.0, constraints.maxWidth - width - 4),
              ),
              top: (point.dy - 48).clamp(math.min(52.0, topLimit), topLimit),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ArchitectDraftActionButton(
                    buttonKey:
                        cancelKey ??
                        const ValueKey('architect-site-parcel-cancel'),
                    tooltip: cancelTooltip ?? context.l10n.cancel,
                    onPressed: onCancel,
                  ),
                  if (onConfirm case final confirm?) ...[
                    const SizedBox(width: 4),
                    ArchitectDraftActionButton(
                      buttonKey: confirmKey,
                      tooltip: confirmTooltip,
                      onPressed: confirm,
                      confirm: true,
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _ParcelToolbar extends StatelessWidget {
  final String help;
  final String? error;
  final Widget? mode;
  final VoidCallback? onUndo;

  const _ParcelToolbar({
    required this.help,
    this.error,
    this.mode,
    this.onUndo,
  });

  @override
  Widget build(BuildContext context) => Positioned(
    top: 8,
    left: 8,
    right: 8,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: help,
                triggerMode: TooltipTriggerMode.tap,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.help_outline, size: 18),
                ),
              ),
              ?mode,
              if (onUndo != null)
                IconButton(
                  tooltip: context.l10n.undoPoint,
                  onPressed: onUndo,
                  icon: const AppIcon(AppIconId.undo),
                ),
            ],
          ),
        ),
        if (error case final message?)
          IgnorePointer(child: ArchitectCanvasHint(message: message)),
      ],
    ),
  );
}

class _ParcelPreview extends CustomPainter {
  final List<Offset> points;
  final bool closed;
  final List<Offset>? side;
  final Color color;
  final bool highlightSide;

  _ParcelPreview(
    this.points,
    this.closed,
    this.side,
    this.color, {
    this.highlightSide = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final ink = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    if (points.length > 1) {
      canvas.drawPath(Path()..addPolygon(points, closed), ink);
    }
    final markers = highlightSide && points.length > 1
        ? [points.first, points.last]
        : points;
    for (final p in markers) {
      canvas.drawCircle(p, 4, Paint()..color = Colors.white);
      canvas.drawCircle(p, 4, ink);
    }
    if (side case final points?) {
      void drawSide(Paint paint) {
        if (points.length == 2) {
          canvas.drawLine(points.first, points.last, paint);
        } else {
          canvas.drawPath(Path()..addPolygon(points, false), paint);
        }
      }

      if (highlightSide) {
        drawSide(
          Paint()
            ..color = Colors.white
            ..strokeWidth = 6,
        );
      }
      drawSide(ink..strokeWidth = 4);
    }
  }

  @override
  bool shouldRepaint(_ParcelPreview old) => true;
}
