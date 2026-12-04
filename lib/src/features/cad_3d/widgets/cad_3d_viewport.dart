import 'package:kotoview/src/core/icons/app_icon.dart';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/interaction/bim_pointer_interaction.dart';
import '../../bim_editing/rendering/bim_pointer_marks.dart';
import '../cad_3d_controller.dart';
import '../models/mesh_3d.dart';
import '../rendering/cad_3d_backend.dart';
import '../rendering/cad_3d_camera.dart';
import '../rendering/cad_3d_edge_snap.dart';
import '../rendering/cad_3d_mesh_painter.dart';
import '../rendering/cad_3d_picking.dart';
import '../rendering/cad_3d_gpu_platform.dart';
import 'cad_3d_gpu_surface.dart';
import 'cad_3d_virtual_joystick.dart';

/// Common viewport for architectural, structural and imported geometry.
/// The caller owns the controller and immutable mesh; this widget owns backend
/// frames, input and ticker lifetime. Camera updates never regenerate the mesh.
class Cad3DViewport extends StatefulWidget {
  final Mesh3D mesh;
  final Cad3DController controller;
  final Cad3DShadingMode shadingMode;
  final Cad3DTheme theme;
  final bool showGrid;
  final bool showControls;
  final bool preferNativeDepth;
  final Color? modelColor;
  final double? unitsPerMeter;
  final double controlsTop;
  final Cad3DRenderBackend? backend;

  /// A null ray clears selection after a short tap in precision touch mode.
  final void Function(Offset position, Cad3DPickRay? ray)? onSceneTap;
  final ValueChanged<Vector3>? onPointPlaced;
  final CustomPainter Function(Cad3DProjection projection)? annotationPainter;
  final bool precisionTouchPicking;
  final Set<Triangle3D> selectedTriangles;
  final Color selectionColor;

  const Cad3DViewport({
    super.key,
    required this.mesh,
    required this.controller,
    this.shadingMode = Cad3DShadingMode.smoothShaded,
    this.theme = Cad3DTheme.darkCad,
    this.showGrid = true,
    this.showControls = true,
    this.preferNativeDepth = false,
    this.modelColor,
    this.unitsPerMeter,
    this.controlsTop = 12,
    this.backend,
    this.onSceneTap,
    this.onPointPlaced,
    this.annotationPainter,
    this.precisionTouchPicking = false,
    this.selectedTriangles = const {},
    this.selectionColor = const Color(0xFF007CC4),
  });

  @override
  State<Cad3DViewport> createState() => _Cad3DViewportState();
}

class _Cad3DViewportState extends State<Cad3DViewport>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late Cad3DRenderBackend _backend;
  late final Ticker _ticker;
  Duration? _lastTick;
  Offset _direction = Offset.zero;
  Offset? _lastFocal;
  int? _mousePointer;
  Offset? _mousePosition;
  final _sceneTouches = <int>{};
  final _touchAim = ValueNotifier<Offset?>(null);
  Cad3DEdgeSnap? _edgeSnap;
  ({int pointer, Offset origin, Offset finger})? _touchPickPress;
  Timer? _touchPickTimer;
  Offset _touchAimOffset = Offset.zero;
  double _baseZoom = 1;
  int _pointerCount = 0;
  bool _interacting = false;
  bool _scrolling = false;
  Timer? _scrollEnd;
  bool _scheduled = false;
  bool _rendering = false;
  bool _backendFailed = false;
  bool _gpuFailed = false;
  bool _gpuReady = false;
  int _revision = 0;
  int _sceneRevision = 0;
  int _frameSceneRevision = -1;
  Size _size = Size.zero;
  ui.Image? _frame;
  Cad3DCamera? _frameCamera;
  Mesh3D? _uploadedMesh;
  Color? _uploadedColor;
  Mesh3D? _textureMesh;
  final _textureImages = <MeshTexture, ui.Image>{};
  bool _hasBaseColorTextures = false;
  int _textureRevision = 0;

  Cad3DController get _controller => widget.controller;
  bool get _useGpu =>
      widget.preferNativeDepth &&
      widget.backend == null &&
      cad3dTextureSupported &&
      !_gpuFailed &&
      widget.mesh.triangles.isNotEmpty;
  bool get _useNative =>
      widget.preferNativeDepth &&
      !(_useGpu && _gpuReady) &&
      !_backendFailed &&
      !_hasBaseColorTextures &&
      _backend.isAvailable &&
      _backend.supports(widget.shadingMode) &&
      widget.mesh.triangles.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _backend = widget.backend ?? Cad3DNativeDepthBackend();
    _ticker = createTicker(_tick);
    _controller.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
    _configureScene();
  }

  void _configureScene() {
    _controller.maxDimension = widget.mesh.bounds.maxDimension;
    _controller.unitsPerMeter = widget.unitsPerMeter;
    _controller.viewport = _size;
    if (_textureMesh != widget.mesh) {
      _textureMesh = widget.mesh;
      unawaited(_loadTextures());
    }
  }

  Future<void> _loadTextures() async {
    final revision = ++_textureRevision;
    for (final image in _textureImages.values) {
      image.dispose();
    }
    _textureImages.clear();
    final textures = <MeshTexture>{
      for (final t in widget.mesh.triangles)
        if (t.material?.baseColorTexture case final binding?)
          if (!binding.texture.gpuOnly) binding.texture,
    };
    _hasBaseColorTextures = textures.isNotEmpty;
    for (final texture in textures) {
      if (!mounted || revision != _textureRevision) return;
      try {
        final codec = await ui.instantiateImageCodec(
          texture.bytes,
          targetWidth: 2048,
          allowUpscaling: false,
        );
        ui.Image image;
        try {
          image = (await codec.getNextFrame()).image;
        } finally {
          codec.dispose();
        }
        if (!mounted || revision != _textureRevision) {
          image.dispose();
          return;
        }
        setState(() => _textureImages[texture] = image);
      } catch (error) {
        debugPrint('CAD fallback texture decode: $error');
      }
    }
  }

  @override
  void didUpdateWidget(Cad3DViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.mesh, widget.mesh)) _edgeSnap = null;
    if (!_precisionTouch ||
        oldWidget.onPointPlaced != widget.onPointPlaced ||
        oldWidget.mesh != widget.mesh ||
        oldWidget.controller != _controller) {
      _cancelTouchPick();
    }
    if (oldWidget.controller != _controller) {
      oldWidget.controller.removeListener(_changed);
      _controller.addListener(_changed);
      _stopWalking();
    }
    if (oldWidget.backend != widget.backend) {
      _backend.dispose();
      _backend = widget.backend ?? Cad3DNativeDepthBackend();
      _uploadedMesh = null;
    }
    if (oldWidget.mesh != widget.mesh ||
        oldWidget.modelColor != widget.modelColor ||
        oldWidget.shadingMode != widget.shadingMode ||
        oldWidget.preferNativeDepth != widget.preferNativeDepth ||
        oldWidget.controller != _controller ||
        oldWidget.backend != widget.backend) {
      _backendFailed = false;
      _revision++;
      _sceneRevision++;
      _scheduleFrame();
    }
    if (oldWidget.preferNativeDepth != widget.preferNativeDepth ||
        oldWidget.backend != widget.backend) {
      _gpuReady = false;
      _gpuFailed = false;
    }
    _configureScene();
  }

  void _changed() {
    if (!mounted) return;
    if (_controller.mode != Cad3DInteractionMode.fly) _stopWalking();
    setState(() => _revision++);
    _scheduleFrame();
  }

  void _scheduleFrame() {
    if (_scheduled || _rendering || !mounted || _size.isEmpty || !_useNative) {
      return;
    }
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _render();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  Future<void> _render() async {
    if (_rendering || !_useNative || _size.isEmpty) return;
    final revision = _revision;
    final backend = _backend;
    final size = _size;
    final camera = _controller.snapshot();
    _rendering = true;
    try {
      if (_uploadedMesh != widget.mesh || _uploadedColor != widget.modelColor) {
        if (!backend.setMesh(widget.mesh, color: widget.modelColor)) {
          _failBackend();
          return;
        }
        _uploadedMesh = widget.mesh;
        _uploadedColor = widget.modelColor;
      }
      final frame = await backend.render(
        camera: camera,
        viewport: size,
        modelScale: _controller.modelScale,
        // The legacy native rasterizer is CPU based. Limit its pixel work while
        // moving and refine when input stops, keeping the same projection.
        pixelRatio: math.min(
          1,
          (_interacting || _scrolling || _ticker.isActive ? 384 : 1280) /
              size.longestSide,
        ),
      );
      if (!mounted ||
          revision != _revision ||
          backend != _backend ||
          !_useNative) {
        frame?.dispose();
      } else if (frame != null) {
        final old = _frame;
        setState(() {
          _frame = frame;
          _frameCamera = camera;
          _frameSceneRevision = _sceneRevision;
        });
        old?.dispose();
      } else {
        _failBackend();
      }
    } catch (error) {
      if (mounted && backend == _backend) _failBackend();
      debugPrint('CAD native depth rendering: $error');
    } finally {
      _rendering = false;
      if (mounted && revision != _revision) _scheduleFrame();
    }
  }

  void _failBackend() {
    if (mounted && !_backendFailed) setState(() => _backendFailed = true);
  }

  void _stopWalking() {
    _direction = Offset.zero;
    _lastTick = null;
    _ticker.stop();
  }

  void _joystick(Offset direction) {
    _direction = direction;
    if (direction == Offset.zero) {
      _stopWalking();
      _changed();
    } else if (!_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final seconds = _lastTick == null
        ? .016
        : (elapsed - _lastTick!).inMicroseconds / 1000000;
    _lastTick = elapsed;
    if (_touchAim.value == null) _controller.walk(_direction, seconds);
  }

  bool get _precisionTouch =>
      widget.precisionTouchPicking &&
      (widget.onSceneTap != null || widget.onPointPlaced != null);

  void _startTouchPick(PointerDownEvent event) {
    if (!_precisionTouch || event.kind != PointerDeviceKind.touch) return;
    _sceneTouches.add(event.pointer);
    _cancelTouchPick();
    if (_sceneTouches.length != 1) return;
    final finger = event.localPosition;
    _touchPickPress = (pointer: event.pointer, origin: finger, finger: finger);
    _touchPickTimer = Timer(BimPointerInteraction.placementHoldDuration, () {
      final press = _touchPickPress;
      if (!mounted || press == null || _direction != Offset.zero) return;
      const clearance = BimPointerInteraction.touchClearancePx;
      final finger = press.finger;
      // Aim from the side in the bottom strip, where an upper tip cannot reach.
      _touchAimOffset = finger.dy >= _size.height - clearance
          ? Offset(finger.dx < _size.width / 2 ? clearance : -clearance, 0)
          : BimPointerInteraction.placementTarget(finger, isMouse: false) -
                finger;
      _touchAim.value = finger;
    });
  }

  void _moveTouchPick(PointerMoveEvent event) {
    final press = _touchPickPress;
    if (press == null || press.pointer != event.pointer) return;
    final finger = event.localPosition;
    if (_touchAim.value != null) {
      _touchAim.value = finger;
    } else if ((finger - press.origin).distance > 8) {
      _cancelTouchPick();
    } else {
      _touchPickPress = (
        pointer: press.pointer,
        origin: press.origin,
        finger: finger,
      );
    }
  }

  Offset _touchAimPoint(Offset finger, Size size) {
    final target = finger + _touchAimOffset;
    return Offset(
      target.dx.clamp(0, size.width),
      target.dy.clamp(0, size.height),
    );
  }

  void _cancelTouchPick() {
    _touchPickTimer?.cancel();
    _touchPickPress = null;
    _touchAim.value = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _stopWalking();
      _sceneTouches.clear();
      _cancelTouchPick();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) _stopWalking();
  }

  bool get _modifierPan =>
      HardwareKeyboard.instance.isShiftPressed ||
      HardwareKeyboard.instance.isControlPressed ||
      HardwareKeyboard.instance.logicalKeysPressed.contains(
        LogicalKeyboardKey.space,
      );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_changed);
    _ticker.dispose();
    _scrollEnd?.cancel();
    _touchPickTimer?.cancel();
    _touchAim.dispose();
    _backend.dispose();
    _frame?.dispose();
    _textureRevision++;
    for (final image in _textureImages.values) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (_size != size) {
          _size = size;
          _revision++;
          _sceneRevision++;
          _configureScene();
          _scheduleFrame();
        }
        // Keep the last completed frame while the next native frame is pending.
        // Its camera also draws the grid/gizmo, avoiding a second Canvas render
        // and mismatched overlays on every gesture. Scene/size changes invalidate it.
        final useFrame =
            _useNative &&
            _frame != null &&
            _frameSceneRevision == _sceneRevision;
        final renderedCamera = useFrame ? _frameCamera! : _controller.camera;
        final projection = Cad3DProjection(
          camera: renderedCamera,
          bounds: widget.mesh.bounds,
          viewport: size,
          filament: _useGpu && _gpuReady,
        );
        Cad3DPlacementPoint? placementAt(Offset position) =>
            (_edgeSnap ??= Cad3DEdgeSnap(widget.mesh)).find(
              projection,
              position,
              twoSided:
                  widget.shadingMode == Cad3DShadingMode.wireframe ||
                  widget.shadingMode == Cad3DShadingMode.xray,
            );
        void pickAt(Offset position) {
          if (widget.onPointPlaced case final place?) {
            final target = placementAt(position);
            if (target != null) place(target.point);
            return;
          }
          final ray = projection.rayAt(position);
          if (ray != null) widget.onSceneTap?.call(position, ray);
        }

        return ColoredBox(
          color: widget.theme.background,
          child: Stack(
            children: [
              if (_useGpu)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Cad3DGpuSurface(
                      mesh: widget.mesh,
                      controller: _controller,
                      theme: widget.theme,
                      shadingMode: widget.shadingMode,
                      modelColor: widget.modelColor,
                      showGrid: widget.showGrid,
                      selectedTriangles: widget.selectedTriangles,
                      selectionColor: widget.selectionColor,
                      active: TickerMode.valuesOf(context).enabled,
                      onReady: (ready) {
                        if (mounted && _gpuReady != ready) {
                          setState(() => _gpuReady = ready);
                        }
                      },
                      onFailure: () {
                        if (!mounted) return;
                        setState(() {
                          _gpuFailed = true;
                          _gpuReady = false;
                        });
                        _scheduleFrame();
                      },
                    ),
                  ),
                ),
              Positioned.fill(
                child: RepaintBoundary(
                  child: Listener(
                    key: const ValueKey('cad-3d-input'),
                    behavior: HitTestBehavior.opaque,
                    onPointerSignal: (event) {
                      if (event is PointerScrollEvent) {
                        GestureBinding.instance.pointerSignalResolver.register(
                          event,
                          (_) {
                            _cancelTouchPick();
                            _scrolling = true;
                            _scrollEnd?.cancel();
                            _scrollEnd = Timer(
                              const Duration(milliseconds: 150),
                              () {
                                _scrolling = false;
                                _changed();
                              },
                            );
                            _controller.scroll(event.scrollDelta.dy);
                          },
                        );
                      }
                    },
                    onPointerDown: (event) {
                      _startTouchPick(event);
                      if ((event.buttons &
                              (kSecondaryMouseButton | kMiddleMouseButton)) !=
                          0) {
                        _mousePointer = event.pointer;
                        _mousePosition = event.localPosition;
                        setState(() {
                          _interacting = true;
                          _revision++;
                        });
                        _scheduleFrame();
                      }
                    },
                    onPointerMove: (event) {
                      _moveTouchPick(event);
                      if (_mousePointer == event.pointer &&
                          _mousePosition != null) {
                        final delta = event.localPosition - _mousePosition!;
                        _mousePosition = event.localPosition;
                        _controller.drag(delta, pan: true);
                      }
                    },
                    onPointerUp: (event) {
                      _sceneTouches.remove(event.pointer);
                      if (_touchPickPress?.pointer == event.pointer) {
                        final finger = event.localPosition;
                        final aim = _touchAim.value == null
                            ? null
                            : _touchAimPoint(finger, size);
                        _cancelTouchPick();
                        if (aim == null && widget.onPointPlaced == null) {
                          widget.onSceneTap?.call(finger, null);
                        } else if (aim != null) {
                          pickAt(aim);
                        }
                      }
                      if (_mousePointer == event.pointer) {
                        _mousePointer = null;
                        _mousePosition = null;
                        setState(() {
                          _interacting = false;
                          _revision++;
                        });
                        _scheduleFrame();
                      }
                    },
                    onPointerCancel: (event) {
                      if (_sceneTouches.remove(event.pointer)) {
                        _cancelTouchPick();
                      }
                      _mousePointer = null;
                      _mousePosition = null;
                      setState(() {
                        _interacting = false;
                        _revision++;
                      });
                      _scheduleFrame();
                      _lastFocal = null;
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onDoubleTap: widget.onPointPlaced != null
                          ? null
                          : () {
                              if (_touchAim.value == null) _controller.reset();
                            },
                      onTapUp:
                          widget.onSceneTap == null &&
                              widget.onPointPlaced == null
                          ? null
                          : (details) {
                              if (_precisionTouch &&
                                  details.kind == PointerDeviceKind.touch) {
                                return;
                              }
                              pickAt(details.localPosition);
                            },
                      onScaleStart: (details) {
                        _lastFocal = details.localFocalPoint;
                        _pointerCount = details.pointerCount;
                        _baseZoom = _controller.camera.zoom;
                        setState(() {
                          _interacting = true;
                          _revision++;
                        });
                        _scheduleFrame();
                      },
                      onScaleUpdate: (details) {
                        if (_mousePointer != null) return;
                        final delta =
                            details.localFocalPoint -
                            (_lastFocal ?? details.localFocalPoint);
                        _lastFocal = details.localFocalPoint;
                        if (_pointerCount != details.pointerCount) {
                          _pointerCount = details.pointerCount;
                          _baseZoom = _controller.camera.zoom / details.scale;
                          return;
                        }
                        if (_touchAim.value != null) return;
                        if (details.pointerCount > 1 &&
                            !_controller.camera.isFlyMode) {
                          _controller.scale(_baseZoom * details.scale, delta);
                        } else {
                          _controller.drag(delta, pan: _modifierPan);
                        }
                      },
                      onScaleEnd: (_) {
                        _lastFocal = null;
                        setState(() {
                          _interacting = false;
                          _revision++;
                        });
                        _scheduleFrame();
                      },
                      child: CustomPaint(
                        size: size,
                        painter: Cad3DMeshPainter(
                          mesh: widget.mesh,
                          camera: renderedCamera,
                          shadingMode: widget.shadingMode,
                          theme: widget.theme,
                          showGrid: widget.showGrid,
                          overlayOnly: _useGpu && _gpuReady,
                          customModelColor: widget.modelColor,
                          isInteracting: _interacting,
                          gpuImage: useFrame ? _frame : null,
                          textureImages: _textureImages,
                          selectedTriangles: widget.selectedTriangles,
                          selectionColor: widget.selectionColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.annotationPainter case final painter?)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: painter(projection)),
                  ),
                ),
              if (_precisionTouch)
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: ValueListenableBuilder<Offset?>(
                        valueListenable: _touchAim,
                        builder: (_, finger, _) {
                          if (finger == null) return const SizedBox.shrink();
                          final aim = _touchAimPoint(finger, size);
                          final target = widget.onPointPlaced == null
                              ? null
                              : placementAt(aim);
                          return CustomPaint(
                            key: const ValueKey('cad-3d-touch-pick-aim'),
                            painter: _Cad3DTouchAimPainter(
                              finger,
                              target?.position ?? aim,
                              widget.selectionColor,
                              snapped: target?.onEdge ?? false,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              if (widget.showControls)
                Positioned(
                  top: widget.controlsTop,
                  right: 12,
                  child: Material(
                    color: widget.theme.background.withValues(alpha: .94),
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final mode in Cad3DInteractionMode.values)
                          IconButton(
                            key: ValueKey('cad-3d-${mode.name}'),
                            tooltip: switch (mode) {
                              Cad3DInteractionMode.orbit => l10n.cad3dOrbit,
                              Cad3DInteractionMode.pan => l10n.cad3dPan,
                              Cad3DInteractionMode.fly => l10n.cad3dWalk,
                            },
                            icon: AppIcon(mode.iconId),
                            color: _controller.mode == mode
                                ? const Color(0xFF38BDF8)
                                : (widget.theme.isDark
                                      ? Colors.white70
                                      : Colors.black54),
                            onPressed: () => _controller.setMode(mode),
                          ),
                        IconButton(
                          key: const ValueKey('cad-3d-reset'),
                          tooltip: l10n.centerView,
                          icon: const AppIcon(AppIconId.fitView),
                          onPressed: _controller.reset,
                        ),
                      ],
                    ),
                  ),
                ),
              if (_controller.mode == Cad3DInteractionMode.fly)
                Positioned(
                  bottom: 24,
                  left: 20,
                  child: Cad3DVirtualJoystick(
                    key: const ValueKey('cad-3d-joystick'),
                    radius: size.shortestSide < 400 ? 48 : 60,
                    knobRadius: 22,
                    isDark: widget.theme.isDark,
                    onDirectionChanged: _joystick,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Cad3DTouchAimPainter extends CustomPainter {
  final Offset finger;
  final Offset tip;
  final Color color;
  final bool snapped;

  const _Cad3DTouchAimPainter(
    this.finger,
    this.tip,
    this.color, {
    this.snapped = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    BimPointerMarks.touchAndStem(canvas, finger, tip, color);
    if (snapped) {
      canvas.drawCircle(
        tip,
        7,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_Cad3DTouchAimPainter oldDelegate) =>
      finger != oldDelegate.finger ||
      tip != oldDelegate.tip ||
      color != oldDelegate.color ||
      snapped != oldDelegate.snapped;
}
