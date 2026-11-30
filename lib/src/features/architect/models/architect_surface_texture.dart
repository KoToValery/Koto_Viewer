import 'dart:ui';

/// A 3D finish preset. The enum name is its stable project-file identifier.
enum ArchitectSurfaceTexture {
  standard,
  plaster(Color(0xffe4ded1), .50, .50),
  brick(Color(0xff925746), .50, .32),
  concrete(Color(0xffa3a39d), .80, .80),
  oak(Color(0xffac855c), 1.20, .60),
  ceramic(Color(0xffd4cbbd), .60, .60),
  stone(Color(0xff898582), .80, .80),
  clayTiles(Color(0xffa0573f), .60, .68),
  slate(Color(0xff565c62), .60, .64),
  standingSeam(Color(0xff63727c), .90, 1.20);

  const ArchitectSurfaceTexture([
    this.color = const Color(0xffe5e5e5),
    this.repeatWidth = 1,
    this.repeatHeight = 1,
  ]);

  final Color color;
  final double repeatWidth, repeatHeight;

  String get asset => 'assets/architect_textures/$name.jpg';

  static ArchitectSurfaceTexture read(Object? id) =>
      values.where((preset) => preset.name == id).firstOrNull ?? standard;

  static const wall = [standard, plaster, brick, concrete];
  static const floor = [standard, oak, ceramic, stone];
  static const roof = [standard, clayTiles, slate, standingSeam];
}
