import 'package:dartnative/dartnative.dart';

import 'device_preview_state.dart';
import 'device_spec.dart';

/// Immutable snapshot of all simulated device characteristics.
///
/// Mirrors `MediaQueryData` + `device_preview` 3.0's simulated platform traits
/// so any screen mounted inside [DevicePreviewScope] adapts responsively.
class SimulatedMediaData {
  const SimulatedMediaData({
    required this.device,
    required this.size,
    required this.devicePixelRatio,
    required this.padding,
    required this.viewInsets,
    required this.orientation,
    required this.brightness,
    required this.textScaleFactor,
    required this.boldText,
    required this.highContrast,
    required this.disableAnimations,
    required this.locale,
    required this.breakpoint,
  });

  final DeviceSpec device;
  final Size size;
  final double devicePixelRatio;
  final EdgeInsets padding;
  final EdgeInsets viewInsets;
  final PreviewOrientation orientation;
  final Brightness brightness;
  final double textScaleFactor;
  final bool boldText;
  final bool highContrast;
  final bool disableAnimations;
  final PreviewLocale locale;
  final ResponsiveBreakpoint breakpoint;

  bool get isDark => brightness == Brightness.dark;
  bool get isRtl => locale.isRtl;
  bool get isKeyboardOpen => viewInsets.bottom > 0;
  SimulatedPlatform get platform => device.platform;

  /// Scales a font size according to the simulated [textScaleFactor].
  double scaleFont(double baseSize) => baseSize * textScaleFactor;

  /// Resolves a font weight, bumping weight when [boldText] is enabled.
  FontWeight resolveWeight(FontWeight base) {
    if (!boldText) return base;
    if (base == FontWeight.w400 || base == FontWeight.normal) {
      return FontWeight.w600;
    }
    if (base == FontWeight.w500) return FontWeight.w700;
    return FontWeight.w800;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SimulatedMediaData &&
        other.device.id == device.id &&
        other.size == size &&
        other.devicePixelRatio == devicePixelRatio &&
        other.padding == padding &&
        other.viewInsets == viewInsets &&
        other.orientation == orientation &&
        other.brightness == brightness &&
        other.textScaleFactor == textScaleFactor &&
        other.boldText == boldText &&
        other.highContrast == highContrast &&
        other.disableAnimations == disableAnimations &&
        other.locale.code == locale.code;
  }

  @override
  int get hashCode => Object.hash(
    device.id,
    size,
    devicePixelRatio,
    padding,
    viewInsets,
    orientation,
    brightness,
    textScaleFactor,
    boldText,
    highContrast,
    disableAnimations,
    locale.code,
  );
}

/// InheritedWidget that exposes [SimulatedMediaData] to every widget inside
/// the simulated device viewport — the DartNative equivalent of
/// `device_preview`'s simulated `MediaQuery` boundary.
class DevicePreviewScope extends InheritedWidget {
  const DevicePreviewScope({
    super.key,
    required this.data,
    required this.controller,
    required super.child,
  });

  final SimulatedMediaData data;
  final DevicePreviewController controller;

  static SimulatedMediaData of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<DevicePreviewScope>();
    assert(scope != null, 'No DevicePreviewScope found in widget tree.');
    return scope!.data;
  }

  static DevicePreviewController controllerOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<DevicePreviewScope>();
    assert(scope != null, 'No DevicePreviewScope found in widget tree.');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(DevicePreviewScope oldWidget) =>
      data != oldWidget.data;
}
