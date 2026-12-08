import 'package:dartnative/dartnative.dart';

import 'device_preview_scope.dart';
import 'device_preview_state.dart';
import 'device_spec.dart';
import 'native_keyboard_emulator.dart';

/// Renders the simulated device hardware frame, clipped screen surface,
/// system chrome (Dynamic Island / status bar / home indicator / fold hinge),
/// the interactive [NativeKeyboardEmulator], and responsive DevTool overlays.
class SimulatedDeviceFrame extends StatelessWidget {
  const SimulatedDeviceFrame({
    super.key,
    required this.controller,
    required this.child,
  });

  final DevicePreviewController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final device = controller.selectedDevice.watch(context);
    final orientation = controller.orientation.watch(context);
    final brightness = controller.brightness.watch(context);
    final textScale = controller.textScaleFactor.watch(context);
    final boldText = controller.boldText.watch(context);
    final highContrast = controller.highContrast.watch(context);
    final disableAnimations = controller.disableAnimations.watch(context);
    final locale = controller.locale.watch(context);
    final showFrame = controller.showFrame.watch(context);
    final showSafeAreas = controller.showSafeAreas.watch(context);
    final showGrid = controller.showGrid.watch(context);
    final keyboardVisible = controller.keyboardVisible.watch(context);
    final keyboardStyle = controller.keyboardStyle.watch(context);
    final showSafariBar = controller.showSafariAccessoryBar.watch(context);
    // Watch freeform dimensions so resizing updates live.
    controller.freeformWidth.watch(context);
    controller.freeformHeight.watch(context);

    final size = controller.effectiveSize;
    final safeArea = controller.effectiveSafeArea;
    final keyboardHeight = controller.effectiveKeyboardHeight;
    final totalKeyboardInset = controller.effectiveTotalKeyboardInset;
    final breakpoint = controller.breakpoint;
    final kbPlatform = controller.effectiveKeyboardPlatform;

    final simData = SimulatedMediaData(
      device: device,
      size: size,
      devicePixelRatio: device.pixelRatio,
      padding: safeArea,
      viewInsets: EdgeInsets.only(bottom: totalKeyboardInset),
      orientation: orientation,
      brightness: brightness,
      textScaleFactor: textScale,
      boldText: boldText,
      highContrast: highContrast,
      disableAnimations: disableAnimations,
      locale: locale,
      breakpoint: breakpoint,
    );

    final isDark = brightness == Brightness.dark;
    final screenRadius = showFrame ? device.cornerRadius : 12.0;
    final bezel = showFrame ? device.bezelWidth : 0.0;

    // Logical screen box containing the app, system chrome, keyboard, and overlays.
    final Widget screenSurface = ClipRRect(
      borderRadius: BorderRadius.circular(screenRadius),
      child: Container(
        width: size.width,
        height: size.height,
        color: isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7),
        child: DevicePreviewScope(
          data: simData,
          controller: controller,
          child: Stack(
            children: [
              // 1. The inspected app viewport
              Positioned.fill(child: child),

              // 2. Foldable hinge crease (e.g. Pixel 10 Pro Fold)
              if (device.hasFoldHinge)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 14,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0x00000000),
                              Color(0x28000000),
                              Color(0x14FFFFFF),
                              Color(0x28000000),
                              Color(0x00000000),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // 3. Responsive column grid overlay
              if (showGrid)
                Positioned.fill(
                  child: IgnorePointer(
                    child: _ResponsiveGridOverlay(
                      columns: breakpoint.columns,
                      color: breakpoint.color,
                    ),
                  ),
                ),

              // 4. Safe area & viewInsets inspector overlay
              if (showSafeAreas)
                Positioned.fill(
                  child: IgnorePointer(
                    child: _SafeAreaInspectorOverlay(
                      safeArea: safeArea,
                      keyboardHeight: totalKeyboardInset,
                    ),
                  ),
                ),

              // 5. Simulated OS Status Bar (top)
              if (!device.isDesktop)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: _SimulatedStatusBar(
                      device: device,
                      orientation: orientation,
                      isDark: isDark,
                      safeTop: safeArea.top,
                    ),
                  ),
                ),

              // 6. Emulated Native Software Keyboard
              //    - Docked full-width (+ optional Safari pill) on Phones
              //    - Draggable iPadOS Floating Keyboard on iPad / Foldable / Desktop
              if (keyboardVisible && keyboardHeight > 0)
                if (controller.isFloatingKeyboard)
                  Positioned(
                    right: controller.floatingOffset.watch(context).dx,
                    bottom: controller.floatingOffset.watch(context).dy,
                    child: GestureDetector(
                      onPanUpdate: (details) {
                        final cur = controller.floatingOffset.value;
                        final maxX = (size.width - 352.0 - 12.0).clamp(0.0, size.width);
                        final maxY = (size.height - keyboardHeight - 32.0).clamp(0.0, size.height);
                        controller.floatingOffset.value = Offset(
                          (cur.dx - details.delta.dx).clamp(12.0, maxX),
                          (cur.dy - details.delta.dy).clamp(16.0, maxY),
                        );
                      },
                      child: NativeKeyboardEmulator(
                        key: ValueKey(
                          'kb-float-${kbPlatform.name}-${keyboardStyle.name}',
                        ),
                        controller: controller,
                        platform: kbPlatform,
                        brightness: brightness,
                        viewportWidth: size.width,
                        keyboardHeight: keyboardHeight,
                        showSafariBar: false,
                        floating: true,
                      ),
                    ),
                  )
                else
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: NativeKeyboardEmulator(
                      key: ValueKey(
                        'kb-${kbPlatform.name}-${keyboardStyle.name}',
                      ),
                      controller: controller,
                      platform: kbPlatform,
                      brightness: brightness,
                      viewportWidth: size.width,
                      keyboardHeight: keyboardHeight,
                      showSafariBar: showSafariBar,
                      floating: false,
                    ),
                  ),

              // 7. System Home Indicator / Gesture Pill
              if (!device.isDesktop && !device.hasHomeButton)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 8,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        width: device.category == DeviceCategory.tablet
                            ? 220
                            : 134,
                        height: 5,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xCCFFFFFF)
                              : const Color(0xCC000000),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (!showFrame) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0x338E8E93), width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 28,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: screenSurface,
      );
    }

    // Physical hardware chassis with subtle metallic rim & classic SE home chin.
    final outerRadius = screenRadius + bezel;
    final extraTopChin = device.hasHomeButton ? 44.0 : 0.0;
    final extraBottomChin = device.hasHomeButton ? 52.0 : 0.0;

    return Container(
      padding: EdgeInsets.fromLTRB(
        bezel,
        bezel + extraTopChin,
        bezel,
        bezel + extraBottomChin,
      ),
      decoration: BoxDecoration(
        color: device.frameColor,
        borderRadius: BorderRadius.circular(outerRadius),
        border: Border.all(color: const Color(0x55FFFFFF), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x38000000),
            blurRadius: 36,
            offset: Offset(0, 18),
          ),
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          screenSurface,
          if (device.hasHomeButton)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x66FFFFFF), width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SimulatedStatusBar extends StatelessWidget {
  const _SimulatedStatusBar({
    required this.device,
    required this.orientation,
    required this.isDark,
    required this.safeTop,
  });

  final DeviceSpec device;
  final PreviewOrientation orientation;
  final bool isDark;
  final double safeTop;

  @override
  Widget build(BuildContext context) {
    final fg = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF111114);
    final isPortrait = orientation == PreviewOrientation.portrait;
    final barHeight = safeTop >= 44 ? safeTop : 28.0;

    return SizedBox(
      height: barHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '9:41',
              style: TextStyle(
                color: fg,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            if (isPortrait && device.cutout == ScreenCutout.dynamicIsland)
              Container(
                width: 120,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFF000000),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF1D273A),
                    ),
                  ),
                ),
              )
            else if (isPortrait && device.cutout == ScreenCutout.punchHole)
              Container(
                width: 14,
                height: 14,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF000000),
                ),
              )
            else
              const SizedBox(width: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.chart_bar_fill, size: 13, color: fg),
                const SizedBox(width: 5),
                Icon(CupertinoIcons.wifi, size: 14, color: fg),
                const SizedBox(width: 5),
                Icon(CupertinoIcons.battery_100, size: 18, color: fg),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SafeAreaInspectorOverlay extends StatelessWidget {
  const _SafeAreaInspectorOverlay({
    required this.safeArea,
    required this.keyboardHeight,
  });

  final EdgeInsets safeArea;
  final double keyboardHeight;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (safeArea.top > 0)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: safeArea.top,
            child: Container(
              color: const Color(0x380A84FF),
              alignment: Alignment.bottomCenter,
              padding: const EdgeInsets.only(bottom: 2),
              child: _InsetTag(
                label: 'safeTop ${safeArea.top.round()}pt',
                color: const Color(0xFF0A84FF),
              ),
            ),
          ),
        if (safeArea.bottom > 0 && keyboardHeight == 0)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: safeArea.bottom,
            child: Container(
              color: const Color(0x3830D158),
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 2),
              child: _InsetTag(
                label: 'safeBottom ${safeArea.bottom.round()}pt',
                color: const Color(0xFF248A3D),
              ),
            ),
          ),
        if (safeArea.left > 0)
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            width: safeArea.left,
            child: Container(color: const Color(0x330A84FF)),
          ),
        if (safeArea.right > 0)
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: safeArea.right,
            child: Container(color: const Color(0x330A84FF)),
          ),
        if (keyboardHeight > 0)
          Positioned(
            bottom: keyboardHeight,
            left: 0,
            right: 0,
            child: Container(height: 2, color: const Color(0xFFFF9F0A)),
          ),
        if (keyboardHeight > 0)
          Positioned(
            bottom: keyboardHeight + 6,
            right: 12,
            child: _InsetTag(
              label: 'viewInsets.bottom ${keyboardHeight.round()}pt',
              color: const Color(0xFFD97706),
            ),
          ),
      ],
    );
  }
}

class _InsetTag extends StatelessWidget {
  const _InsetTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ResponsiveGridOverlay extends StatelessWidget {
  const _ResponsiveGridOverlay({required this.columns, required this.color});

  final int columns;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (var i = 0; i < columns; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: Container(color: color.withValues(alpha: 0.12))),
          ],
        ],
      ),
    );
  }
}
