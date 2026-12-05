import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kotoview/src/core/icons/app_icon.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../rendering/architect_clearance_badge_layout.dart';
import '../rendering/architect_wall_arc_guide.dart';
import 'architect_canvas_hint.dart';
import 'architect_floating_command_overlay.dart';

/// One quiet measurement/snap badge, clear of the curve and its touch grip.
/// Screen/model state, hit testing and commit ownership stay in the workspace.
class ArchitectCurvingEdgeOverlay extends StatelessWidget {
  final Offset p1, p2, chordMid, handlePos, gripPos;
  final bool isCurved, pendingConfirmation;
  final List<Offset> curvePoints;
  final String distanceText;
  final String? snapLabel;
  final bool Function(Rect) intersectsDrawing;
  final VoidCallback onConfirm, onCancel;
  final VoidCallback? onFlip;

  const ArchitectCurvingEdgeOverlay({
    super.key,
    required this.p1,
    required this.p2,
    required this.chordMid,
    required this.handlePos,
    required this.gripPos,
    required this.isCurved,
    required this.curvePoints,
    required this.distanceText,
    this.snapLabel,
    required this.pendingConfirmation,
    required this.intersectsDrawing,
    required this.onConfirm,
    required this.onCancel,
    this.onFlip,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final message =
          'h=$distanceText${snapLabel == null ? '' : ' · $snapLabel'}';
      final available = Rect.fromLTRB(
        8,
        80,
        constraints.maxWidth - 8,
        constraints.maxHeight - 100,
      );
      if (available.width < 140 || available.height < 48) {
        return const SizedBox.shrink();
      }
      final text = TextPainter(
        text: TextSpan(
          text: message,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final showFlip = pendingConfirmation && isCurved && onFlip != null;
      final actionsWidth = pendingConfirmation
          ? (showFlip ? 156.0 : 104.0)
          : 0.0;
      final width = math.min(
        available.width,
        math.max(math.min(180.0, text.width + 16), actionsWidth),
      );
      final hintHeight = math.max(30.0, text.height + 10);
      text.dispose();
      final delta = handlePos - chordMid;
      final outward = delta.distance > 1
          ? delta / delta.distance
          : const Offset(0, -1);
      final position = ArchitectClearanceBadgeLayout.place(
        preferred: gripPos + outward * 48,
        available: available,
        size: Size(width, pendingConfirmation ? hintHeight + 52 : hintHeight),
        excluded: [
          Rect.fromCircle(center: gripPos, radius: 24),
          Rect.fromCircle(center: handlePos, radius: 16),
          Rect.fromCircle(center: p1, radius: 12),
          Rect.fromCircle(center: p2, radius: 12),
        ],
        intersectsWall: (rect) {
          if (intersectsDrawing(rect.inflate(8))) return true;
          for (var i = 1; i < curvePoints.length; i++) {
            if (Rect.fromPoints(
              curvePoints[i - 1],
              curvePoints[i],
            ).inflate(12).overlaps(rect)) {
              return true;
            }
          }
          return false;
        },
      );
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _CurvingEdgeGuidePainter(
                  p1: p1,
                  p2: p2,
                  chordMid: chordMid,
                  handlePos: handlePos,
                  gripPos: gripPos,
                  isCurved: isCurved,
                ),
              ),
            ),
          ),
          if (pendingConfirmation)
            ArchitectFloatingCommandOverlay(
              surfaceKey: const ValueKey('architect-curving-feedback'),
              position: position.topLeft,
              maxWidth: constraints.maxWidth,
              label: message,
              onSecondaryAction: showFlip ? onFlip : null,
              secondaryKey: const ValueKey('architect-curving-flip'),
              secondaryIcon: AppIconId.flipHorizontal,
              secondaryTooltip: context.l10n.wallArcFlipDirectionTooltip,
              onConfirm: onConfirm,
              onCancel: onCancel,
            )
          else
            Positioned.fromRect(
              rect: position,
              child: IgnorePointer(
                child: ArchitectCanvasHint(
                  key: const ValueKey('architect-curving-feedback'),
                  message: message,
                  maxLines: 1,
                  maxWidth: width,
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _CurvingEdgeGuidePainter extends CustomPainter {
  final Offset p1, p2, chordMid, handlePos, gripPos;
  final bool isCurved;

  _CurvingEdgeGuidePainter({
    required this.p1,
    required this.p2,
    required this.chordMid,
    required this.handlePos,
    required this.gripPos,
    required this.isCurved,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Dashed chord line plus a crisp directional arrow toward the active bulge side.
    ArchitectWallArcGuide.paint(
      canvas,
      p1: p1,
      p2: p2,
      chordMid: chordMid,
      apex: handlePos,
      fallbackTarget: gripPos,
      isCurved: isCurved,
      chordColor: const Color(0x9965737E),
      arrowColor: const Color(0xFF00838F),
    );

    // 2. Leader line from handlePos (apex) to gripPos (remote offset handle)
    if ((gripPos - handlePos).distance > 2) {
      final leaderPaint = Paint()
        ..color = const Color(0x9965737E)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;
      ArchitectWallArcGuide.drawDashedLine(
        canvas,
        handlePos,
        gripPos,
        leaderPaint,
        dashWidth: 4,
        dashSpace: 3,
      );
    }

    // Apex marker (small hollow circle at the apex of the curve)
    if (isCurved) {
      canvas.drawCircle(
        handlePos,
        4.0,
        Paint()
          ..color = const Color(0xFF00838F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(
        handlePos,
        2.0,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill,
      );
    }

    // Remote grip stays legible without a glow.
    final bgGripPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(gripPos, 8, bgGripPaint);

    final outerHandlePaint = Paint()
      ..color = const Color(0xFF00838F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(gripPos, 7.5, outerHandlePaint);

    final innerHandlePaint = Paint()
      ..color = const Color(0xFF00838F)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(gripPos, 2.5, innerHandlePaint);
  }

  @override
  bool shouldRepaint(covariant _CurvingEdgeGuidePainter old) =>
      old.p1 != p1 ||
      old.p2 != p2 ||
      old.chordMid != chordMid ||
      old.handlePos != handlePos ||
      old.gripPos != gripPos ||
      old.isCurved != isCurved;
}
