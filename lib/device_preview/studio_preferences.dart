import 'dart:convert';

import 'package:dartnative_shared_preferences/dartnative_shared_preferences.dart';

/// Studio and inspector choices saved in user preference storage.
///
/// A missing field means that setting was never stored, so the caller keeps
/// its default. Recent websites are stored separately.
class StudioPreferenceSnapshot {
  const StudioPreferenceSnapshot({
    this.deviceId,
    this.orientation,
    this.brightness,
    this.textScaleFactor,
    this.boldText,
    this.highContrast,
    this.disableAnimations,
    this.localeCode,
    this.studioDarkMode,
    this.showFrame,
    this.showSafeAreas,
    this.showGrid,
    this.showRulers,
    this.zoomMode,
    this.canvasZoom,
    this.lockCanvasZoom,
    this.freeformWidth,
    this.freeformHeight,
    this.syncWithDeviceKeyboard,
    this.keyboardStyle,
    this.showSafariAccessoryBar,
    this.activeTab,
    this.sheetDetent,
    this.activeDemo,
  });

  final String? deviceId;
  final String? orientation;
  final String? brightness;
  final double? textScaleFactor;
  final bool? boldText;
  final bool? highContrast;
  final bool? disableAnimations;
  final String? localeCode;
  final bool? studioDarkMode;
  final bool? showFrame;
  final bool? showSafeAreas;
  final bool? showGrid;
  final bool? showRulers;
  final String? zoomMode;
  final double? canvasZoom;
  final bool? lockCanvasZoom;
  final double? freeformWidth;
  final double? freeformHeight;
  final bool? syncWithDeviceKeyboard;
  final String? keyboardStyle;
  final bool? showSafariAccessoryBar;
  final String? activeTab;
  final String? sheetDetent;
  final String? activeDemo;

  Map<String, Object> toJson() {
    final json = <String, Object>{};
    void put(String key, Object? value) {
      if (value != null) json[key] = value;
    }

    put('device', deviceId);
    put('orientation', orientation);
    put('brightness', brightness);
    put('textScale', textScaleFactor);
    put('boldText', boldText);
    put('highContrast', highContrast);
    put('reduceMotion', disableAnimations);
    put('locale', localeCode);
    put('studioDark', studioDarkMode);
    put('showFrame', showFrame);
    put('showSafeAreas', showSafeAreas);
    put('showGrid', showGrid);
    put('showRulers', showRulers);
    put('zoomMode', zoomMode);
    put('canvasZoom', canvasZoom);
    put('lockCanvasZoom', lockCanvasZoom);
    put('freeformWidth', freeformWidth);
    put('freeformHeight', freeformHeight);
    put('syncKeyboard', syncWithDeviceKeyboard);
    put('keyboardStyle', keyboardStyle);
    put('safariBar', showSafariAccessoryBar);
    put('inspectorTab', activeTab);
    put('sheetDetent', sheetDetent);
    put('demo', activeDemo);
    return json;
  }

  static StudioPreferenceSnapshot fromJson(Map<dynamic, dynamic> json) {
    return StudioPreferenceSnapshot(
      deviceId: _string(json['device']),
      orientation: _string(json['orientation']),
      brightness: _string(json['brightness']),
      textScaleFactor: _double(json['textScale']),
      boldText: _bool(json['boldText']),
      highContrast: _bool(json['highContrast']),
      disableAnimations: _bool(json['reduceMotion']),
      localeCode: _string(json['locale']),
      studioDarkMode: _bool(json['studioDark']),
      showFrame: _bool(json['showFrame']),
      showSafeAreas: _bool(json['showSafeAreas']),
      showGrid: _bool(json['showGrid']),
      showRulers: _bool(json['showRulers']),
      zoomMode: _string(json['zoomMode']),
      canvasZoom: _double(json['canvasZoom']),
      lockCanvasZoom: _bool(json['lockCanvasZoom']),
      freeformWidth: _double(json['freeformWidth']),
      freeformHeight: _double(json['freeformHeight']),
      syncWithDeviceKeyboard: _bool(json['syncKeyboard']),
      keyboardStyle: _string(json['keyboardStyle']),
      showSafariAccessoryBar: _bool(json['safariBar']),
      activeTab: _string(json['inspectorTab']),
      sheetDetent: _string(json['sheetDetent']),
      activeDemo: _string(json['demo']),
    );
  }
}

/// Reads and writes [StudioPreferenceSnapshot] as one preference value.
class StudioPreferences {
  static const storageKey = 'dn_device_preview.studio';

  SharedPreferences? _prefs;
  Future<void> _writes = Future<void>.value();
  int _generation = 0;

  Future<StudioPreferenceSnapshot?> load() async {
    final prefs = await _instance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return StudioPreferenceSnapshot.fromJson(decoded);
  }

  /// Keeps only the newest snapshot when settings change in a burst, such as
  /// dragging a slider.
  void save(StudioPreferenceSnapshot snapshot) {
    // Prefix ++ on an instance field is compiled as a local assignment. The
    // DartNative Go host rejects that with "undefined variable '_generation'".
    final generation = _generation + 1;
    _generation = generation;
    final encoded = jsonEncode(snapshot.toJson());
    _writes = _writes.then(
      (_) => _writeIfCurrent(generation, encoded),
      onError: (Object _, StackTrace _) => _writeIfCurrent(generation, encoded),
    );
  }

  Future<void> _writeIfCurrent(int generation, String encoded) {
    if (generation != _generation) return Future<void>.value();
    return _write(encoded);
  }

  Future<void> _write(String encoded) async {
    final prefs = await _instance();
    await prefs.setString(storageKey, encoded);
  }

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }
}

String? _string(Object? value) => value is String && value.isNotEmpty ? value : null;

bool? _bool(Object? value) => value is bool ? value : null;

double? _double(Object? value) => value is num ? value.toDouble() : null;
