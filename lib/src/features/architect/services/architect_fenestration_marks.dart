import '../models/architect_door.dart';
import '../models/architect_project.dart';
import '../models/architect_wall.dart';
import '../models/architect_window.dart';

typedef _HostedMark = ({String mark, int thickness});

/// Specification marks for doors and windows are shared across storeys.
abstract final class ArchitectFenestrationMarks {
  static final _numberedDoor = RegExp(r"^(\d+)'?$");
  static final _numberedWindow = RegExp(r'^W(\d+)$', caseSensitive: false);

  // Quantize at a micrometre to absorb floating-point sums of wall layers.
  static int _thickness(ArchitectWall wall) => (wall.thickness * 1e6).round();

  static String doorPlacement({
    required Iterable<ArchitectWall> walls,
    required ArchitectWall host,
    required double width,
    required double height,
    required double sillHeight,
    required bool isHingeLeft,
    required bool openInward,
  }) {
    final thickness = _thickness(host);
    final sameHostThickness = {
      for (final wall in walls)
        if (_thickness(wall) == thickness)
          ...wall.doors.where((door) => _numberedDoor.hasMatch(door.specId)),
    };
    return ArchitectDoor.resolveSpecId(
      existingDoors: walls.expand((wall) => wall.doors),
      width: width,
      height: height,
      sillHeight: sillHeight,
      isHingeLeft: isHingeLeft,
      openInward: openInward,
      canReuse: sameHostThickness.contains,
    );
  }

  static String windowPlacement({
    required Iterable<ArchitectWall> walls,
    required ArchitectWall host,
    required double width,
    required double height,
    required double sillHeight,
  }) {
    final thickness = _thickness(host);
    final size = ArchitectDoor.sizeKey(
      width: width,
      height: height,
      sillHeight: sillHeight,
    );
    var maxBase = 0;
    for (final wall in walls) {
      for (final window in wall.windows) {
        final base = _windowNumber(window.specId);
        if (base == null) continue;
        if (_thickness(wall) == thickness &&
            ArchitectDoor.sizeKey(
                  width: window.width,
                  height: window.height,
                  sillHeight: window.sillHeight,
                ) ==
                size) {
          return window.specId;
        }
        if (base > maxBase) maxBase = base;
      }
    }
    return 'W${maxBase + 1}';
  }

  static String _doorMark(ArchitectDoor door) =>
      _numberedDoor.firstMatch(door.specId)?.group(1) ?? door.specId;

  static int? _windowNumber(String mark) =>
      int.tryParse(_numberedWindow.firstMatch(mark)?.group(1) ?? '');

  static String _windowMark(ArchitectWindow window) {
    final base = _windowNumber(window.specId);
    return base == null ? window.specId : 'W$base';
  }

  static Iterable<_HostedMark> _doorMarks(Iterable<ArchitectWall> walls) sync* {
    for (final wall in walls) {
      for (final door in wall.doors) {
        yield (mark: _doorMark(door), thickness: _thickness(wall));
      }
    }
  }

  static Iterable<_HostedMark> _windowMarks(
    Iterable<ArchitectWall> walls,
  ) sync* {
    for (final wall in walls) {
      for (final window in wall.windows) {
        yield (mark: _windowMark(window), thickness: _thickness(wall));
      }
    }
  }

  static Map<_HostedMark, int> _splitMarks(
    Iterable<_HostedMark> marks,
    Iterable<_HostedMark> previous,
    int? Function(String) number,
  ) {
    final thicknesses = <String, Set<int>>{};
    var maxBase = 0;
    for (final (mark: mark, thickness: thickness) in marks) {
      if (mark.isEmpty) continue;
      (thicknesses[mark] ??= {}).add(thickness);
      final base = number(mark);
      if (base != null && base > maxBase) maxBase = base;
    }
    thicknesses.removeWhere((_, values) => values.length < 2);
    if (thicknesses.isEmpty) return const {};

    final retained = <String, int>{};
    for (final (mark: mark, thickness: thickness) in previous) {
      if (thicknesses[mark]?.contains(thickness) ?? false) {
        retained.putIfAbsent(mark, () => thickness);
      }
    }
    return {
      for (final MapEntry(key: mark, value: values) in thicknesses.entries)
        for (final thickness in values)
          if (thickness != (retained[mark] ?? values.first))
            (mark: mark, thickness: thickness): ++maxBase,
    };
  }

  /// Splits conflicting marks while keeping the previous host thickness's mark
  /// whenever that thickness is still represented in the project.
  static ArchitectProject resolve(
    ArchitectProject project, {
    ArchitectProject? previous,
  }) {
    final walls = project.storeys.expand((storey) => storey.walls);
    final previousWalls =
        previous?.storeys.expand((storey) => storey.walls) ?? const [];
    final doors = _splitMarks(
      _doorMarks(walls),
      _doorMarks(previousWalls),
      ArchitectDoor.extractBaseNumber,
    );
    final windows = _splitMarks(
      _windowMarks(walls),
      _windowMarks(previousWalls),
      _windowNumber,
    );
    if (doors.isEmpty && windows.isEmpty) return project;

    ArchitectWall updateWall(ArchitectWall wall) {
      final thickness = _thickness(wall);
      if (!wall.doors.any(
            (door) => doors.containsKey((
              mark: _doorMark(door),
              thickness: thickness,
            )),
          ) &&
          !wall.windows.any(
            (window) => windows.containsKey((
              mark: _windowMark(window),
              thickness: thickness,
            )),
          )) {
        return wall;
      }
      return wall.copyWith(
        doors: [
          for (final door in wall.doors)
            if (doors[(mark: _doorMark(door), thickness: thickness)]
                case final base?)
              door.copyWith(
                specId: ArchitectDoor.formatSpecId(
                  baseNumber: base,
                  isHingeLeft: door.isHingeLeft,
                  openInward: door.openInward,
                ),
              )
            else
              door,
        ],
        windows: [
          for (final window in wall.windows)
            if (windows[(mark: _windowMark(window), thickness: thickness)]
                case final base?)
              window.copyWith(specId: 'W$base')
            else
              window,
        ],
      );
    }

    return project.copyWith(
      storeys: [
        for (final storey in project.storeys)
          storey.copyWith(walls: storey.walls.map(updateWall).toList()),
      ],
    );
  }
}
