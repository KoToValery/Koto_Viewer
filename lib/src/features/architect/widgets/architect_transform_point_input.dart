import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../bim_editing/interaction/bim_pointer_interaction.dart';
import '../../bim_editing/rendering/bim_pointer_marks.dart';
import '../rendering/architect_offset_grip.dart';
import '../rendering/architect_snap_helper.dart';

typedef ArchitectTransformSnap =
    ArchitectSnapResult Function(Offset raw, bool touch);

/// Transform points use the drawing tools' object snaps, CAD glyphs and lifted
/// touch target. Quick taps pick directly; holding exposes the point above a finger.
class ArchitectTransformPointInput extends StatefulWidget {
  final Offset Function(Offset) toModel, toScreen;
  final ArchitectTransformSnap snap;
  final ValueChanged<ArchitectSnapResult> onAim, onPick;
  final ValueChanged<ArchitectSnapResult>? onHeldPick;
  final void Function(Offset delta, double factor, Offset focal) onNavigate;
  final String? Function(String?) localizeSnap;
  final bool pickingEnabled;
  final bool singlePointerPan;
  final double? offsetGripLength;
  final bool planTouchLift;
  final ArchitectSnapResult? draftAim;
  const ArchitectTransformPointInput({
    super.key,
    required this.toModel,
    required this.toScreen,
    required this.snap,
    required this.onAim,
    required this.onPick,
    required this.onNavigate,
    required this.localizeSnap,
    this.onHeldPick,
    this.pickingEnabled = true,
    this.singlePointerPan = false,
    this.offsetGripLength,
    this.planTouchLift = false,
    this.draftAim,
  });
  @override
  State<ArchitectTransformPointInput> createState() => _PointInputState();
}

class _PointInputState extends State<ArchitectTransformPointInput> {
  ArchitectSnapResult? current;
  Offset? pointer, focal;
  bool touch = false, holding = false, navigating = false, _mousePan = false;
  bool _showGrip = false;
  Offset _aimOffset = Offset.zero;
  double scale = 1, _trackpadScale = 1;

  @override
  void didUpdateWidget(covariant ArchitectTransformPointInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pickingEnabled && !widget.pickingEnabled) {
      current = null;
      pointer = null;
      holding = false;
    }
  }

  Offset _touchLift(double length) => widget.planTouchLift
      ? BimPointerInteraction.placementTarget(Offset.zero, isMouse: false)
      : -ArchitectOffsetGrip.diagonal(length);

  Offset? get _gripLeader => switch (widget.offsetGripLength) {
    final length? when _showGrip && length > 0 => -_touchLift(length),
    _ => null,
  };

  ArchitectOffsetGrip? get _grip {
    final leader = _gripLeader;
    final draft = widget.draftAim;
    return leader == null || draft == null
        ? null
        : ArchitectOffsetGrip(widget.toScreen(draft.point), leader);
  }

  ArchitectSnapResult aim(Offset screen, {bool drag = false}) {
    final offsetMode = widget.offsetGripLength != null;
    final lifted = offsetMode && touch && (holding || drag);
    final target = offsetMode
        ? screen + (lifted ? _aimOffset : Offset.zero)
        : BimPointerInteraction.placementTarget(screen, isMouse: !holding);
    final result = widget.snap(widget.toModel(target), touch);
    setState(() {
      current = result;
      pointer = screen;
      _showGrip = lifted;
    });
    widget.onAim(result);
    return result;
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (resolved) {
      final scroll = resolved as PointerScrollEvent;
      final factor = math.exp(-scroll.scrollDelta.dy / 240);
      widget.onNavigate(Offset.zero, factor, scroll.localPosition);
      if (widget.pickingEnabled && !touch && !holding) {
        aim(scroll.localPosition);
      }
    });
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onHover: widget.pickingEnabled
        ? (e) {
            touch = false;
            aim(e.localPosition);
          }
        : null,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        touch = e.kind == PointerDeviceKind.touch;
        _mousePan =
            !touch &&
            (e.buttons & (kMiddleMouseButton | kSecondaryMouseButton)) != 0;
        final length = widget.offsetGripLength;
        if (length != null) {
          final grip = _grip;
          _aimOffset = grip != null && grip.hit(e.localPosition)
              ? grip.anchor - e.localPosition
              : length > 0
              ? _touchLift(length)
              : Offset.zero;
        }
      },
      onPointerSignal: _onPointerSignal,
      onPointerPanZoomStart: (_) {
        _trackpadScale = 1;
      },
      onPointerPanZoomUpdate: (e) {
        widget.onNavigate(
          e.panDelta,
          e.scale / _trackpadScale,
          e.localPosition + e.pan,
        );
        _trackpadScale = e.scale;
        if (widget.pickingEnabled && !touch && !holding) {
          aim(e.localPosition + e.pan);
        }
      },
      onPointerPanZoomEnd: (_) {
        _trackpadScale = 1;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: widget.pickingEnabled
            ? (e) {
                final draft = widget.draftAim;
                final result = touch && _grip?.hit(e.localPosition) == true
                    ? draft!
                    : aim(e.localPosition);
                setState(() => _showGrip = false);
                widget.onPick(result);
              }
            : null,
        onLongPressStart: widget.pickingEnabled
            ? (e) {
                if (!touch) return;
                holding = true;
                aim(e.localPosition);
              }
            : null,
        onLongPressMoveUpdate: widget.pickingEnabled
            ? (e) {
                if (holding) aim(e.localPosition);
              }
            : null,
        onLongPressEnd: widget.pickingEnabled
            ? (e) {
                if (!holding) return;
                final result = aim(e.localPosition);
                setState(() {
                  holding = false;
                  _showGrip = false;
                });
                (widget.onHeldPick ?? widget.onPick)(result);
              }
            : null,
        onLongPressCancel: widget.pickingEnabled
            ? () {
                if (holding) {
                  setState(() {
                    holding = false;
                    _showGrip = false;
                  });
                }
              }
            : null,
        onScaleStart: (e) {
          focal = e.localFocalPoint;
          scale = 1;
          navigating =
              e.pointerCount > 1 ||
              _mousePan ||
              !widget.pickingEnabled ||
              (widget.singlePointerPan && !holding);
        },
        onScaleUpdate: (e) {
          if (holding) return;
          if (e.pointerCount > 1) navigating = true;
          if (navigating) {
            final delta = focal == null
                ? Offset.zero
                : e.localFocalPoint - focal!;
            widget.onNavigate(delta, e.scale / scale, e.localFocalPoint);
            focal = e.localFocalPoint;
            scale = e.scale;
          } else if (widget.pickingEnabled) {
            aim(e.localFocalPoint, drag: true);
          }
        },
        onScaleEnd: (_) {
          navigating = false;
          _mousePan = false;
          focal = null;
        },
        child: _buildMarks(),
      ),
    ),
  );

  Widget _buildMarks() {
    final result = widget.offsetGripLength != null ? widget.draftAim : current;
    return CustomPaint(
      key: const ValueKey('architect-transform-snap'),
      painter: !widget.pickingEnabled || result == null
          ? null
          : ArchitectTransformSnapPainter(
              result: result,
              toScreen: widget.toScreen,
              touch: widget.offsetGripLength == null && holding
                  ? pointer
                  : null,
              grip: _grip,
              label: widget.localizeSnap(result.snapLabel),
            ),
    );
  }
}

class ArchitectTransformSnapPainter extends CustomPainter {
  final ArchitectSnapResult result;
  final Offset Function(Offset) toScreen;
  final Offset? touch;
  final ArchitectOffsetGrip? grip;
  final String? label;
  ArchitectTransformSnapPainter({
    required this.result,
    required this.toScreen,
    this.touch,
    this.grip,
    this.label,
  });
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final point = toScreen(result.point);
    final color = result.isSnapped
        ? const Color(0xFF00A2B8)
        : const Color(0xFFC47B00);
    final guide = Paint()
      ..color = color.withValues(alpha: .6)
      ..strokeWidth = 1;
    for (final (a, b) in result.magneticGuides) {
      canvas.drawLine(toScreen(a), toScreen(b), guide);
    }
    if (grip != null) {
      grip!.paint(canvas, color: color);
    } else if (touch != null) {
      BimPointerMarks.touchAndStem(canvas, touch!, point, color);
    } else {
      canvas.drawLine(
        point - const Offset(9, 0),
        point + const Offset(9, 0),
        guide,
      );
      canvas.drawLine(
        point - const Offset(0, 9),
        point + const Offset(0, 9),
        guide,
      );
    }
    if (result.isSnapped) {
      BimPointerMarks.snap(canvas, point, switch (result.snapLabel) {
        'Endpoint' || 'Vertex' || 'Axis endpoint' => BimSnapGlyph.endpoint,
        'Midpoint' => BimSnapGlyph.midpoint,
        'Center' => BimSnapGlyph.center,
        'Quadrant' => BimSnapGlyph.quadrant,
        'Intersection' || 'Axis intersection' => BimSnapGlyph.intersection,
        'Apparent intersection' => BimSnapGlyph.apparentIntersection,
        'Perpendicular' => BimSnapGlyph.perpendicular,
        _ => BimSnapGlyph.nearest,
      }, color);
    }
    if (label != null) {
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: color,
            fontSize: 11,
            backgroundColor: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width - 16);
      text.paint(
        canvas,
        Offset(
          (point.dx + 14).clamp(8, size.width - text.width - 8),
          (point.dy - text.height - 14).clamp(8, size.height - text.height - 8),
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant ArchitectTransformSnapPainter old) => true;
}
