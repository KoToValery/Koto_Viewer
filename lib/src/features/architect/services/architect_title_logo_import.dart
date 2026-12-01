import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:image/image.dart' as image;

import '../models/architect_project_dossier.dart';

/// Converts imported artwork to compact, background-independent print ink.
ArchitectTitleLogo? importArchitectTitleLogo(Uint8List bytes) {
  final decoded = image.decodeImage(bytes);
  if (decoded == null) return null;
  final upright = image.bakeOrientation(decoded);
  final scale = math.min(1.0, 144 / math.max(upright.width, upright.height));
  final raster = image.copyResize(
    upright.convert(numChannels: 4, withPalette: false),
    width: math.max(1, (upright.width * scale).round()),
    height: math.max(1, (upright.height * scale).round()),
    interpolation: image.Interpolation.average,
  );
  var active = <(int, int), Rect>{};
  final marks = <Rect>[];
  for (var y = 0; y < raster.height; y++) {
    final row = <(int, int), Rect>{};
    int? start;
    for (var x = 0; x <= raster.width; x++) {
      if (x < raster.width) {
        final pixel = raster.getPixel(x, y);
        if ((1 - pixel.luminanceNormalized) * pixel.aNormalized > .34) {
          start ??= x;
          continue;
        }
      }
      if (start == null) continue;
      final span = (start, x);
      final prior = active.remove(span);
      row[span] = Rect.fromLTRB(
        start.toDouble(),
        prior?.top ?? y.toDouble(),
        x.toDouble(),
        y.toDouble() + 1,
      );
      start = null;
    }
    marks.addAll(active.values);
    active = row;
  }
  marks.addAll(active.values);
  if (marks.isEmpty) return null;
  final bounds = marks.reduce((a, b) => a.expandToInclude(b));
  return ArchitectTitleLogo(
    bounds.width.toInt(),
    bounds.height.toInt(),
    marks.map((r) => r.shift(-bounds.topLeft)),
  );
}
