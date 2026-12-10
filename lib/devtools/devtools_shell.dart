import 'package:dartnative/dartnative.dart';
import 'package:native_bottomsheet/native_bottomsheet.dart';

import '../demo_app/preview_demo_app.dart';
import '../device_preview/device_frame.dart';
import '../device_preview/device_preview_state.dart';
import 'device_picker_sheet.dart';
import 'inspector_controls.dart';
import 'studio_theme.dart';

/// Main iOS-first **Device Preview Studio** screen.
///
/// Uses `native_bottomsheet` (`UISheetPresentationController` on iOS / M3 sheet
/// on Android) for the persistent bottom DevTool with **Small**, **Medium**,
/// and **Large** detents:
/// - **Small (`96 pt`)**: Compact quick-action bar; the simulated device canvas
///   expands to fill the remaining screen height.
/// - **Medium (`50%`)**: 5-tab Inspector Control Deck; canvas sits cleanly in
///   the upper half with full touch interaction (`largestUndimmedDetent`).
/// - **Large (Full)**: Expanded Inspector Studio with live `MediaQuery`
///   telemetry strip and full scrollable controls.
class DevicePreviewStudioScreen extends StatefulWidget {
  const DevicePreviewStudioScreen({
    super.key,
    required this.controller,
    this.child = const PreviewDemoApp(),
  });

  final DevicePreviewController controller;
  final Widget child;

  @override
  State<DevicePreviewStudioScreen> createState() =>
      _DevicePreviewStudioScreenState();
}

class _DevicePreviewStudioScreenState extends State<DevicePreviewStudioScreen> {
  static const DNSheetDetent _smallDetent = DNSheetDetent.pixels(96);
  static const List<DNSheetDetent> _sheetDetents = [
    _smallDetent,
    DNSheetDetent.medium,
    DNSheetDetent.large,
  ];

  DNSheetController? _sheetController;
  bool _sheetPresented = false;
  bool _toolbarExpanded = false;

  @override
  void initState() {
    super.initState();
  }

  void _presentDevToolSheet() {
    if (!mounted || _sheetPresented) return;
    setState(() {
      _sheetPresented = true;
    });
    final palette = widget.controller.studioDarkMode.value
        ? StudioPalette.dark
        : StudioPalette.light;

    _sheetController = showBottomSheet(
      context,
      detents: _sheetDetents,
      initialDetent: _detentFor(widget.controller.sheetDetent.value),
      showGrabber: true,
      cornerRadius: 24,
      backgroundColor: palette.panelBg,
      isDismissable: true,
      scrollExpandsSheet: true,
      platformConfig: const DNSheetPlatformConfig(
        ios: DNSheetIOSConfig(
          largestUndimmedDetent: DNSheetDetent.medium,
          edgeAttachedInCompactHeight: true,
        ),
        android: DNSheetAndroidConfig(
          scrimOpacity: 0.0,
          shouldDismissOnBackPress: true,
          shouldDismissOnClickOutside: true,
        ),
      ),
      onDetentChanged: (detent) {
        widget.controller.sheetDetent.value = _mapDetent(detent);
      },
      onDismissed: () {
        if (!mounted) return;
        setState(() {
          _sheetPresented = false;
          _sheetController = null;
        });
      },
      builder: (sheetCtx, sheetCtrl) => _DevToolSheetHost(
        controller: widget.controller,
        onSnapDetent: _snapToDetent,
      ),
    );
  }

  DNSheetDetent _detentFor(DevToolDetent detent) => switch (detent) {
    DevToolDetent.small => _smallDetent,
    DevToolDetent.medium => DNSheetDetent.medium,
    DevToolDetent.large => DNSheetDetent.large,
  };

  DevToolDetent _mapDetent(DNSheetDetent detent) {
    if (detent == _smallDetent) return DevToolDetent.small;
    if (detent == DNSheetDetent.large) return DevToolDetent.large;
    return DevToolDetent.medium;
  }

  void _snapToDetent(DevToolDetent detent) {
    widget.controller.sheetDetent.value = detent;
    if (_sheetController == null || !_sheetController!.isVisible) {
      _sheetPresented = false;
      _presentDevToolSheet();
      return;
    }
    _sheetController!.snapTo(_detentFor(detent), animated: true);
  }

  void _openDeviceCatalog(StudioPalette palette) {
    // Collapse the DevTool sheet to Small so the Device Catalog sheet presents cleanly.
    _snapToDetent(DevToolDetent.small);
    showDevicePickerSheet(
      context,
      controller: widget.controller,
      palette: palette,
    );
  }

  @override
  void dispose() {
    _sheetController?.dismiss(animated: false);
    _sheetController = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final studioDark = controller.studioDarkMode.watch(context);
    final device = controller.selectedDevice.watch(context);
    final simBrightness = controller.brightness.watch(context);
    final detent = controller.sheetDetent.watch(context);
    controller.orientation.watch(context);
    controller.freeformWidth.watch(context);
    controller.freeformHeight.watch(context);

    // Sync simulated keyboard whenever the host phone keyboard rises/drops.
    final hostKbInset = MediaQuery.of(context).viewInsets.bottom;
    Future.microtask(() => controller.handleHostKeyboardInset(hostKbInset));

    final palette = studioDark ? StudioPalette.dark : StudioPalette.light;
    final size = controller.effectiveSize;
    final bp = controller.breakpoint;

    return Scaffold(
      brightness: palette.brightness,
      backgroundColor: palette.canvasBg,
      // Keep the studio anchored so phone keyboard overlays cleanly on top.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: palette.panelBg.withValues(alpha: 0.86),
        brightness: palette.brightness,
        centerTitle: false,
        title: _toolbarExpanded
            ? const SizedBox.shrink()
            : GestureDetector(
                onTap: () => _openDeviceCatalog(palette),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      device.shortName,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '${size.width.round()}×${size.height.round()} · @${device.pixelRatio.toStringAsFixed(0)}x · ${bp.name}',
                      style: TextStyle(
                        color: bp.color,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: GlassEffectContainer(
              borderRadius: BorderRadius.circular(20),
              interactive: true,
              style: GlassStyle.clear,
              brightness: palette.brightness,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeInOut,
                width: _toolbarExpanded ? 236.0 : 40.0,
                height: 40.0,
                child: _toolbarExpanded
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _ToolbarIconSlot(
                            icon: CupertinoIcons.keyboard,
                            color: palette.textPrimary,
                            onTap: () => controller.toggleKeyboard(),
                          ),
                          _ToolbarIconSlot(
                            icon: CupertinoIcons.rotate_right,
                            color: palette.textPrimary,
                            onTap: controller.toggleOrientation,
                          ),
                          _ToolbarIconSlot(
                            icon: simBrightness == Brightness.dark
                                ? CupertinoIcons.sun_max_fill
                                : CupertinoIcons.moon_fill,
                            color: palette.textPrimary,
                            onTap: controller.toggleBrightness,
                          ),
                          _ToolbarIconSlot(
                            icon: CupertinoIcons.slider_horizontal_3,
                            color: palette.accent,
                            onTap: () {
                              if (!_sheetPresented ||
                                  _sheetController == null ||
                                  !_sheetController!.isVisible) {
                                widget.controller.sheetDetent.value =
                                    DevToolDetent.medium;
                                _presentDevToolSheet();
                              } else {
                                final next = detent == DevToolDetent.small
                                    ? DevToolDetent.medium
                                    : DevToolDetent.small;
                                _snapToDetent(next);
                              }
                            },
                          ),
                          Container(
                            width: 1,
                            height: 18,
                            color: palette.hairline,
                          ),
                          _ToolbarIconSlot(
                            icon: CupertinoIcons.xmark,
                            color: palette.textSecondary,
                            onTap: () => setState(() => _toolbarExpanded = false),
                          ),
                        ],
                      )
                    : _ToolbarIconSlot(
                        icon: CupertinoIcons.ellipsis,
                        color: palette.textPrimary,
                        onTap: () => setState(() => _toolbarExpanded = true),
                      ),
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (ctx, constraints) {
          // Reserve only the active native bottom sheet's height so that when
          // the DevTool is hidden or collapsed, the canvas expands to fill
          // the remaining height.
          final double sheetReservedBottom = !_sheetPresented
              ? 0.0
              : switch (detent) {
                  DevToolDetent.small => 108.0,
                  DevToolDetent.medium => constraints.maxHeight * 0.47,
                  DevToolDetent.large => 108.0,
                };

          // Using Column + Expanded gives _PreviewDisplayStage an exact
          // definite height in Yoga so the device viewport & zoom pill render
          // at full size and smoothly expand when the sheet collapses.
          return SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: Column(
              children: [
                Expanded(
                  child: _PreviewDisplayStage(
                    controller: controller,
                    palette: palette,
                    child: widget.child,
                  ),
                ),
                SizedBox(height: sheetReservedBottom),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Reactive host inside the native bottom sheet so theme & keyboard inset
/// updates stay live inside `UISheetPresentationController`.
class _DevToolSheetHost extends StatelessWidget {
  const _DevToolSheetHost({
    required this.controller,
    required this.onSnapDetent,
  });

  final DevicePreviewController controller;
  final void Function(DevToolDetent detent) onSnapDetent;

  @override
  Widget build(BuildContext context) {
    final studioDark = controller.studioDarkMode.watch(context);
    final palette = studioDark ? StudioPalette.dark : StudioPalette.light;
    final hostKbInset = MediaQuery.of(context).viewInsets.bottom;

    return InspectorControlDeck(
      controller: controller,
      palette: palette,
      isBottomDock: true,
      bottomScrollInset: hostKbInset,
      onSnapDetent: onSnapDetent,
    );
  }
}

/// Centered, auto-scaled device stage with viewport dimension rulers and
/// floating iOS 26 Liquid Glass telemetry & zoom pills.
class _PreviewDisplayStage extends StatelessWidget {
  const _PreviewDisplayStage({
    required this.controller,
    required this.palette,
    required this.child,
  });

  final DevicePreviewController controller;
  final StudioPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final showRulers = controller.showRulers.watch(context);
    final zoom = controller.zoomMode.watch(context);
    final canvasZoom = controller.canvasZoom.watch(context);
    final zoomResetNonce = controller.canvasZoomResetNonce.watch(context);
    final kbUp = controller.keyboardVisible.watch(context);
    controller.showSafariAccessoryBar.watch(context);
    final device = controller.selectedDevice.watch(context);
    controller.orientation.watch(context);
    controller.freeformWidth.watch(context);
    controller.freeformHeight.watch(context);

    final size = controller.effectiveSize;
    final bp = controller.breakpoint;
    final kbHeight = controller.effectiveTotalKeyboardInset;

    final framedDevice = SimulatedDeviceFrame(
      controller: controller,
      child: child,
    );

    Widget stageChild;
    if (zoom == ZoomMode.actual100) {
      stageChild = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: framedDevice,
        ),
      );
    } else {
      final baseFactor = zoom == ZoomMode.zoom75 ? 0.78 : 1.0;
      stageChild = Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Center(
          child: FractionallySizedBox(
            widthFactor: baseFactor,
            heightFactor: baseFactor,
            child: FittedBox(fit: BoxFit.contain, child: framedDevice),
          ),
        ),
      );
    }

    // Pinch-to-zoom & pan canvas (native UIScrollView / InteractiveViewer)
    // combined with programmatic zoom controls (50%–300%).
    final zoomableCanvas = LayoutBuilder(
      builder: (ctx, constraints) {
        final scaledContent = canvasZoom > 1.0
            ? SizedBox(
                width: constraints.maxWidth * canvasZoom,
                height: constraints.maxHeight * canvasZoom,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                    child: stageChild,
                  ),
                ),
              )
            : Transform.scale(scale: canvasZoom, child: stageChild);

        final zoomLocked = controller.lockCanvasZoom.watch(context);
        return InteractiveViewer(
          key: ValueKey('canvas-iv-$zoomResetNonce'),
          minScale: 0.5,
          maxScale: 4.0,
          panEnabled: true,
          scaleEnabled: !zoomLocked,
          constrained: canvasZoom <= 1.0,
          child: scaledContent,
        );
      },
    );

    return Container(
      color: palette.canvasBg,
      child: Column(
        children: [
          // Top compact telemetry & ruler bar removed
          if (false)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  studioGlassPill(
                    palette: palette,
                    interactive: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: bp.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${size.width.round()} × ${size.height.round()} pt · @${device.pixelRatio}x · ${bp.name}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (kbUp)
                    GestureDetector(
                      onTap: () => controller.toggleKeyboard(false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: palette.warning.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: palette.warning.withValues(alpha: 0.45),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.keyboard,
                              size: 12,
                              color: palette.warning,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'KB ${kbHeight.round()}pt',
                              style: TextStyle(
                                color: palette.warning,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          // Main Zoomable Device Viewport + Floating Zoom Pill
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: zoomableCanvas),
                Positioned(
                  right: 12,
                  bottom: 10,
                  child: studioGlassPill(
                    palette: palette,
                    interactive: false,
                    radius: 18,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => controller.lockCanvasZoom.value =
                              !controller.lockCanvasZoom.value,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            child: Icon(
                              controller.lockCanvasZoom.watch(context)
                                  ? CupertinoIcons.lock_fill
                                  : CupertinoIcons.lock_open_fill,
                              size: 13,
                              color: controller.lockCanvasZoom.watch(context)
                                  ? palette.accent
                                  : palette.textSecondary,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: controller.zoomOut,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            child: Icon(
                              CupertinoIcons.minus,
                              size: 14,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: controller.resetCanvasZoom,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: canvasZoom != 1.0
                                  ? palette.accentTint
                                  : const Color(0x00000000),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${(canvasZoom * 100).round()}%',
                              style: TextStyle(
                                color: canvasZoom != 1.0
                                    ? palette.accent
                                    : palette.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: controller.zoomIn,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            child: Icon(
                              CupertinoIcons.plus,
                              size: 14,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolbarIconSlot extends StatelessWidget {
  const _ToolbarIconSlot({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 38,
        height: 40,
        child: Center(
          child: Icon(icon, size: 19, color: color),
        ),
      ),
    );
  }
}
