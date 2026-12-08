import 'package:dartnative/dartnative.dart';

import '../demo_app/web_preview_surface.dart';
import '../device_preview/device_preview_state.dart';
import '../device_preview/device_spec.dart';
import 'devtools_shell.dart';
import 'studio_theme.dart';

/// Clean iOS-first Home screen that asks for a website URL using the phone's
/// native keyboard, then opens the site inside [DevicePreviewStudioScreen].
class UrlLauncherHome extends StatefulWidget {
  const UrlLauncherHome({super.key, required this.controller});

  final DevicePreviewController controller;

  @override
  State<UrlLauncherHome> createState() => _UrlLauncherHomeState();
}

class _UrlLauncherHomeState extends State<UrlLauncherHome> {
  late final TextEditingController _urlController;
  final FocusNode _urlFocus = FocusNode();

  static const _quickSites = [
    ('apple.com', 'https://apple.com'),
    ('dartnative.com', 'https://dartnative.com'),
    ('github.com', 'https://github.com'),
    ('tailwindcss.com', 'https://tailwindcss.com'),
    ('wikipedia.org', 'https://en.m.wikipedia.org'),
  ];

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: widget.controller.webUrl.value,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _urlFocus.dispose();
    super.dispose();
  }

  void _openUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    FocusScope.of(context).unfocus();
    widget.controller.loadWebUrl(trimmed);
    // Keep on-screen emulated keyboard optional (off until user toggles it).
    widget.controller.keyboardVisible.value = false;
    Navigator.push(
      context,
      PageRoute(
        settings: '/preview',
        builder: (_) => DevicePreviewStudioScreen(
          controller: widget.controller,
          child: WebPreviewSurface(controller: widget.controller),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final studioDark = widget.controller.studioDarkMode.watch(context);
    final selectedDevice = widget.controller.selectedDevice.watch(context);
    final palette = studioDark ? StudioPalette.dark : StudioPalette.light;

    return Scaffold(
      brightness: palette.brightness,
      backgroundColor: palette.canvasBg,
      appBar: AppBar(
        backgroundColor: palette.panelBg.withValues(alpha: 0.88),
        brightness: palette.brightness,
        title: Text(
          'Device Preview',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          BarButtonItem(
            fontIcon: studioDark
                ? CupertinoIcons.sun_max_fill
                : CupertinoIcons.moon_fill,
            onPressed: () =>
                widget.controller.studioDarkMode.value = !studioDark,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
        children: [
          // Header
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Center(
              child: Icon(
                CupertinoIcons.globe,
                size: 28,
                color: Color(0xFFFFFFFF),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Inspect any website',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter a URL to preview across iOS, Android, and desktop viewports with canvas zoom and optional iOS 26/27 keyboard emulation.',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 15,
              height: 1.38,
            ),
          ),
          const SizedBox(height: 24),

          // Real native TextField (uses phone's native keyboard)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.hairline, width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'WEBSITE URL',
                  style: TextStyle(
                    color: palette.textTertiary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _urlController,
                  focusNode: _urlFocus,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.go,
                  autocorrect: false,
                  onSubmitted: _openUrl,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'https://example.com',
                    filled: true,
                    fillColor: palette.panelBg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: palette.hairline, width: 0.8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: palette.hairline, width: 0.8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: palette.accent, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => _openUrl(_urlController.text),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Open Preview',
                            style: TextStyle(
                              color: Color(0xFFFFFFFF),
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(
                            CupertinoIcons.arrow_right,
                            size: 16,
                            color: Color(0xFFFFFFFF),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'START WITH DEVICE',
            style: TextStyle(
              color: palette.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in DeviceCatalog.quickPicks)
                GestureDetector(
                  onTap: () => widget.controller.selectDevice(d),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: d.id == selectedDevice.id
                          ? palette.accent
                          : palette.cardBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: d.id == selectedDevice.id
                            ? palette.accent
                            : palette.hairline,
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      d.shortName,
                      style: TextStyle(
                        color: d.id == selectedDevice.id
                            ? const Color(0xFFFFFFFF)
                            : palette.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 22),
          Text(
            'QUICK LINKS',
            style: TextStyle(
              color: palette.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.hairline, width: 0.8),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _quickSites.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: palette.hairline),
                  GestureDetector(
                    onTap: () {
                      _urlController.text = _quickSites[i].$2;
                      _openUrl(_quickSites[i].$2);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.link,
                            size: 16,
                            color: palette.accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _quickSites[i].$1,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Icon(
                            CupertinoIcons.chevron_right,
                            size: 15,
                            color: palette.textTertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
