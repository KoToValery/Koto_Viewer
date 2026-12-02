/// Decoupled keyboard confirm/cancel bridge between a workspace's primary
/// [Focus] handler and conditionally mounted full-canvas editing overlays.
class BimOverlayKeyboardActions {
  Object? _owner;
  bool Function()? _onConfirm;
  bool Function()? _onCancel;

  void attach(
    Object owner, {
    bool Function()? onConfirm,
    bool Function()? onCancel,
  }) {
    _owner = owner;
    _onConfirm = onConfirm;
    _onCancel = onCancel;
  }

  void detach(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    _onConfirm = null;
    _onCancel = null;
  }

  bool confirm() => _onConfirm?.call() ?? false;

  bool cancel() => _onCancel?.call() ?? false;
}
