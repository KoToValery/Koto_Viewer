import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_site_parcel.dart';

const _rectangle = [Offset.zero, Offset(10, 0), Offset(10, 8), Offset(0, 8)];

bool _hasSegment(List<ArchitectSiteSegment> segments, Offset a, Offset b) =>
    segments.any(
      (line) =>
          ((line.$1 - a).distance < 1e-6 && (line.$2 - b).distance < 1e-6) ||
          ((line.$1 - b).distance < 1e-6 && (line.$2 - a).distance < 1e-6),
    );

void main() {
  test(
    'setback cuts remove the leftover lines beyond a sharp convex corner',
    () {
      const outline = [
        Offset.zero,
        Offset(10, 5),
        Offset(12, 7),
        Offset(4.5, 9),
      ];
      const setbacks = {0: 3.6, 1: .7, 2: .65, 3: 1.1};
      const corners = [
        Offset(7.1769958, 7.6134202),
        Offset(5.2883649, 8.1170551),
        Offset(4.3230647, 6.1864547),
      ];
      Offset place(Offset p) =>
          const Offset(450000, 4700000) +
          Offset(
            p.dx * math.cos(.31) - p.dy * math.sin(.31),
            p.dx * math.sin(.31) + p.dy * math.cos(.31),
          );
      final parcel = ArchitectSiteParcel(outline, setbacks: setbacks);
      final reversed = ArchitectSiteParcel(
        outline.reversed.toList(),
        setbacks: const {0: .65, 1: .7, 2: 3.6, 3: 1.1},
      );
      for (final (fixture, transform) in [
        (parcel, (Offset p) => p),
        (reversed.transformed(place), place),
      ]) {
        expect(fixture.trimmedSetbacks, hasLength(corners.length));
        for (var i = 0; i < corners.length; i++) {
          expect(
            _hasSegment(
              fixture.trimmedSetbacks,
              transform(corners[i]),
              transform(corners[(i + 1) % corners.length]),
            ),
            isTrue,
          );
        }
      }
    },
  );

  test(
    'setbacks meet across a split CAD side and preserve different setbacks',
    () {
      final parcel = ArchitectSiteParcel(
        [..._rectangle, const Offset(0, 4)],
        setbacks: const {0: 1, 1: 1, 3: 1.5},
      );
      final segments = parcel.trimmedSetbacks;
      expect(segments, hasLength(3));
      expect(
        _hasSegment(segments, const Offset(1.5, 8), const Offset(1.5, 1)),
        isTrue,
      );
      expect(
        _hasSegment(segments, const Offset(1.5, 1), const Offset(9, 1)),
        isTrue,
      );
      final paired = parcel.withSetback(4, 1.5).trimmedSetbacks;
      expect(paired, hasLength(4));
      expect(
        _hasSegment(paired, const Offset(1.5, 8), const Offset(1.5, 4)),
        isTrue,
      );
      expect(
        _hasSegment(paired, const Offset(1.5, 4), const Offset(1.5, 1)),
        isTrue,
      );
      final stepped = parcel.withSetback(4, 2).trimmedSetbacks;
      expect(stepped, hasLength(4));
      for (final (a, b) in const [
        (Offset(1.5, 8), Offset(1.5, 4)),
        (Offset(2, 4), Offset(2, 1)),
        (Offset(2, 1), Offset(9, 1)),
      ]) {
        expect(_hasSegment(stepped, a, b), isTrue);
      }
    },
  );
}
