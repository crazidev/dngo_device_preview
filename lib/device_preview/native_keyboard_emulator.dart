import 'package:dartnative/dartnative.dart';

import 'device_preview_state.dart';
import 'device_spec.dart';
import 'gboard_ios_keyboard.dart';

/// Pixel-calibrated native software keyboard emulator.
///
/// The **iOS 26 / 27** keyboard geometry is measured directly from the real
/// iOS 26/27 reference screenshot (`IMG_2130.png`, normalized to 393pt width):
/// - Optional floating **Safari Input Accessory Pill**: `49pt` height, `16pt`
///   horizontal margins, `9pt` gap above keyboard, `24.5pt` capsule radius,
///   with Up (`^`) / Down (`v`) chevrons on the left and Checkmark (`✓`) on
///   the right.
/// - **Keyboard Sheet**: `331.5pt` height, `24pt` top-left/top-right corner
///   radius, `#E1E4E7` glass tray (light) / `#232428` (dark).
/// - **QuickType Bar**: `54pt` top region (`I` | `The` | `I'm`) with hairline
///   vertical dividers.
/// - **Row 1 (10 keys)**: `41.5pt` height, `31.6pt` width, `7.0pt` gap,
///   `7.5pt` side margins, `8.5pt` corner radius.
/// - **Row 2 (9 keys)**: `41.5pt` height, `31.6pt` width, `7.0pt` gap,
///   `26.6pt` side margins, `14.0pt` vertical gap above.
/// - **Row 3 (Shift + 7 keys + Backspace)**: `41.5pt` height, `43.0pt` Shift &
///   Backspace width, `15.0pt` inner gutters, `13.3pt` vertical gap above.
/// - **Row 4 (`123` + Space + Return)**: `43.2pt` height, `88.9pt` `123` &
///   Return width, `185.3pt` clean white Spacebar, `7.5pt` gaps, `10pt` radius.
/// - **Footer**: `71.5pt` bottom area with `26pt` Smiley Emoji (left) and
///   Microphone (right).
class NativeKeyboardEmulator extends StatelessWidget {
  const NativeKeyboardEmulator({
    super.key,
    required this.controller,
    required this.platform,
    required this.brightness,
    required this.viewportWidth,
    required this.keyboardHeight,
    required this.showSafariBar,
    this.floating = false,
  });

  final DevicePreviewController controller;
  final SimulatedPlatform platform;
  final Brightness brightness;
  final double viewportWidth;
  final double keyboardHeight;
  final bool showSafariBar;
  final bool floating;

  static const _alphaRow1 = ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'];
  static const _alphaRow2 = ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'];
  static const _alphaRow3 = ['z', 'x', 'c', 'v', 'b', 'n', 'm'];

  static const _numRow1 = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'];
  static const _numRow2 = ['-', '/', ':', ';', '(', ')', '\$', '&', '@', '"'];
  static const _numRow3 = ['.', ',', '?', '!', "'"];

  static const _emojiRow1 = ['😀', '🔥', '🚀', '✨', '📱', '🎯', '💡', '👏'];
  static const _emojiRow2 = ['❤️', '👍', '🎉', '⚡️', '🧪', '🎨', '📐', '✅'];
  static const _emojiRow3 = ['🙌', '😎', '🤝', '🔍', '💬', '⚙️', '🌍', '⌨️'];

  @override
  Widget build(BuildContext context) {
    final mode = controller.keyboardMode.watch(context);
    final shifted = controller.keyboardShift.watch(context);
    final fieldIdx = controller.activeSafariFieldIndex.watch(context);
    final pressedKey = controller.activePressedKey.watch(context);
    final styleMode = controller.keyboardStyle.watch(context);
    final isDark = brightness == Brightness.dark;
    final isIOS = platform != SimulatedPlatform.android;

    if (styleMode == KeyboardStyleMode.gboardIos && !floating) {
      return GboardIosKeyboard(
        controller: controller,
        brightness: brightness,
        viewportWidth: viewportWidth,
        showSafariBar: showSafariBar,
        safariBarBuilder: (s) => Padding(
          padding: EdgeInsets.fromLTRB(16.0 * s, 0, 16.0 * s, 9.0 * s),
          child: _SafariAccessoryPill(
            height: 49.0 * s,
            isDark: isDark,
            canGoPrev: fieldIdx > 0,
            canGoNext: fieldIdx < 3,
            onPrev: () {
              if (fieldIdx > 0) {
                controller.activeSafariFieldIndex.value = fieldIdx - 1;
              }
            },
            onNext: () {
              if (fieldIdx < 3) {
                controller.activeSafariFieldIndex.value = fieldIdx + 1;
              }
            },
            onDone: () => controller.toggleKeyboard(false),
          ),
        ),
      );
    }

    if (!isIOS && !floating) {
      return _AndroidGboardKeyboard(
        controller: controller,
        mode: mode,
        shifted: shifted,
        isDark: isDark,
        height: keyboardHeight,
      );
    }

    // Floating iPad/Desktop keyboard renders at a crisp 352pt width.
    final effectiveWidth = floating ? 352.0 : viewportWidth;
    final s = (effectiveWidth / 393.0).clamp(0.78, 1.18);
    final compact = !floating && keyboardHeight < 250;

    // Exact measured colors from IMG_2130.png & pressed HEIC screenshots:
    // Light pressed key: #C4C7CE | Dark pressed key: #8E9096
    final trayBg = isDark ? const Color(0xFF1E1F23) : const Color(0xFFE1E4E7);
    final trayBorder =
        isDark ? const Color(0x33FFFFFF) : const Color(0xCCFFFFFF);
    final keyBg = isDark ? const Color(0xFF47484D) : const Color(0xFFFFFFFF);
    final keyPressedBg =
        isDark ? const Color(0xFF8E9096) : const Color(0xFFC4C7CE);
    final keyText = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF111114);
    final keyShadow =
        isDark ? const Color(0x4D000000) : const Color(0x26000000);

    final row1 = switch (mode) {
      KeyboardMode.alpha => _alphaRow1,
      KeyboardMode.numeric => _numRow1,
      KeyboardMode.emoji => _emojiRow1,
    };
    final row2 = switch (mode) {
      KeyboardMode.alpha => _alphaRow2,
      KeyboardMode.numeric => _numRow2,
      KeyboardMode.emoji => _emojiRow2,
    };
    final row3 = switch (mode) {
      KeyboardMode.alpha => _alphaRow3,
      KeyboardMode.numeric => _numRow3,
      KeyboardMode.emoji => _emojiRow3,
    };

    // Exact measured dimensions from IMG_2130.png (at s = 1.0 -> 393pt):
    final sideMargin = 7.5 * s;
    final row2SideMargin = (mode == KeyboardMode.alpha ? 26.6 : 7.5) * s;
    final keyGap = 7.0 * s;
    final shiftGutter = 15.0 * s;
    final bottomGap = 7.5 * s;

    final keyH = (compact ? 31.0 : (floating ? 36.0 : 41.5)) * s;
    final bottomKeyH = (compact ? 33.0 : (floating ? 38.0 : 43.2)) * s;
    final vGap12 = (compact ? 7.0 : (floating ? 9.0 : 14.0)) * s;
    final vGap23 = (compact ? 7.0 : (floating ? 9.0 : 13.3)) * s;
    final vGap34 = (compact ? 7.0 : (floating ? 9.0 : 13.3)) * s;

    final shiftW = 43.0 * s;
    final bottomSideW = 88.9 * s;
    final letterRadius = 8.5 * s;
    final actionRadius = 10.0 * s;
    final sheetRadius = 24.0 * s;
    final quickTypeH = (compact ? 34.0 : (floating ? 40.0 : 54.0)) * s;

    Color bgFor(String id) =>
        pressedKey == id.toLowerCase() ? keyPressedBg : keyBg;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Optional Floating Safari Input Accessory Bar (^ v ✓) on phones
        if (showSafariBar && !floating)
          Padding(
            padding: EdgeInsets.fromLTRB(16.0 * s, 0, 16.0 * s, 9.0 * s),
            child: _SafariAccessoryPill(
              height: 49.0 * s,
              isDark: isDark,
              canGoPrev: fieldIdx > 0,
              canGoNext: fieldIdx < 3,
              onPrev: () {
                if (fieldIdx > 0) {
                  controller.activeSafariFieldIndex.value = fieldIdx - 1;
                }
              },
              onNext: () {
                if (fieldIdx < 3) {
                  controller.activeSafariFieldIndex.value = fieldIdx + 1;
                }
              },
              onDone: () => controller.toggleKeyboard(false),
            ),
          ),

        // iOS 26 / 27 Liquid Glass Rounded Keyboard Sheet (or Floating iPad Card)
        Container(
          width: floating ? effectiveWidth : null,
          height: floating ? null : keyboardHeight,
          decoration: BoxDecoration(
            color: trayBg,
            borderRadius: floating
                ? BorderRadius.circular(24)
                : BorderRadius.only(
                    topLeft: Radius.circular(sheetRadius),
                    topRight: Radius.circular(sheetRadius),
                  ),
            border: floating
                ? Border.all(color: trayBorder, width: 1.0)
                : Border(top: BorderSide(color: trayBorder, width: 1.0)),
            boxShadow: [
              BoxShadow(
                color: floating
                    ? const Color(0x38000000)
                    : const Color(0x18000000),
                blurRadius: floating ? 28 : 14,
                offset: Offset(0, floating ? 10 : -3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: floating ? MainAxisSize.min : MainAxisSize.max,
            children: [
              // Integrated QuickType Suggestion Strip (I | The | I'm)
              _Ios26QuickTypeStrip(
                height: quickTypeH,
                controller: controller,
                isDark: isDark,
                scale: s,
              ),

              // Row 1: Q W E R T Y U I O P
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sideMargin),
                child: Row(
                  children: [
                    for (var i = 0; i < row1.length; i++) ...[
                      if (i > 0) SizedBox(width: keyGap),
                      Expanded(
                        child: _Ios26KeyCap(
                          label: mode == KeyboardMode.alpha && shifted
                              ? row1[i].toUpperCase()
                              : row1[i],
                          height: keyH,
                          radius: letterRadius,
                          backgroundColor: bgFor(row1[i]),
                          pressedColor: keyPressedBg,
                          textColor: keyText,
                          shadowColor: keyShadow,
                          fontSize: (mode == KeyboardMode.emoji ? 20 : 21) * s,
                          onTap: () => controller.insertKey(row1[i]),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: vGap12),

              // Row 2: A S D F G H J K L
              Padding(
                padding: EdgeInsets.symmetric(horizontal: row2SideMargin),
                child: Row(
                  children: [
                    for (var i = 0; i < row2.length; i++) ...[
                      if (i > 0) SizedBox(width: keyGap),
                      Expanded(
                        child: _Ios26KeyCap(
                          label: mode == KeyboardMode.alpha && shifted
                              ? row2[i].toUpperCase()
                              : row2[i],
                          height: keyH,
                          radius: letterRadius,
                          backgroundColor: bgFor(row2[i]),
                          pressedColor: keyPressedBg,
                          textColor: keyText,
                          shadowColor: keyShadow,
                          fontSize: (mode == KeyboardMode.emoji ? 20 : 21) * s,
                          onTap: () => controller.insertKey(row2[i]),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: vGap23),

              // Row 3: Shift + Z X C V B N M + Backspace
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sideMargin),
                child: Row(
                  children: [
                    _Ios26ActionKey(
                      width: shiftW,
                      height: keyH,
                      radius: actionRadius,
                      backgroundColor: bgFor('shift'),
                      pressedColor: keyPressedBg,
                      shadowColor: keyShadow,
                      onTap: () {
                        controller.flashKey('shift');
                        if (mode == KeyboardMode.alpha) {
                          controller.keyboardShift.value = !shifted;
                        } else {
                          controller.keyboardMode.value = KeyboardMode.alpha;
                        }
                      },
                      child: mode == KeyboardMode.alpha
                          ? Icon(
                              shifted
                                  ? CupertinoIcons.shift_fill
                                  : CupertinoIcons.shift,
                              size: 20 * s,
                              color: keyText,
                            )
                          : Text(
                              'ABC',
                              style: TextStyle(
                                color: keyText,
                                fontSize: 13 * s,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                    ),
                    SizedBox(width: shiftGutter),
                    for (var i = 0; i < row3.length; i++) ...[
                      if (i > 0) SizedBox(width: keyGap),
                      Expanded(
                        child: _Ios26KeyCap(
                          label: mode == KeyboardMode.alpha && shifted
                              ? row3[i].toUpperCase()
                              : row3[i],
                          height: keyH,
                          radius: letterRadius,
                          backgroundColor: bgFor(row3[i]),
                          pressedColor: keyPressedBg,
                          textColor: keyText,
                          shadowColor: keyShadow,
                          fontSize: (mode == KeyboardMode.emoji ? 20 : 21) * s,
                          onTap: () => controller.insertKey(row3[i]),
                        ),
                      ),
                    ],
                    SizedBox(width: shiftGutter),
                    _Ios26ActionKey(
                      width: shiftW,
                      height: keyH,
                      radius: actionRadius,
                      backgroundColor: bgFor('backspace'),
                      pressedColor: keyPressedBg,
                      shadowColor: keyShadow,
                      onTap: controller.backspace,
                      child: Icon(
                        CupertinoIcons.delete_left,
                        size: 20 * s,
                        color: keyText,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: vGap34),

              // Row 4: 123 + Clean White Spacebar + Return Arrow (↵)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sideMargin),
                child: Row(
                  children: [
                    _Ios26ActionKey(
                      width: bottomSideW,
                      height: bottomKeyH,
                      radius: actionRadius,
                      backgroundColor: bgFor('123'),
                      pressedColor: keyPressedBg,
                      shadowColor: keyShadow,
                      onTap: () {
                        controller.flashKey('123');
                        controller.keyboardMode.value =
                            mode == KeyboardMode.numeric
                                ? KeyboardMode.alpha
                                : KeyboardMode.numeric;
                      },
                      child: Text(
                        mode == KeyboardMode.numeric ? 'ABC' : '123',
                        style: TextStyle(
                          color: keyText,
                          fontSize: 16 * s,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    SizedBox(width: bottomGap),
                    Expanded(
                      child: _Ios26ActionKey(
                        width: double.infinity,
                        height: bottomKeyH,
                        radius: actionRadius,
                        backgroundColor: bgFor('space'),
                        pressedColor: keyPressedBg,
                        shadowColor: keyShadow,
                        onTap: () => controller.insertKey(' '),
                        child: const SizedBox.shrink(),
                      ),
                    ),
                    SizedBox(width: bottomGap),
                    _Ios26ActionKey(
                      width: bottomSideW,
                      height: bottomKeyH,
                      radius: actionRadius,
                      backgroundColor: bgFor('return'),
                      pressedColor: keyPressedBg,
                      shadowColor: keyShadow,
                      onTap: controller.submitKeyboardInput,
                      child: Icon(
                        Icons.keyboard_return,
                        size: 22 * s,
                        color: keyText,
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom Footer: Emoji + Mic (+ iPadOS drag handle when floating)
              if (!compact)
                if (floating)
                  SizedBox(
                    height: 44.0 * s,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        sideMargin,
                        8.0 * s,
                        sideMargin,
                        8.0 * s,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: bottomSideW,
                            child: Center(
                              child: GestureDetector(
                                onTap: () {
                                  controller.keyboardMode.value =
                                      mode == KeyboardMode.emoji
                                          ? KeyboardMode.alpha
                                          : KeyboardMode.emoji;
                                },
                                child: Icon(
                                  CupertinoIcons.smiley,
                                  size: 22 * s,
                                  color: mode == KeyboardMode.emoji
                                      ? (isDark
                                          ? const Color(0xFF0A84FF)
                                          : const Color(0xFF007AFF))
                                      : keyText,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 46,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0x55FFFFFF)
                                  : const Color(0x44000000),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          SizedBox(
                            width: bottomSideW,
                            child: Center(
                              child: GestureDetector(
                                onTap: () => controller.insertKey(' '),
                                child: Icon(
                                  CupertinoIcons.mic,
                                  size: 22 * s,
                                  color: keyText,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        sideMargin,
                        10.0 * s,
                        sideMargin,
                        16.0 * s,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: bottomSideW,
                            child: Center(
                              child: GestureDetector(
                                onTap: () {
                                  controller.keyboardMode.value =
                                      mode == KeyboardMode.emoji
                                          ? KeyboardMode.alpha
                                          : KeyboardMode.emoji;
                                },
                                child: Icon(
                                  CupertinoIcons.smiley,
                                  size: 26 * s,
                                  color: mode == KeyboardMode.emoji
                                      ? (isDark
                                          ? const Color(0xFF0A84FF)
                                          : const Color(0xFF007AFF))
                                      : keyText,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: bottomSideW,
                            child: Center(
                              child: GestureDetector(
                                onTap: () => controller.insertKey(' '),
                                child: Icon(
                                  CupertinoIcons.mic,
                                  size: 26 * s,
                                  color: keyText,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Floating Safari-style input accessory pill (`^` `v` on left, `✓` on right),
/// measured directly from `IMG_2130.png` (`49pt` height, full capsule radius).
class _SafariAccessoryPill extends StatelessWidget {
  const _SafariAccessoryPill({
    required this.height,
    required this.isDark,
    required this.canGoPrev,
    required this.canGoNext,
    required this.onPrev,
    required this.onNext,
    required this.onDone,
  });

  final double height;
  final bool isDark;
  final bool canGoPrev;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final fill = isDark ? const Color(0xFF2C2C30) : const Color(0xFFFCFCFD);
    final border = isDark ? const Color(0xFF424248) : const Color(0xFFE7E8E7);
    final activeFg =
        isDark ? const Color(0xFFFFFFFF) : const Color(0xFF111114);
    final mutedFg =
        isDark ? const Color(0xFF636366) : const Color(0xFFA0A0A6);

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: border, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: onPrev,
            child: SizedBox(
              width: 34,
              height: height,
              child: Center(
                child: Icon(
                  CupertinoIcons.chevron_up,
                  size: 19,
                  color: canGoPrev ? activeFg : mutedFg,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onNext,
            child: SizedBox(
              width: 34,
              height: height,
              child: Center(
                child: Icon(
                  CupertinoIcons.chevron_down,
                  size: 19,
                  color: canGoNext ? activeFg : mutedFg,
                ),
              ),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onDone,
            child: SizedBox(
              width: 36,
              height: height,
              child: Center(
                child: Icon(
                  CupertinoIcons.checkmark,
                  size: 20,
                  color: activeFg,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ios26QuickTypeStrip extends StatelessWidget {
  const _Ios26QuickTypeStrip({
    required this.height,
    required this.controller,
    required this.isDark,
    required this.scale,
  });

  final double height;
  final DevicePreviewController controller;
  final bool isDark;
  final double scale;

  static const _suggestions = ['I', 'The', "I'm"];

  @override
  Widget build(BuildContext context) {
    final textColor =
        isDark ? const Color(0xFFE5E5EA) : const Color(0xFF2C2C2E);
    final dividerColor =
        isDark ? const Color(0xFF3E4046) : const Color(0xFFC4C7CC);

    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10 * scale),
        child: Row(
          children: [
            for (var i = 0; i < _suggestions.length; i++) ...[
              if (i > 0)
                Container(
                  width: 0.8,
                  height: 20 * scale,
                  color: dividerColor,
                ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    final cur = controller.keyboardBuffer.value;
                    final sep = cur.isEmpty || cur.endsWith(' ') ? '' : ' ';
                    controller.keyboardBuffer.value =
                        '$cur$sep${_suggestions[i]} ';
                  },
                  child: Center(
                    child: Text(
                      _suggestions[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16 * scale,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Ios26KeyCap extends StatefulWidget {
  const _Ios26KeyCap({
    required this.label,
    required this.height,
    required this.radius,
    required this.backgroundColor,
    required this.textColor,
    required this.shadowColor,
    required this.fontSize,
    required this.onTap,
    this.pressedColor,
  });

  final String label;
  final double height;
  final double radius;
  final Color backgroundColor;
  final Color? pressedColor;
  final Color textColor;
  final Color shadowColor;
  final double fontSize;
  final VoidCallback onTap;

  @override
  State<_Ios26KeyCap> createState() => _Ios26KeyCapState();
}

class _Ios26KeyCapState extends State<_Ios26KeyCap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = _pressed
        ? (widget.pressedColor ?? widget.backgroundColor)
        : widget.backgroundColor;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: [
            BoxShadow(
              color: widget.shadowColor,
              offset: const Offset(0, 1),
              blurRadius: 1.0,
            ),
          ],
        ),
        child: Center(
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.textColor,
              fontSize: widget.fontSize,
              fontWeight: FontWeight.w400,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _Ios26ActionKey extends StatefulWidget {
  const _Ios26ActionKey({
    required this.width,
    required this.height,
    required this.radius,
    required this.backgroundColor,
    required this.shadowColor,
    required this.onTap,
    required this.child,
    this.pressedColor,
  });

  final double width;
  final double height;
  final double radius;
  final Color backgroundColor;
  final Color? pressedColor;
  final Color shadowColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Ios26ActionKey> createState() => _Ios26ActionKeyState();
}

class _Ios26ActionKeyState extends State<_Ios26ActionKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = _pressed
        ? (widget.pressedColor ?? widget.backgroundColor)
        : widget.backgroundColor;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: [
            BoxShadow(
              color: widget.shadowColor,
              offset: const Offset(0, 1),
              blurRadius: 1.0,
            ),
          ],
        ),
        child: Center(child: widget.child),
      ),
    );
  }
}

/// Android Material You / Gboard software keyboard variant.
class _AndroidGboardKeyboard extends StatelessWidget {
  const _AndroidGboardKeyboard({
    required this.controller,
    required this.mode,
    required this.shifted,
    required this.isDark,
    required this.height,
  });

  final DevicePreviewController controller;
  final KeyboardMode mode;
  final bool shifted;
  final bool isDark;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? const Color(0xFF1A1C1E) : const Color(0xFFECEFF4);
    final keyBg = isDark ? const Color(0xFF2D3136) : const Color(0xFFFFFFFF);
    final specialBg =
        isDark ? const Color(0xFF23272C) : const Color(0xFFD7DCE4);
    final keyText = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF111114);
    final accent = isDark ? const Color(0xFF8AB4F8) : const Color(0xFF1A73E8);
    final compact = height < 240;
    final keyH = compact ? 30.0 : 40.0;

    final row1 = switch (mode) {
      KeyboardMode.alpha => NativeKeyboardEmulator._alphaRow1,
      KeyboardMode.numeric => NativeKeyboardEmulator._numRow1,
      KeyboardMode.emoji => NativeKeyboardEmulator._emojiRow1,
    };
    final row2 = switch (mode) {
      KeyboardMode.alpha => NativeKeyboardEmulator._alphaRow2,
      KeyboardMode.numeric => NativeKeyboardEmulator._numRow2,
      KeyboardMode.emoji => NativeKeyboardEmulator._emojiRow2,
    };
    final row3 = switch (mode) {
      KeyboardMode.alpha => NativeKeyboardEmulator._alphaRow3,
      KeyboardMode.numeric => NativeKeyboardEmulator._numRow3,
      KeyboardMode.emoji => NativeKeyboardEmulator._emojiRow3,
    };

    return Container(
      height: height,
      color: bgColor,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              for (var i = 0; i < row1.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: _Ios26KeyCap(
                    label: mode == KeyboardMode.alpha && shifted
                        ? row1[i].toUpperCase()
                        : row1[i],
                    height: keyH,
                    radius: 8,
                    backgroundColor: keyBg,
                    textColor: keyText,
                    shadowColor: const Color(0x22000000),
                    fontSize: 18,
                    onTap: () => controller.insertKey(row1[i]),
                  ),
                ),
              ],
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: mode == KeyboardMode.alpha ? 16 : 0,
            ),
            child: Row(
              children: [
                for (var i = 0; i < row2.length; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  Expanded(
                    child: _Ios26KeyCap(
                      label: mode == KeyboardMode.alpha && shifted
                          ? row2[i].toUpperCase()
                          : row2[i],
                      height: keyH,
                      radius: 8,
                      backgroundColor: keyBg,
                      textColor: keyText,
                      shadowColor: const Color(0x22000000),
                      fontSize: 18,
                      onTap: () => controller.insertKey(row2[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Row(
            children: [
              _Ios26ActionKey(
                width: 44,
                height: keyH,
                radius: 8,
                backgroundColor: specialBg,
                shadowColor: const Color(0x22000000),
                onTap: () => controller.keyboardShift.value = !shifted,
                child: Icon(
                  shifted ? CupertinoIcons.shift_fill : CupertinoIcons.shift,
                  size: 18,
                  color: keyText,
                ),
              ),
              const SizedBox(width: 6),
              for (var i = 0; i < row3.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: _Ios26KeyCap(
                    label: mode == KeyboardMode.alpha && shifted
                        ? row3[i].toUpperCase()
                        : row3[i],
                    height: keyH,
                    radius: 8,
                    backgroundColor: keyBg,
                    textColor: keyText,
                    shadowColor: const Color(0x22000000),
                    fontSize: 18,
                    onTap: () => controller.insertKey(row3[i]),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              _Ios26ActionKey(
                width: 44,
                height: keyH,
                radius: 8,
                backgroundColor: specialBg,
                shadowColor: const Color(0x22000000),
                onTap: controller.backspace,
                child: Icon(
                  CupertinoIcons.delete_left,
                  size: 18,
                  color: keyText,
                ),
              ),
            ],
          ),
          Row(
            children: [
              _Ios26ActionKey(
                width: 56,
                height: keyH,
                radius: 18,
                backgroundColor: specialBg,
                shadowColor: const Color(0x22000000),
                onTap: () {
                  controller.keyboardMode.value = mode == KeyboardMode.numeric
                      ? KeyboardMode.alpha
                      : KeyboardMode.numeric;
                },
                child: Text(
                  mode == KeyboardMode.numeric ? 'ABC' : '?123',
                  style: TextStyle(
                    color: keyText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _Ios26ActionKey(
                  width: double.infinity,
                  height: keyH,
                  radius: 18,
                  backgroundColor: keyBg,
                  shadowColor: const Color(0x22000000),
                  onTap: () => controller.insertKey(' '),
                  child: Text(
                    'English',
                    style: TextStyle(color: keyText, fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _Ios26ActionKey(
                width: 64,
                height: keyH,
                radius: 18,
                backgroundColor: accent,
                shadowColor: const Color(0x22000000),
                onTap: controller.submitKeyboardInput,
                child: const Icon(
                  Icons.keyboard_return,
                  size: 20,
                  color: Color(0xFFFFFFFF),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
