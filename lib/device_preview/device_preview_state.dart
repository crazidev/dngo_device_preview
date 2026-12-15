import 'dart:async';

import 'package:dartnative/dartnative.dart';

import '../devtools/network_format.dart';
import 'device_spec.dart';
import 'recent_url_preferences.dart';
import 'studio_preferences.dart';

/// Simulated locale option, including RTL support (Arabic).
class PreviewLocale {
  const PreviewLocale({
    required this.code,
    required this.label,
    required this.nativeName,
    this.isRtl = false,
  });

  final String code;
  final String label;
  final String nativeName;
  final bool isRtl;

  static const enUS = PreviewLocale(
    code: 'en_US',
    label: 'EN',
    nativeName: 'English (US)',
  );
  static const frFR = PreviewLocale(
    code: 'fr_FR',
    label: 'FR',
    nativeName: 'Français',
  );
  static const deDE = PreviewLocale(
    code: 'de_DE',
    label: 'DE',
    nativeName: 'Deutsch',
  );
  static const jaJP = PreviewLocale(
    code: 'ja_JP',
    label: 'JA',
    nativeName: '日本語',
  );
  static const esES = PreviewLocale(
    code: 'es_ES',
    label: 'ES',
    nativeName: 'Español',
  );
  static const arSA = PreviewLocale(
    code: 'ar_SA',
    label: 'AR · RTL',
    nativeName: 'العربية',
    isRtl: true,
  );

  static const List<PreviewLocale> all = [enUS, frFR, deDE, jaJP, esES, arSA];
}

/// Active virtual keyboard page.
enum KeyboardMode { alpha, numeric, emoji }

/// Override the emulated keyboard's platform look, or follow the active device.
enum KeyboardStyleMode { auto, ios, gboardIos, android }

/// Viewport scaling strategy in the preview stage.
enum ZoomMode { fit, actual100, zoom75 }

/// Active inspector control deck tab.
enum InspectorTab { device, keyboard, display, network, a11y, inspect }

/// Current detent of the native DevTool bottom sheet.
enum DevToolDetent { small, medium, large }

/// Built-in demo screens available inside the simulated viewport.
enum DemoScreenId { web, messages, store, checkout, typeScale }

/// Responsive layout breakpoint classification for the active viewport width.
class ResponsiveBreakpoint {
  const ResponsiveBreakpoint(this.name, this.columns, this.color);

  final String name;
  final int columns;
  final Color color;

  static ResponsiveBreakpoint fromWidth(double width) {
    if (width < 390) {
      return const ResponsiveBreakpoint('XS · Compact', 4, Color(0xFFFF9F0A));
    }
    if (width < 600) {
      return const ResponsiveBreakpoint('SM · Phone', 4, Color(0xFF0A84FF));
    }
    if (width < 840) {
      return const ResponsiveBreakpoint('MD · Tablet', 8, Color(0xFF30D158));
    }
    return const ResponsiveBreakpoint('LG · Expanded', 12, Color(0xFF5E5CE6));
  }
}

/// Signal-driven reactive controller for the DartNative Device Preview engine.
///
/// Mirrors `DevicePreview.controller` from `device_preview` 3.0 using
/// DartNative's built-in `signal<T>` + `.watch(context)` primitives.
class DevicePreviewController {
  final selectedDevice = signal<DeviceSpec>(DeviceCatalog.iPhone17Pro);
  final orientation = signal<PreviewOrientation>(PreviewOrientation.portrait);
  final brightness = signal<Brightness>(Brightness.light);
  final textScaleFactor = signal<double>(1.0);
  final boldText = signal<bool>(false);
  final highContrast = signal<bool>(false);
  final disableAnimations = signal<bool>(false);
  final locale = signal<PreviewLocale>(PreviewLocale.enUS);

  // Studio & Inspector chrome
  final studioDarkMode = signal<bool>(false);
  final showFrame = signal<bool>(true);
  final showSafeAreas = signal<bool>(false);
  final showGrid = signal<bool>(false);
  final showRulers = signal<bool>(true);
  final zoomMode = signal<ZoomMode>(ZoomMode.fit);
  final canvasZoom = signal<double>(1.0);
  final canvasZoomResetNonce = signal<int>(0);
  final activeTab = signal<InspectorTab>(InspectorTab.device);
  final sheetDetent = signal<DevToolDetent>(DevToolDetent.medium);
  final activeDemo = signal<DemoScreenId>(DemoScreenId.web);

  // Live Webpage Inspection (dartnative_webview)
  final webUrl = signal<String>('https://apple.com');
  final webProgress = signal<int>(100);
  final webCommand = signal<String>('');
  final webCommandNonce = signal<int>(0);
  final recentUrls = signal<List<String>>([]);
  final _recentUrlPreferences = RecentUrlPreferences();
  final _studioPreferences = StudioPreferences();
  void Function()? _stopStudioPreferenceSync;
  final lockCanvasZoom = signal<bool>(false);

  /// Chrome-style network log for the page open in the preview.
  final networkLogs = signal<List<NetworkLogEntry>>(const []);
  final networkRecording = signal<bool>(true);
  final networkPreserveLog = signal<bool>(false);
  final networkEpoch = signal<int>(0);

  // Freeform custom viewport dimensions
  final freeformWidth = signal<double>(390.0);
  final freeformHeight = signal<double>(844.0);

  // Native keyboard emulation state
  final keyboardVisible = signal<bool>(false);
  final syncWithDeviceKeyboard = signal<bool>(true);
  final keyboardMode = signal<KeyboardMode>(KeyboardMode.alpha);
  final keyboardShift = signal<bool>(true);
  final keyboardStyle = signal<KeyboardStyleMode>(KeyboardStyleMode.auto);
  final showSafariAccessoryBar = signal<bool>(true);
  final activeSafariFieldIndex = signal<int>(0);
  final keyboardBuffer = signal<String>('');
  final activePressedKey = signal<String?>(null);
  final floatingOffset = signal<Offset>(const Offset(24, 24));
  Timer? _keyFlashTimer;
  bool _openedByHostKeyboard = false;

  // Demo Messages feed (so emulated keyboard submissions appear live!)
  final demoMessages = signal<List<DemoMessage>>([
    const DemoMessage(
      sender: 'Alex',
      text: 'Checking the iPhone 17 Pro safe areas & keyboard inset!',
      time: '9:38 AM',
      isMe: false,
    ),
    const DemoMessage(
      sender: 'Me',
      text: 'Tap the keyboard button in the toolbar to test live viewInsets.',
      time: '9:40 AM',
      isMe: true,
    ),
  ]);

  /// Effective logical viewport size accounting for orientation & freeform.
  Size get effectiveSize {
    final device = selectedDevice.value;
    final base = device.isFreeform
        ? Size(freeformWidth.value, freeformHeight.value)
        : device.screenSize;
    if (device.isDesktop || orientation.value == PreviewOrientation.portrait) {
      return base;
    }
    return Size(base.height, base.width);
  }

  /// Effective safe-area padding for the current orientation.
  EdgeInsets get effectiveSafeArea {
    final device = selectedDevice.value;
    if (device.isDesktop || orientation.value == PreviewOrientation.portrait) {
      return device.portraitSafeArea;
    }
    return device.landscapeSafeArea;
  }

  /// iPad, Foldable, and Desktop viewports use the iPadOS floating keyboard.
  bool get isFloatingKeyboard {
    final cat = selectedDevice.value.category;
    return cat == DeviceCategory.tablet ||
        cat == DeviceCategory.desktop ||
        cat == DeviceCategory.foldable;
  }

  /// Effective emulated software keyboard sheet height (0 when hidden).
  /// - iOS 26/27 native: calibrated from IMG_2130.png (331.5pt at 393pt width).
  /// - Gboard iOS: calibrated from IMG_2186/2192 (16.6pt iOS top cap +
  ///   260.1pt real Gboard body + 75.6pt iOS bottom strip = 352.3pt scaled).
  double get effectiveKeyboardHeight {
    if (!keyboardVisible.value) return 0;
    if (isFloatingKeyboard) return 236.0;
    if (keyboardStyle.value == KeyboardStyleMode.gboardIos) {
      final s = (effectiveSize.width / 393.0).clamp(0.78, 1.18);
      return (16.6 + 260.1 + 75.6) * s;
    }
    final device = selectedDevice.value;
    final raw = orientation.value == PreviewOrientation.portrait
        ? device.portraitKeyboardHeight
        : device.landscapeKeyboardHeight;
    return raw > 0 ? raw : 280.0;
  }

  /// Safari floating accessory pill height + gap (49pt pill + 9pt gap = 58pt
  /// at 393pt width, scaled proportionally).
  double get effectiveSafariBarHeight {
    if (!keyboardVisible.value || !showSafariAccessoryBar.value) return 0;
    if (isFloatingKeyboard) return 0;
    if (effectiveKeyboardPlatform == SimulatedPlatform.android) return 0;
    final scale = (effectiveSize.width / 393.0).clamp(0.82, 1.15);
    return 58.0 * scale;
  }

  /// Total bottom `viewInsets` occupied by keyboard + optional Safari bar.
  /// Floating iPad/Desktop keyboards float above content (0 bottom inset).
  double get effectiveTotalKeyboardInset => isFloatingKeyboard
      ? 0
      : effectiveKeyboardHeight + effectiveSafariBarHeight;

  /// Resolved visual platform for the emulated keyboard.
  SimulatedPlatform get effectiveKeyboardPlatform {
    return switch (keyboardStyle.value) {
      KeyboardStyleMode.ios || KeyboardStyleMode.gboardIos =>
        SimulatedPlatform.ios,
      KeyboardStyleMode.android => SimulatedPlatform.android,
      KeyboardStyleMode.auto =>
        selectedDevice.value.platform == SimulatedPlatform.android
            ? SimulatedPlatform.android
            : SimulatedPlatform.ios,
    };
  }

  ResponsiveBreakpoint get breakpoint =>
      ResponsiveBreakpoint.fromWidth(effectiveSize.width);

  void selectDevice(DeviceSpec device) {
    selectedDevice.value = device;
    if (device.isDesktop) {
      orientation.value = PreviewOrientation.portrait;
    }
  }

  void toggleOrientation() {
    if (selectedDevice.value.isDesktop) return;
    final next = orientation.value == PreviewOrientation.portrait
        ? PreviewOrientation.landscape
        : PreviewOrientation.portrait;
    orientation.value = next;
    if (next == PreviewOrientation.landscape) {
      zoomMode.value = ZoomMode.fit;
      canvasZoom.value = 1.0;
      canvasZoomResetNonce.value++;
    }
  }

  void toggleBrightness() {
    brightness.value = brightness.value == Brightness.light
        ? Brightness.dark
        : Brightness.light;
  }

  void toggleKeyboard([bool? visible]) {
    final next = visible ?? !keyboardVisible.value;
    _openedByHostKeyboard = false;
    keyboardVisible.value = next;
    if (next) {
      activeTab.value = InspectorTab.keyboard;
    }
  }

  /// Syncs the simulated keyboard visibility when the host phone keyboard
  /// opens or closes (when [syncWithDeviceKeyboard] is enabled).
  void handleHostKeyboardInset(double hostInsetBottom) {
    if (!syncWithDeviceKeyboard.value) return;
    final hostUp = hostInsetBottom > 40;
    if (hostUp && !keyboardVisible.value) {
      _openedByHostKeyboard = true;
      keyboardVisible.value = true;
    } else if (!hostUp && _openedByHostKeyboard && keyboardVisible.value) {
      _openedByHostKeyboard = false;
      keyboardVisible.value = false;
    }
  }

  /// Briefly highlights the matching keycap on the simulated keyboard
  /// (exact iOS 26/27 pressed highlight) for ~150ms.
  void flashKey(String keyId) {
    _keyFlashTimer?.cancel();
    activePressedKey.value = keyId.toLowerCase();
    _keyFlashTimer = Timer(const Duration(milliseconds: 150), () {
      activePressedKey.value = null;
    });
  }

  /// Detects the latest character typed or deleted on the real phone keyboard
  /// and flashes the matching keycap on the simulated keyboard.
  void mirrorHostTextChange(String previous, String current) {
    if (!syncWithDeviceKeyboard.value) return;
    if (current.length < previous.length) {
      flashKey('backspace');
      return;
    }
    if (current.length > previous.length) {
      final added = current.substring(current.length - 1);
      if (added == ' ') {
        flashKey('space');
      } else {
        flashKey(added);
      }
    }
  }

  void insertKey(String ch) {
    flashKey(ch == ' ' ? 'space' : ch);
    final out = keyboardShift.value && keyboardMode.value == KeyboardMode.alpha
        ? ch.toUpperCase()
        : ch;
    keyboardBuffer.value = '${keyboardBuffer.value}$out';
    if (keyboardShift.value && keyboardMode.value == KeyboardMode.alpha) {
      keyboardShift.value = false;
    }
  }

  void backspace() {
    flashKey('backspace');
    final cur = keyboardBuffer.value;
    if (cur.isEmpty) return;
    keyboardBuffer.value = cur.substring(0, cur.length - 1);
    if (keyboardBuffer.value.isEmpty) {
      keyboardShift.value = true;
    }
  }

  void submitKeyboardInput() {
    flashKey('return');
    final text = keyboardBuffer.value.trim();
    if (text.isEmpty) {
      keyboardVisible.value = false;
      return;
    }
    if (activeDemo.value == DemoScreenId.web) {
      final looksLikeUrl =
          text.startsWith('http://') ||
          text.startsWith('https://') ||
          text.contains('.') ||
          text.startsWith('localhost');
      final target = looksLikeUrl
          ? text
          : 'https://www.google.com/search?q=${Uri.encodeQueryComponent(text)}';
      loadWebUrl(target);
      keyboardBuffer.value = '';
      keyboardShift.value = true;
      return;
    }
    demoMessages.value = [
      ...demoMessages.value,
      DemoMessage(sender: 'Me', text: text, time: '9:41 AM', isMe: true),
    ];
    keyboardBuffer.value = '';
    keyboardShift.value = true;
  }

  /// Restores websites visited in a previous session from user preferences.
  /// Safe to call before the first frame; failures leave the list empty.
  Future<void> restoreRecentUrls() async {
    try {
      final saved = await _recentUrlPreferences.load();
      if (saved.isEmpty) return;
      recentUrls.value = saved;
      webUrl.value = saved.first;
    } catch (_) {}
  }

  /// Restores recent websites and the other studio preferences, then keeps
  /// writing those preferences whenever a setting changes.
  Future<void> restoreUserPreferences() async {
    _stopStudioPreferenceSync?.call();
    _stopStudioPreferenceSync = null;
    await restoreRecentUrls();
    try {
      final saved = await _studioPreferences.load();
      if (saved != null) _applyStudioPreferences(saved);
    } catch (_) {}
    try {
      _armStudioPreferenceSync();
    } catch (_) {}
  }

  void _armStudioPreferenceSync() {
    _stopStudioPreferenceSync?.call();
    // Reads each saved setting so a later change writes the whole snapshot.
    // Keyboard text, visibility, and in-flight web commands stay session-only.
    _stopStudioPreferenceSync = effect(() {
      _studioPreferences.save(_captureStudioPreferences());
    });
  }

  StudioPreferenceSnapshot _captureStudioPreferences() {
    return StudioPreferenceSnapshot(
      deviceId: selectedDevice.value.id,
      orientation: orientation.value.name,
      brightness: brightness.value == Brightness.dark ? 'dark' : 'light',
      textScaleFactor: textScaleFactor.value,
      boldText: boldText.value,
      highContrast: highContrast.value,
      disableAnimations: disableAnimations.value,
      localeCode: locale.value.code,
      studioDarkMode: studioDarkMode.value,
      showFrame: showFrame.value,
      showSafeAreas: showSafeAreas.value,
      showGrid: showGrid.value,
      showRulers: showRulers.value,
      zoomMode: zoomMode.value.name,
      canvasZoom: canvasZoom.value,
      lockCanvasZoom: lockCanvasZoom.value,
      freeformWidth: freeformWidth.value,
      freeformHeight: freeformHeight.value,
      syncWithDeviceKeyboard: syncWithDeviceKeyboard.value,
      keyboardStyle: keyboardStyle.value.name,
      showSafariAccessoryBar: showSafariAccessoryBar.value,
      activeTab: activeTab.value.name,
      sheetDetent: sheetDetent.value.name,
      activeDemo: activeDemo.value.name,
    );
  }

  void _applyStudioPreferences(StudioPreferenceSnapshot saved) {
    final deviceId = saved.deviceId;
    if (deviceId != null) {
      for (final device in DeviceCatalog.all) {
        if (device.id == deviceId) {
          selectedDevice.value = device;
          break;
        }
      }
    }

    if (selectedDevice.value.isDesktop) {
      orientation.value = PreviewOrientation.portrait;
    } else {
      final nextOrientation = _matchEnum(
        PreviewOrientation.values,
        saved.orientation,
      );
      if (nextOrientation != null) orientation.value = nextOrientation;
    }

    if (saved.brightness == 'dark') brightness.value = Brightness.dark;
    if (saved.brightness == 'light') brightness.value = Brightness.light;

    final textScale = saved.textScaleFactor;
    if (textScale != null) {
      textScaleFactor.value = textScale.clamp(0.8, 2.0).toDouble();
    }
    final bold = saved.boldText;
    if (bold != null) boldText.value = bold;
    final contrast = saved.highContrast;
    if (contrast != null) highContrast.value = contrast;
    final reduceMotion = saved.disableAnimations;
    if (reduceMotion != null) disableAnimations.value = reduceMotion;

    final localeCode = saved.localeCode;
    if (localeCode != null) {
      for (final loc in PreviewLocale.all) {
        if (loc.code == localeCode) {
          locale.value = loc;
          break;
        }
      }
    }

    final studioDark = saved.studioDarkMode;
    if (studioDark != null) studioDarkMode.value = studioDark;
    final frame = saved.showFrame;
    if (frame != null) showFrame.value = frame;
    final safeAreas = saved.showSafeAreas;
    if (safeAreas != null) showSafeAreas.value = safeAreas;
    final grid = saved.showGrid;
    if (grid != null) showGrid.value = grid;
    final rulers = saved.showRulers;
    if (rulers != null) showRulers.value = rulers;

    final nextZoom = _matchEnum(ZoomMode.values, saved.zoomMode);
    if (nextZoom != null) zoomMode.value = nextZoom;
    final canvas = saved.canvasZoom;
    if (canvas != null) canvasZoom.value = canvas.clamp(0.5, 3.0).toDouble();
    final lockZoom = saved.lockCanvasZoom;
    if (lockZoom != null) lockCanvasZoom.value = lockZoom;

    final width = saved.freeformWidth;
    if (width != null) {
      freeformWidth.value = width.clamp(280.0, 1280.0).toDouble();
    }
    final height = saved.freeformHeight;
    if (height != null) {
      freeformHeight.value = height.clamp(480.0, 1200.0).toDouble();
    }

    final syncKeyboard = saved.syncWithDeviceKeyboard;
    if (syncKeyboard != null) syncWithDeviceKeyboard.value = syncKeyboard;
    final keyboard = _matchEnum(KeyboardStyleMode.values, saved.keyboardStyle);
    if (keyboard != null) keyboardStyle.value = keyboard;
    final safariBar = saved.showSafariAccessoryBar;
    if (safariBar != null) showSafariAccessoryBar.value = safariBar;

    final tab = _matchEnum(InspectorTab.values, saved.activeTab);
    if (tab != null) activeTab.value = tab;
    final detent = _matchEnum(DevToolDetent.values, saved.sheetDetent);
    if (detent != null) sheetDetent.value = detent;
    final demo = _matchEnum(DemoScreenId.values, saved.activeDemo);
    if (demo != null) activeDemo.value = demo;
  }

  void loadWebUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    final normalized =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : 'https://$trimmed';
    webUrl.value = normalized;
    recentUrls.value = [
      normalized,
      ...recentUrls.value.where((u) => u != normalized),
    ].take(_recentUrlPreferences.maxEntries).toList();
    _recentUrlPreferences.save(recentUrls.value);
    activeDemo.value = DemoScreenId.web;
    webCommand.value = 'load';
    webCommandNonce.value++;
  }

  void removeRecentUrl(String url) {
    recentUrls.value = recentUrls.value.where((u) => u != url).toList();
    _recentUrlPreferences.save(recentUrls.value);
  }

  void clearRecentUrls() {
    recentUrls.value = [];
    _recentUrlPreferences.save(recentUrls.value);
  }

  void sendWebCommand(String command) {
    webCommand.value = command;
    webCommandNonce.value++;
  }

  void upsertNetworkLog(NetworkLogEntry entry) {
    final next = List<NetworkLogEntry>.of(networkLogs.value);
    final index = next.indexWhere((item) => item.id == entry.id);
    if (index >= 0) {
      next[index] = entry;
    } else {
      next.add(entry);
    }
    if (next.length > 200) {
      next.removeRange(0, next.length - 200);
    }
    networkLogs.value = next;
  }

  /// Drops the log and ignores captures still in flight.
  void clearNetworkLogs() {
    networkEpoch.value++;
    networkLogs.value = const [];
  }

  void setCanvasZoom(double value) {
    canvasZoom.value = value.clamp(0.5, 3.0);
  }

  void zoomIn() {
    setCanvasZoom(((canvasZoom.value * 4).round() + 1) / 4.0);
  }

  void zoomOut() {
    setCanvasZoom(((canvasZoom.value * 4).round() - 1) / 4.0);
  }

  void resetCanvasZoom() {
    canvasZoom.value = 1.0;
    zoomMode.value = ZoomMode.fit;
    canvasZoomResetNonce.value++;
  }

  void resetAll() {
    selectedDevice.value = DeviceCatalog.iPhone17Pro;
    orientation.value = PreviewOrientation.portrait;
    brightness.value = Brightness.light;
    textScaleFactor.value = 1.0;
    boldText.value = false;
    highContrast.value = false;
    disableAnimations.value = false;
    locale.value = PreviewLocale.enUS;
    showFrame.value = true;
    showSafeAreas.value = false;
    showGrid.value = false;
    showRulers.value = true;
    zoomMode.value = ZoomMode.fit;
    canvasZoom.value = 1.0;
    canvasZoomResetNonce.value++;
    keyboardVisible.value = false;
    keyboardBuffer.value = '';
    clearNetworkLogs();
  }
}

class DemoMessage {
  const DemoMessage({
    required this.sender,
    required this.text,
    required this.time,
    required this.isMe,
  });

  final String sender;
  final String text;
  final String time;
  final bool isMe;
}

T? _matchEnum<T extends Enum>(List<T> values, String? name) {
  if (name == null) return null;
  for (final value in values) {
    if (value.name == name) return value;
  }
  return null;
}

/// Global singleton controller used by the Studio shell and previewed app.
final previewController = DevicePreviewController();
