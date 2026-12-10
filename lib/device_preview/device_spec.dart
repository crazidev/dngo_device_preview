import 'package:dartnative/dartnative.dart';

/// Device form-factor category, modeled after `device_preview` 3.0's catalog.
enum DeviceCategory { phone, tablet, foldable, desktop, freeform }

/// Simulated target operating system platform.
enum SimulatedPlatform { ios, android, macos }

/// Physical screen cutout / top hardware feature.
enum ScreenCutout { dynamicIsland, notch, punchHole, none }

/// Simulated device orientation.
enum PreviewOrientation { portrait, landscape }

/// Specification for a simulated hardware device.
///
/// Metrics (logical screen size, pixel ratio, per-orientation safe areas,
/// corner radii, and keyboard heights) are ported from
/// `aloisdeniel/flutter_device_preview`'s `device_specs` catalog.
class DeviceSpec {
  const DeviceSpec({
    required this.id,
    required this.name,
    required this.shortName,
    required this.manufacturer,
    required this.category,
    required this.platform,
    required this.screenSize,
    required this.pixelRatio,
    required this.portraitSafeArea,
    required this.landscapeSafeArea,
    required this.cornerRadius,
    required this.cutout,
    required this.portraitKeyboardHeight,
    required this.landscapeKeyboardHeight,
    this.hasHomeButton = false,
    this.hasFoldHinge = false,
    this.frameColor = const Color(0xFF1C1C1E),
    this.bezelWidth = 10.0,
  });

  final String id;
  final String name;
  final String shortName;
  final String manufacturer;
  final DeviceCategory category;
  final SimulatedPlatform platform;
  final Size screenSize;
  final double pixelRatio;
  final EdgeInsets portraitSafeArea;
  final EdgeInsets landscapeSafeArea;
  final double cornerRadius;
  final ScreenCutout cutout;
  final double portraitKeyboardHeight;
  final double landscapeKeyboardHeight;
  final bool hasHomeButton;
  final bool hasFoldHinge;
  final Color frameColor;
  final double bezelWidth;

  bool get isFreeform => category == DeviceCategory.freeform;
  bool get isDesktop => category == DeviceCategory.desktop;

  String get platformLabel => switch (platform) {
    SimulatedPlatform.ios => 'iOS',
    SimulatedPlatform.android => 'Android',
    SimulatedPlatform.macos => 'macOS',
  };

  String get categoryLabel => switch (category) {
    DeviceCategory.phone => 'Phone',
    DeviceCategory.tablet => 'Tablet',
    DeviceCategory.foldable => 'Foldable',
    DeviceCategory.desktop => 'Desktop',
    DeviceCategory.freeform => 'Freeform',
  };
}

/// Built-in device catalog ported from `device_preview` 3.0 `device_specs`.
abstract final class DeviceCatalog {
  static const iPhone17Pro = DeviceSpec(
    id: 'apple-iphone-17-pro',
    name: 'iPhone 17 Pro',
    shortName: '17 Pro',
    manufacturer: 'Apple',
    category: DeviceCategory.phone,
    platform: SimulatedPlatform.ios,
    screenSize: Size(402, 874),
    pixelRatio: 3.0,
    portraitSafeArea: EdgeInsets.only(top: 62, bottom: 34),
    landscapeSafeArea: EdgeInsets.only(left: 62, right: 62, bottom: 21),
    cornerRadius: 55,
    cutout: ScreenCutout.dynamicIsland,
    portraitKeyboardHeight: 336,
    landscapeKeyboardHeight: 226,
    frameColor: Color(0xFF2C2C2E),
    bezelWidth: 11,
  );

  static const iPhone16ProMax = DeviceSpec(
    id: 'apple-iphone-16-pro-max',
    name: 'iPhone 16 Pro Max',
    shortName: '16 Pro Max',
    manufacturer: 'Apple',
    category: DeviceCategory.phone,
    platform: SimulatedPlatform.ios,
    screenSize: Size(440, 956),
    pixelRatio: 3.0,
    portraitSafeArea: EdgeInsets.only(top: 62, bottom: 34),
    landscapeSafeArea: EdgeInsets.only(left: 62, right: 62, bottom: 21),
    cornerRadius: 55,
    cutout: ScreenCutout.dynamicIsland,
    portraitKeyboardHeight: 346,
    landscapeKeyboardHeight: 232,
    frameColor: Color(0xFF3A3632),
    bezelWidth: 11,
  );

  static const iPhone16 = DeviceSpec(
    id: 'apple-iphone-16',
    name: 'iPhone 16',
    shortName: 'iPhone 16',
    manufacturer: 'Apple',
    category: DeviceCategory.phone,
    platform: SimulatedPlatform.ios,
    screenSize: Size(393, 852),
    pixelRatio: 3.0,
    portraitSafeArea: EdgeInsets.only(top: 59, bottom: 34),
    landscapeSafeArea: EdgeInsets.only(left: 59, right: 59, bottom: 21),
    cornerRadius: 52,
    cutout: ScreenCutout.dynamicIsland,
    portraitKeyboardHeight: 336,
    landscapeKeyboardHeight: 226,
    frameColor: Color(0xFF1F242D),
    bezelWidth: 10,
  );

  static const iPhoneAir = DeviceSpec(
    id: 'apple-iphone-air',
    name: 'iPhone Air',
    shortName: 'iPhone Air',
    manufacturer: 'Apple',
    category: DeviceCategory.phone,
    platform: SimulatedPlatform.ios,
    screenSize: Size(420, 912),
    pixelRatio: 3.0,
    portraitSafeArea: EdgeInsets.only(top: 62, bottom: 34),
    landscapeSafeArea: EdgeInsets.only(left: 62, right: 62, bottom: 21),
    cornerRadius: 54,
    cutout: ScreenCutout.dynamicIsland,
    portraitKeyboardHeight: 340,
    landscapeKeyboardHeight: 228,
    frameColor: Color(0xFF48484A),
    bezelWidth: 9,
  );

  static const iPhoneSE3 = DeviceSpec(
    id: 'apple-iphone-se-3',
    name: 'iPhone SE (3rd gen)',
    shortName: 'iPhone SE',
    manufacturer: 'Apple',
    category: DeviceCategory.phone,
    platform: SimulatedPlatform.ios,
    screenSize: Size(375, 667),
    pixelRatio: 2.0,
    portraitSafeArea: EdgeInsets.only(top: 20, bottom: 0),
    landscapeSafeArea: EdgeInsets.zero,
    cornerRadius: 6,
    cutout: ScreenCutout.none,
    hasHomeButton: true,
    portraitKeyboardHeight: 260,
    landscapeKeyboardHeight: 198,
    frameColor: Color(0xFF1C1C1E),
    bezelWidth: 14,
  );

  static const iPadMini = DeviceSpec(
    id: 'apple-ipad-mini',
    name: 'iPad mini',
    shortName: 'iPad mini',
    manufacturer: 'Apple',
    category: DeviceCategory.tablet,
    platform: SimulatedPlatform.ios,
    screenSize: Size(744, 1133),
    pixelRatio: 2.0,
    portraitSafeArea: EdgeInsets.only(top: 24, bottom: 20),
    landscapeSafeArea: EdgeInsets.only(top: 24, bottom: 20),
    cornerRadius: 24,
    cutout: ScreenCutout.none,
    portraitKeyboardHeight: 312,
    landscapeKeyboardHeight: 356,
    frameColor: Color(0xFF2C2C2E),
    bezelWidth: 16,
  );

  static const iPadPro11 = DeviceSpec(
    id: 'apple-ipad-pro-11-m4',
    name: 'iPad Pro 11" (M4)',
    shortName: 'iPad Pro 11"',
    manufacturer: 'Apple',
    category: DeviceCategory.tablet,
    platform: SimulatedPlatform.ios,
    screenSize: Size(834, 1210),
    pixelRatio: 2.0,
    portraitSafeArea: EdgeInsets.only(top: 24, bottom: 20),
    landscapeSafeArea: EdgeInsets.only(top: 24, bottom: 20),
    cornerRadius: 22,
    cutout: ScreenCutout.none,
    portraitKeyboardHeight: 340,
    landscapeKeyboardHeight: 428,
    frameColor: Color(0xFF252528),
    bezelWidth: 16,
  );

  static const pixel10 = DeviceSpec(
    id: 'google-pixel-10',
    name: 'Google Pixel 10',
    shortName: 'Pixel 10',
    manufacturer: 'Google',
    category: DeviceCategory.phone,
    platform: SimulatedPlatform.android,
    screenSize: Size(412, 915),
    pixelRatio: 2.625,
    portraitSafeArea: EdgeInsets.only(top: 42, bottom: 24),
    landscapeSafeArea: EdgeInsets.only(left: 42, right: 42, bottom: 16),
    cornerRadius: 42,
    cutout: ScreenCutout.punchHole,
    portraitKeyboardHeight: 316,
    landscapeKeyboardHeight: 214,
    frameColor: Color(0xFF242629),
    bezelWidth: 10,
  );

  static const pixel10ProFold = DeviceSpec(
    id: 'google-pixel-10-pro-fold',
    name: 'Pixel 10 Pro Fold',
    shortName: 'Pixel Fold',
    manufacturer: 'Google',
    category: DeviceCategory.foldable,
    platform: SimulatedPlatform.android,
    screenSize: Size(701, 841),
    pixelRatio: 2.625,
    portraitSafeArea: EdgeInsets.only(top: 32, bottom: 24),
    landscapeSafeArea: EdgeInsets.only(top: 32, bottom: 24),
    cornerRadius: 24,
    cutout: ScreenCutout.punchHole,
    hasFoldHinge: true,
    portraitKeyboardHeight: 300,
    landscapeKeyboardHeight: 280,
    frameColor: Color(0xFF2A2C30),
    bezelWidth: 14,
  );

  static const galaxyS25 = DeviceSpec(
    id: 'samsung-galaxy-s25',
    name: 'Samsung Galaxy S25',
    shortName: 'Galaxy S25',
    manufacturer: 'Samsung',
    category: DeviceCategory.phone,
    platform: SimulatedPlatform.android,
    screenSize: Size(360, 780),
    pixelRatio: 3.0,
    portraitSafeArea: EdgeInsets.only(top: 36, bottom: 20),
    landscapeSafeArea: EdgeInsets.only(left: 36, right: 36, bottom: 14),
    cornerRadius: 38,
    cutout: ScreenCutout.punchHole,
    portraitKeyboardHeight: 304,
    landscapeKeyboardHeight: 210,
    frameColor: Color(0xFF1D222B),
    bezelWidth: 9,
  );

  static const desktopSmall = DeviceSpec(
    id: 'desktop-small',
    name: 'Desktop (1024×720)',
    shortName: '1024×720',
    manufacturer: 'Responsive',
    category: DeviceCategory.desktop,
    platform: SimulatedPlatform.macos,
    screenSize: Size(1024, 720),
    pixelRatio: 2.0,
    portraitSafeArea: EdgeInsets.only(top: 28),
    landscapeSafeArea: EdgeInsets.only(top: 28),
    cornerRadius: 12,
    cutout: ScreenCutout.none,
    portraitKeyboardHeight: 0,
    landscapeKeyboardHeight: 0,
    frameColor: Color(0xFF2B2B2E),
    bezelWidth: 8,
  );

  static const macbook13 = DeviceSpec(
    id: 'macbook-13',
    name: 'MacBook 13" (Full Screen)',
    shortName: 'MacBook 13"',
    manufacturer: 'Apple',
    category: DeviceCategory.desktop,
    platform: SimulatedPlatform.macos,
    screenSize: Size(1280, 800),
    pixelRatio: 2.0,
    portraitSafeArea: EdgeInsets.zero,
    landscapeSafeArea: EdgeInsets.zero,
    cornerRadius: 12,
    cutout: ScreenCutout.none,
    portraitKeyboardHeight: 0,
    landscapeKeyboardHeight: 0,
    frameColor: Color(0xFF1D1D1F),
    bezelWidth: 10,
  );

  static const macbook15 = DeviceSpec(
    id: 'macbook-15',
    name: 'MacBook 15" (Full Screen)',
    shortName: 'MacBook 15"',
    manufacturer: 'Apple',
    category: DeviceCategory.desktop,
    platform: SimulatedPlatform.macos,
    screenSize: Size(1440, 900),
    pixelRatio: 2.0,
    portraitSafeArea: EdgeInsets.zero,
    landscapeSafeArea: EdgeInsets.zero,
    cornerRadius: 12,
    cutout: ScreenCutout.none,
    portraitKeyboardHeight: 0,
    landscapeKeyboardHeight: 0,
    frameColor: Color(0xFF1D1D1F),
    bezelWidth: 10,
  );

  static const freeform = DeviceSpec(
    id: 'freeform',
    name: 'Freeform Viewport',
    shortName: 'Freeform',
    manufacturer: 'Custom',
    category: DeviceCategory.freeform,
    platform: SimulatedPlatform.ios,
    screenSize: Size(390, 844),
    pixelRatio: 3.0,
    portraitSafeArea: EdgeInsets.only(top: 47, bottom: 34),
    landscapeSafeArea: EdgeInsets.only(left: 47, right: 47, bottom: 21),
    cornerRadius: 28,
    cutout: ScreenCutout.none,
    portraitKeyboardHeight: 320,
    landscapeKeyboardHeight: 220,
    frameColor: Color(0xFF2C2C2E),
    bezelWidth: 8,
  );

  static const List<DeviceSpec> all = [
    iPhone17Pro,
    iPhone16ProMax,
    iPhone16,
    iPhoneAir,
    iPhoneSE3,
    iPadMini,
    iPadPro11,
    pixel10,
    pixel10ProFold,
    galaxyS25,
    desktopSmall,
    macbook13,
    macbook15,
    freeform,
  ];

  /// Quick-switch favorites shown directly in the bottom inspector bar.
  static const List<DeviceSpec> quickPicks = [
    iPhone17Pro,
    iPhoneSE3,
    iPadMini,
    pixel10,
    pixel10ProFold,
    freeform,
  ];
}
