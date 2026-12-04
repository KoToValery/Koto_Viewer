import 'dart:math' as math;
import 'dart:ui';

class BimLineGeometry {
  /// Returns visible `[from, to]` distance ranges along [metric] intersecting
  /// [visible], preserving contour parametrization and closing behavior.
  static List<(double, double)> visibleMetricRanges(
    PathMetric metric,
    Rect? visible,
  ) {
    if (visible == null) return [(0.0, metric.length)];
    if (!visible.isFinite || visible.isEmpty || metric.length <= 1e-9) {
      return const [];
    }
    final result = <(double, double)>[];
    final extent = math.max(visible.width, visible.height);
    void visit(double from, double to, int depth) {
      final bounds = metric.extractPath(from, to).getBounds().inflate(1e-9);
      if (!bounds.overlaps(visible)) return;
      if (depth >= 32 ||
          to - from <= extent ||
          (visible.contains(bounds.topLeft) &&
              visible.contains(bounds.bottomRight))) {
        if (result.isNotEmpty && (result.last.$2 - from).abs() < 1e-8) {
          result[result.length - 1] = (result.last.$1, to);
        } else {
          result.add((from, to));
        }
        return;
      }
      final mid = (from + to) / 2;
      visit(from, mid, depth + 1);
      visit(mid, to, depth + 1);
    }

    visit(0.0, metric.length, 0);
    return result;
  }

  /// Resolves the active dash pattern element index and remaining span at
  /// [distance] along a contour, keeping dash phase continuous across clips.
  static ({int index, double remaining}) dashPhaseAt(
    double distance,
    List<double> pattern,
  ) {
    final period = pattern.fold<double>(0.0, (a, b) => a + b);
    if (period <= 1e-12 || pattern.isEmpty) {
      return (index: 0, remaining: 0.0);
    }
    var phase = distance % period;
    if (phase < 0) phase += period;
    var index = 0;
    while (index < pattern.length - 1 && phase >= pattern[index]) {
      phase -= pattern[index];
      index++;
    }
    return (index: index, remaining: math.max(0.0, pattern[index] - phase));
  }
  /// Nearest insertion on an open or closed path, preserving source vertices.
  static ({int edge, Offset point, double distance})? insertion(
    List<Offset> points,
    Offset pick, {
    bool closed = false,
  }) {
    if (points.length < 2 || !pick.dx.isFinite || !pick.dy.isFinite) {
      return null;
    }
    var best = double.infinity;
    int? edge;
    Offset? point;
    final count = closed ? points.length : points.length - 1;
    for (var i = 0; i < count; i++) {
      final a = points[i], b = points[(i + 1) % points.length];
      if ((b - a).distance < 1e-9) continue;
      final candidate = closest(pick, a, b);
      final distance = (pick - candidate).distance;
      if (distance < best) {
        best = distance;
        edge = i;
        point = candidate;
      }
    }
    return edge == null ? null : (edge: edge, point: point!, distance: best);
  }

  /// Clip a finite measurement to the visible drawing without changing its
  /// actual endpoints or measured value. Works at every line orientation.
  static (Offset, Offset)? visibleSegment(Offset a, Offset b, Rect view) {
    if (!view.isFinite || view.isEmpty) return null;
    var low = 0.0, high = 1.0;
    final delta = b - a;
    for (final (start, direction, minimum, maximum) in [
      (a.dx, delta.dx, view.left, view.right),
      (a.dy, delta.dy, view.top, view.bottom),
    ]) {
      if (direction.abs() < 1e-12) {
        if (start < minimum || start > maximum) return null;
        continue;
      }
      final first = (minimum - start) / direction;
      final second = (maximum - start) / direction;
      final near = first < second ? first : second;
      final far = first > second ? first : second;
      if (near > low) low = near;
      if (far < high) high = far;
      if (low > high) return null;
    }
    return (a + delta * low, a + delta * high);
  }

  static double dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;
  static double cross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;
  static double parameter(
    Offset point,
    Offset start,
    Offset end, {
    bool finite = true,
  }) {
    final u = end - start;
    if (u.distanceSquared < 1e-16) return 0;
    final value = dot(point - start, u) / u.distanceSquared;
    return finite ? value.clamp(0.0, 1.0) : value;
  }

  static Offset closest(Offset point, Offset start, Offset end) =>
      start + (end - start) * parameter(point, start, end);
  static Offset? intersection(
    Offset a,
    Offset endA,
    Offset b,
    Offset endB, {
    bool firstFinite = false,
    bool secondFinite = false,
    double parallelTolerance = 1e-10,
  }) {
    final u = endA - a, v = endB - b, den = cross(u, v);
    if (u.distanceSquared < 1e-16 ||
        v.distanceSquared < 1e-16 ||
        den.abs() <= parallelTolerance * u.distance * v.distance) {
      return null;
    }
    final t = cross(b - a, v) / den, s = cross(b - a, u) / den;
    if ((firstFinite && (t < -1e-8 || t > 1 + 1e-8)) ||
        (secondFinite && (s < -1e-8 || s > 1 + 1e-8))) {
      return null;
    }
    return a + u * t;
  }

  static bool hostedFits({
    required double length,
    required double width,
    required double ratio,
    double epsilon = 1e-8,
  }) =>
      length.isFinite &&
      width.isFinite &&
      ratio.isFinite &&
      length > 0 &&
      width > 0 &&
      ratio * length - width / 2 >= -epsilon &&
      ratio * length + width / 2 <= length + epsilon;
}
