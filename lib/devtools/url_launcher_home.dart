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
    _urlController.text = widget.controller.webUrl.value;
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

  String _formatHost(String url) {
    return url
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'/$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final studioDark = widget.controller.studioDarkMode.watch(context);
    final selectedDevice = widget.controller.selectedDevice.watch(context);
    final recentUrls = widget.controller.recentUrls.watch(context);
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
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Icon(
                    CupertinoIcons.globe,
                    size: 22,
                    color: Color(0xFFFFFFFF),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preview a website',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Enter or paste any URL to inspect',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // URL input card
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
                    suffixIcon: GestureDetector(
                      onTap: () => _urlController.clear(),
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 18,
                        color: palette.textTertiary,
                      ),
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
                    height: 46,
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
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(
                            CupertinoIcons.arrow_right,
                            size: 15,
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
            'DEVICE',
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

          if (recentUrls.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RECENT',
                  style: TextStyle(
                    color: palette.textTertiary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                GestureDetector(
                  onTap: widget.controller.clearRecentUrls,
                  child: Text(
                    'Clear all',
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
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
                  for (var i = 0; i < recentUrls.length; i++) ...[
                    if (i > 0) Container(height: 0.5, color: palette.hairline),
                    GestureDetector(
                      onTap: () => _openUrl(recentUrls[i]),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.clock_fill,
                              size: 16,
                              color: palette.textTertiary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _formatHost(recentUrls[i]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    recentUrls[i],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: palette.textTertiary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => widget.controller
                                  .removeRecentUrl(recentUrls[i]),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  CupertinoIcons.xmark,
                                  size: 14,
                                  color: palette.textTertiary,
                                ),
                              ),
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
        ],
      ),
    );
  }
}
