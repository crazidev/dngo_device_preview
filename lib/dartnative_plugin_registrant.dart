// GENERATED FILE — DO NOT EDIT BY HAND.
//
// Regenerated automatically on `dn pub get` / `dn create`.
// `registerAll()` selects the platform bindings AND loads every plugin's FFI
// symbols, so `main()` needs only:
//
//   void main() {
//     DartNativePluginRegistrant.registerAll();
//     runApp(const DevicePreviewStudioApp());
//   }

import 'dart:io' show Platform;

import 'package:dartnative/dartnative.dart';
import 'package:dartnative_android/dartnative_android.dart';
import 'package:dartnative_ios/dartnative_ios.dart';
import 'package:dartnative_shared_preferences/dartnative_shared_preferences.dart';
import 'package:dartnative_webview/dartnative_webview.dart';
import 'package:native_bottomsheet/native_bottomsheet.dart';

abstract final class DartNativePluginRegistrant {
  /// Registers the platform bindings. Call once as the first line of `main()`.
  static void registerAll() {
    const dnLicenseToken = String.fromEnvironment('DART_NATIVE_LICENSE_TOKEN');
    if (dnLicenseToken.isNotEmpty) {
      DartNativeLicense.instance.provideToken(dnLicenseToken);
    }
    const dnLicenseKey = String.fromEnvironment('DN_LICENSE_KEY');
    if (dnLicenseKey.isNotEmpty) {
      DartNativeLicense.instance.provideLicenseKey(dnLicenseKey);
    }
    registerNativeBindings(
      Platform.isAndroid
          ? AndroidNativeBindings.instance
          : IOSNativeBindings.instance,
    );
    try {
      WebViewFFIBindings.loadSymbols();
    } catch (_) {}
    try {
      PrefsBindings.loadSymbols();
    } catch (_) {}
    try {
      BottomSheetFFIBindings.loadSymbols();
    } catch (_) {}
  }
}
