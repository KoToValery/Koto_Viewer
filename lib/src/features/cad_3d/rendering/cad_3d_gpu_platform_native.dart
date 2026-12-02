import 'dart:ffi';
import 'dart:io';

bool get cad3dTextureSupported {
  // Flutter tests have no registered platform texture plugin.
  if (Platform.environment['FLUTTER_TEST'] == 'true') return false;

  const flag = 'CAD_3D_GPU_ENABLED';
  if (Platform.isWindows) {
    return const bool.fromEnvironment(flag, defaultValue: true);
  }

  // The pinned Filament OpenGL backend can repeatedly query unavailable
  // Android texture frame timestamps (google/filament#10104). Use the existing
  // native depth / Canvas fallback unless this path is explicitly requested.
  return Platform.isAndroid &&
      Abi.current() == Abi.androidArm64 &&
      const bool.fromEnvironment(flag);
}
