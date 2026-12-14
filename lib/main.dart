import 'package:dartnative/dartnative.dart';

import 'dartnative_plugin_registrant.dart';
import 'device_preview/device_preview_state.dart';
import 'devtools/url_launcher_home.dart';

Future<void> main() async {
  // MUST be first: registers DartNative platform bindings (iOS / Android).
  DartNativePluginRegistrant.registerAll();

  SystemChrome.defaultStyle = const SystemUiOverlayStyle(
    statusBarBrightness: Brightness.light,
  );

  // Recent websites live in user preference storage. Restore them before the
  // first frame so the home list is already filled after a restart.
  await previewController.restoreRecentUrls();

  runApp(const DevicePreviewStudioApp());
}

/// Root widget for **Device Preview Studio** — opens a clean URL launcher
/// home screen that pushes into the responsive device preview workbench.
class DevicePreviewStudioApp extends StatelessWidget {
  const DevicePreviewStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return UrlLauncherHome(controller: previewController);
  }
}
