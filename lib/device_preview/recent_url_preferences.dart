import 'package:dartnative_shared_preferences/dartnative_shared_preferences.dart';

/// Saves the recent-websites list in user preference storage so it is still
/// there after the app is restarted.
class RecentUrlPreferences {
  RecentUrlPreferences({this.maxEntries = 12});

  /// Preference key for the most-recent-first URL list.
  static const storageKey = 'dn_device_preview.recent_urls';

  final int maxEntries;

  SharedPreferences? _prefs;
  Future<void> _writes = Future<void>.value();

  /// Reads the saved list. An empty list means nothing has been stored yet.
  Future<List<String>> load() async {
    final prefs = await _instance();
    final saved = prefs.getStringList(storageKey);
    if (saved == null || saved.isEmpty) return const [];
    return _sanitize(saved);
  }

  /// Writes [urls] in order. Later calls wait for earlier writes to finish
  /// so a quick open-then-remove cannot land out of order.
  void save(List<String> urls) {
    final snapshot = _sanitize(urls);
    _writes = _writes.then(
      (_) => _write(snapshot),
      onError: (Object _, StackTrace _) => _write(snapshot),
    );
  }

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> _write(List<String> urls) async {
    final prefs = await _instance();
    if (urls.isEmpty) {
      await prefs.remove(storageKey);
      return;
    }
    await prefs.setStringList(storageKey, urls);
  }

  List<String> _sanitize(List<String> raw) {
    final urls = <String>[];
    for (final entry in raw) {
      final trimmed = entry.trim();
      if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
        continue;
      }
      if (urls.contains(trimmed)) continue;
      urls.add(trimmed);
      if (urls.length >= maxEntries) break;
    }
    return urls;
  }
}
