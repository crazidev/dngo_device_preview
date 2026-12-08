# Device Preview Studio (`dn_device_preview`)

An iOS-first responsive UI inspection & device preview devtool for **DartNative**, ported from [`device_preview`](https://pub.dev/packages/device_preview) 3.0 and designed to preview directly on [**DartNative Go**](https://github.com/crazidev/dartnative_go).

## Highlights

- **Real Device Catalog (`device_specs`)**: iPhone 17 Pro, iPhone 16 Pro Max, iPhone 16, iPhone Air, iPhone SE 3, iPad mini, iPad Pro 11" (M4), Google Pixel 10, Pixel 10 Pro Fold (with hinge crease), Samsung Galaxy S25, Desktop Compact (1024), and a **Freeform** custom viewport (`280–1280 × 480–1200 pt`).
- **Native Keyboard Emulation**: Interactive iOS 26 / Cupertino and Android Material You (Gboard) software keyboards with QuickType bar, Shift, `123`/Symbols, Emoji page, Backspace, and Return — injecting real `viewInsets.bottom` per device and orientation.
- **Keyboard-Up Split Layout**: Whenever the emulated keyboard is raised, the simulated device display stays docked prominently on **top** while the 5-tab Inspector Control Deck sits cleanly **underneath**, so controls never obscure the screen or keyboard.
- **iOS-First Native Polish**: Built with DartNative's `signal<T>` + `.watch(context)`, translucent iOS 26 Liquid Glass `AppBar` & `GlassEffectContainer` (with automatic `isIOS26` fallback), native `showModalSheet` device catalog, and native `Switch`/`Slider` controls.
- **Responsive Inspector Overlays**: Safe Area & `viewInsets` visualizer, 4/8/12-column responsive grid, viewport dimension rulers, Dynamic Type (`80%–200%`), Bold Text, High Contrast, Reduce Motion, and RTL locale (`ar_SA`) testing.

## Preview on DartNative Go

```sh
cd dn_device_preview
dngo start
```

Scan the terminal QR code (or tap the discovered dev server) in the **DartNative Go** app on your iPhone or Android device.

## Run Natively with `dn`

```sh
cd dn_device_preview
dn pub get
dn run
```
