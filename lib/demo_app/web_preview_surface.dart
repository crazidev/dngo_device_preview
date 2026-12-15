import 'package:dartnative/dartnative.dart';
import 'package:dartnative_webview/dartnative_webview.dart';

import '../device_preview/device_preview_scope.dart';
import '../device_preview/device_preview_state.dart';
import '../devtools/network_monitor.dart';

/// Full-bleed native webpage surface (`WKWebView` on iOS, `android.webkit.WebView`
/// on Android) mounted inside [DevicePreviewScope].
///
/// Renders edge-to-edge with no browser address toolbar and no bottom padding
/// when the keyboard is closed, so web content scrolls all the way to the
/// bottom of the simulated viewport.
class WebPreviewSurface extends StatefulWidget {
  const WebPreviewSurface({super.key, required this.controller});

  final DevicePreviewController controller;

  @override
  State<WebPreviewSurface> createState() => _WebPreviewSurfaceState();
}

class _WebPreviewSurfaceState extends State<WebPreviewSurface> {
  late final WebViewController _webController;
  late final NetworkMonitor _network;
  int _lastHandledNonce = -1;
  String _loadedUrl = '';

  @override
  void initState() {
    super.initState();
    _network = NetworkMonitor(widget.controller);
    _network.prepareForUserNavigation();
    _webController = WebViewController();
    _webController.setJavaScriptMode(JavaScriptMode.unrestricted);
    _webController.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) {
          _network.recordNavigation(
            request.url,
            isMainFrame: request.isMainFrame,
          );
          return NavigationDecision.navigate;
        },
        onProgress: (progress) {
          widget.controller.webProgress.value = progress;
        },
        onPageStarted: (url) {
          widget.controller.webProgress.value = 10;
          if (url.isNotEmpty) {
            widget.controller.webUrl.value = url;
            _network.recordPageStart(url);
          }
        },
        onPageFinished: (url) {
          widget.controller.webProgress.value = 100;
          if (url.isNotEmpty) {
            _loadedUrl = url;
            widget.controller.webUrl.value = url;
            _network.notePageFinished(url);
          }
        },
      ),
    );
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final initial = widget.controller.webUrl.value;
    _loadedUrl = initial;
    _lastHandledNonce = widget.controller.webCommandNonce.value;
    final uri = Uri.tryParse(initial);
    if (uri != null) {
      await _webController.loadRequest(uri);
    }
  }

  void _syncCommands(int nonce, String cmd, String targetUrl) {
    if (nonce == _lastHandledNonce) return;
    _lastHandledNonce = nonce;
    if (cmd == 'back') {
      _webController.goBack();
    } else if (cmd == 'forward') {
      _webController.goForward();
    } else if (cmd == 'reload') {
      _network.prepareForUserNavigation();
      _webController.reload();
    } else if (cmd == 'load' && targetUrl.isNotEmpty) {
      _network.prepareForUserNavigation();
      _loadedUrl = targetUrl;
      final uri = Uri.tryParse(targetUrl);
      if (uri != null) {
        _webController.loadRequest(uri);
      }
    }
  }

  @override
  void dispose() {
    _webController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = DevicePreviewScope.of(context);
    final url = widget.controller.webUrl.watch(context);
    final progress = widget.controller.webProgress.watch(context);
    final nonce = widget.controller.webCommandNonce.watch(context);
    final cmd = widget.controller.webCommand.value;

    if (nonce != _lastHandledNonce) {
      _syncCommands(nonce, cmd, url);
    } else if (url != _loadedUrl && url.startsWith('http')) {
      _loadedUrl = url;
      final uri = Uri.tryParse(url);
      if (uri != null) {
        _webController.loadRequest(uri);
      }
    }

    final bg = media.isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final border =
        media.isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE0E0E6);
    final accent =
        media.isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);

    return Container(
      color: bg,
      padding: EdgeInsets.only(
        top: media.padding.top,
        left: media.padding.left,
        right: media.padding.right,
        // Zero bottom padding when keyboard is closed so web content scrolls
        // edge-to-edge all the way to the bottom; lift only for active keyboard.
        bottom: media.isKeyboardOpen ? media.viewInsets.bottom : 0,
      ),
      child: Column(
        children: [
          if (progress > 0 && progress < 100)
            SizedBox(
              height: 2,
              child: LinearProgressIndicator(
                value: progress / 100.0,
                color: accent,
                backgroundColor: border,
              ),
            ),
          Expanded(child: WebViewWidget(controller: _webController)),
        ],
      ),
    );
  }
}
