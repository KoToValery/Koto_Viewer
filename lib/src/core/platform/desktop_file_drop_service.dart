import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

typedef DesktopFileDropCallback = void Function(List<String> paths);

/// Routes native desktop OS file drops from the platform runner (`WM_DROPFILES`
/// on Windows) to the topmost registered workspace listener.
class DesktopFileDropService {
  DesktopFileDropService._() {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  static final DesktopFileDropService instance = DesktopFileDropService._();

  static const MethodChannel _channel = MethodChannel('kotoview/desktop_file_drop');

  final List<DesktopFileDropCallback> _listeners = [];

  void addListener(DesktopFileDropCallback listener) {
    _listeners.remove(listener);
    _listeners.add(listener);
  }

  void removeListener(DesktopFileDropCallback listener) {
    _listeners.remove(listener);
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (call.method == 'onFilesDropped') {
      final raw = call.arguments;
      if (raw is List) {
        final paths = raw.whereType<String>().where((p) => p.isNotEmpty).toList();
        if (paths.isNotEmpty) {
          dispatchDroppedPaths(paths);
        }
      }
    }
    return null;
  }

  @visibleForTesting
  void dispatchDroppedPaths(List<String> paths) {
    if (_listeners.isEmpty || paths.isEmpty) return;
    _listeners.last(List<String>.unmodifiable(paths));
  }
}
