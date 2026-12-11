import 'dart:ui';

/// Screen-space leader and grip shared by the decorative drafting and editors.
class ArchitectOffsetGrip {
  const ArchitectOffsetGrip(this.anchor, this.leader);

  static const defaultLength = 50.0;
  static const _diagonal = 0.7071067811865476;
  final Offset anchor;
  final Offset leader;

  Offset get point => anchor + leader;

  static Offset diagonal(double length) =>
      Offset(_diagonal * length, -_diagonal * length);

  bool hit(Offset position) => (position - point).distance <= 22;

  void paint(Canvas canvas, {Color color = const Color(0xFF006064)}) {
    final outline = Paint()
      ..color = color
      ..strokeWidth = 2;
    canvas.drawLine(anchor, point, outline);
    canvas.drawCircle(anchor, 3, outline);
    canvas.drawCircle(point, 8, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(point, 5, outline);
  }
}
