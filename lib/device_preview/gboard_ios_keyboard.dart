import 'package:dartnative/dartnative.dart';

import 'device_preview_state.dart';

/// Pixel-perfect **Gboard by Google on iOS** keyboard emulator.
///
/// Every dimension, spacing, and color is measured directly from
/// `IMG_2183.png`, `IMG_2186.png`, and `IMG_2187.png` (normalized to 393pt):
/// - **Real Gboard Body**: `260.1 pt` height (`#D1D5DB` light / `#212121` dark)
///   sitting directly above the `75.6 pt` iOS 26/27 system Globe/Mic bottom
///   strip (total `335.7 pt`).
/// - **Gboard Toolbar**: `52.3 pt` height — Google `G` badge, `I` suggestion,
///   Translate icon, Sticker/GIF icon, and right Mic icon.
/// - **Row 1**: `42.4 pt` height, `3.3 pt` side margins, `5.8 pt` gaps,
///   `6.0 pt` radius, with top-right superscript digits `1`–`0`.
/// - **Row 2**: `40.0 pt` height, `22.8 pt` side margins, `14.1 pt` gap above.
/// - **Row 3**: `42.4 pt` height, `44.5 pt` Shift & Backspace, `14.1 pt`
///   inner gutters, `14.1 pt` gap above.
/// - **Row 4**: `42.4 pt` height, `10.8 pt` gap above, `4.2 pt` bottom gap —
///   6 keys: `123` (`43.2 pt`), `⚙` (`38.2 pt`), `☺` (`38.2 pt`), Spacebar
///   (`Expanded` ~`152 pt`), `.` (`33.2 pt`), `↵`/`Go` (`53.2 pt`).
/// - **Key-Press Preview**: Elevated Gboard popup balloon (`IMG_2183.png`)
///   above any pressed letter key.
class GboardIosKeyboard extends StatelessWidget {
  const GboardIosKeyboard({
    super.key,
    required this.controller,
    required this.brightness,
    required this.viewportWidth,
    required this.showSafariBar,
    required this.safariBarBuilder,
  });

  final DevicePreviewController controller;
  final Brightness brightness;
  final double viewportWidth;
  final bool showSafariBar;
  final Widget Function(double scale) safariBarBuilder;

  static const _alphaRow1 = ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'];
  static const _digits = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'];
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
    final pressedKey = controller.activePressedKey.watch(context);
    final buffer = controller.keyboardBuffer.watch(context);
    final isDark = brightness == Brightness.dark;

    // Exact proportional scale relative to measured 393pt iPhone width.
    final s = (viewportWidth / 393.0).clamp(0.78, 1.18);

    // Exact measured colors from IMG_2186.png (Dark) & IMG_2187.png (Light):
    final gboardTrayBg =
        isDark ? const Color(0xFF212121) : const Color(0xFFD1D5DB);
    final letterKeyBg =
        isDark ? const Color(0xFF424342) : const Color(0xFFFFFFFF);
    final specialKeyBg =
        isDark ? const Color(0xFF303030) : const Color(0xFFADB3BD);
    final keyPopupBg =
        isDark ? const Color(0xFF5A5B5E) : const Color(0xFFFFFFFF);
    final keyShadow =
        isDark ? const Color(0xFF141414) : const Color(0xFF8D929A);
    final keyText = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF111114);
    final hintText =
        isDark ? const Color(0xFF9EA0A4) : const Color(0xFF6E7278);
    final iosTopCapBorder =
        isDark ? const Color(0x38FFFFFF) : const Color(0xCCFFFFFF);
    final googleBlue = const Color(0xFF4285F4);

    // Exact measured geometry (at s = 1.0 -> 393pt):
    // 16.6pt iOS 26/27 top arch + 260.1pt real Gboard + 75.6pt iOS strip = 352.3pt
    final iosTopCapH = 16.6 * s;
    final realGboardH = 260.1 * s;
    final iosFooterH = 75.6 * s;
    final totalSheetH = iosTopCapH + realGboardH + iosFooterH;
    final toolbarH = 52.3 * s;

    final sideMargin = 3.3 * s;
    final row2SideMargin = (mode == KeyboardMode.alpha ? 22.8 : 3.3) * s;
    final keyGap = 5.8 * s;
    final shiftGutter = 14.1 * s;

    final row1H = 42.4 * s;
    final row2H = 40.0 * s;
    final row3H = 42.4 * s;
    final row4H = 42.4 * s;

    final vGap12 = 14.1 * s;
    final vGap23 = 14.1 * s;
    final vGap34 = 10.8 * s;
    final keyRadius = 6.0 * s;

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

    final showGoBlue = buffer.trim().isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Optional Safari Floating Input Accessory Bar (^ v ✓)
        if (showSafariBar) safariBarBuilder(s),

        // UNIFIED iOS 26/27 ROUNDED SHEET (28pt top radius, seamless blend
        // across 16.6pt top arch + 260.1pt Gboard body + 75.6pt iOS footer).
        ClipRRect(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28.0 * s),
            topRight: Radius.circular(28.0 * s),
          ),
          child: Container(
            height: totalSheetH,
            decoration: BoxDecoration(
              color: gboardTrayBg,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(28.0 * s),
                topRight: Radius.circular(28.0 * s),
              ),
              border: Border(
                top: BorderSide(color: iosTopCapBorder, width: 1.0),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 14,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: Column(
              children: [
                // 0. Subtle blended top arch clearance (16.6 pt)
                Container(
                  height: iosTopCapH,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        isDark
                            ? const Color(0x14FFFFFF)
                            : const Color(0x33FFFFFF),
                        const Color(0x00000000),
                      ],
                    ),
                  ),
                ),

                // 1. REAL GBOARD KEYBOARD BODY (260.1 pt at 393w)
                SizedBox(
                  height: realGboardH,
                  child: Column(
                    children: [
              // Gboard Top Toolbar (52.3 pt)
              _GboardToolbar(
                height: toolbarH,
                scale: s,
                isDark: isDark,
                controller: controller,
              ),

              // Row 1: Q¹ W² E³ R⁴ T⁵ Y⁶ U⁷ I⁸ O⁹ P⁰
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sideMargin),
                child: Row(
                  children: [
                    for (var i = 0; i < row1.length; i++) ...[
                      if (i > 0) SizedBox(width: keyGap),
                      Expanded(
                        child: _GboardLetterKey(
                          label: mode == KeyboardMode.alpha && shifted
                              ? row1[i].toUpperCase()
                              : row1[i],
                          superscript: mode == KeyboardMode.alpha
                              ? _digits[i]
                              : null,
                          height: row1H,
                          radius: keyRadius,
                          backgroundColor: letterKeyBg,
                          popupColor: keyPopupBg,
                          shadowColor: keyShadow,
                          textColor: keyText,
                          hintColor: hintText,
                          fontSize:
                              (mode == KeyboardMode.emoji ? 19 : 21) * s,
                          scale: s,
                          externallyPressed:
                              pressedKey == row1[i].toLowerCase(),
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
                        child: _GboardLetterKey(
                          label: mode == KeyboardMode.alpha && shifted
                              ? row2[i].toUpperCase()
                              : row2[i],
                          height: row2H,
                          radius: keyRadius,
                          backgroundColor: letterKeyBg,
                          popupColor: keyPopupBg,
                          shadowColor: keyShadow,
                          textColor: keyText,
                          hintColor: hintText,
                          fontSize:
                              (mode == KeyboardMode.emoji ? 19 : 21) * s,
                          scale: s,
                          externallyPressed:
                              pressedKey == row2[i].toLowerCase(),
                          onTap: () => controller.insertKey(row2[i]),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: vGap23),

              // Row 3: Shift (44.5pt) + Z..M + Backspace (44.5pt)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sideMargin),
                child: Row(
                  children: [
                    _GboardActionKey(
                      width: 44.5 * s,
                      height: row3H,
                      radius: keyRadius,
                      backgroundColor:
                          mode == KeyboardMode.alpha && shifted
                              ? letterKeyBg
                              : specialKeyBg,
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
                        child: _GboardLetterKey(
                          label: mode == KeyboardMode.alpha && shifted
                              ? row3[i].toUpperCase()
                              : row3[i],
                          height: row3H,
                          radius: keyRadius,
                          backgroundColor: letterKeyBg,
                          popupColor: keyPopupBg,
                          shadowColor: keyShadow,
                          textColor: keyText,
                          hintColor: hintText,
                          fontSize:
                              (mode == KeyboardMode.emoji ? 19 : 21) * s,
                          scale: s,
                          externallyPressed:
                              pressedKey == row3[i].toLowerCase(),
                          onTap: () => controller.insertKey(row3[i]),
                        ),
                      ),
                    ],
                    SizedBox(width: shiftGutter),
                    _GboardActionKey(
                      width: 44.5 * s,
                      height: row3H,
                      radius: keyRadius,
                      backgroundColor: pressedKey == 'backspace'
                          ? letterKeyBg
                          : specialKeyBg,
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

              // Row 4: 123 (43.2) + Gear (38.2) + Emoji (38.2) + Space (flex) + . (33.2) + Return/Go (53.2)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sideMargin),
                child: Row(
                  children: [
                    _GboardActionKey(
                      width: 43.2 * s,
                      height: row4H,
                      radius: keyRadius,
                      backgroundColor: specialKeyBg,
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
                          fontSize: 15 * s,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(width: keyGap),
                    _GboardActionKey(
                      width: 38.2 * s,
                      height: row4H,
                      radius: keyRadius,
                      backgroundColor: specialKeyBg,
                      shadowColor: keyShadow,
                      onTap: () =>
                          controller.activeTab.value = InspectorTab.keyboard,
                      child: Icon(
                        Icons.settings,
                        size: 20 * s,
                        color: keyText,
                      ),
                    ),
                    SizedBox(width: 5.0 * s),
                    _GboardActionKey(
                      width: 38.2 * s,
                      height: row4H,
                      radius: keyRadius,
                      backgroundColor: mode == KeyboardMode.emoji
                          ? googleBlue
                          : specialKeyBg,
                      shadowColor: keyShadow,
                      onTap: () {
                        controller.keyboardMode.value =
                            mode == KeyboardMode.emoji
                                ? KeyboardMode.alpha
                                : KeyboardMode.emoji;
                      },
                      child: Icon(
                        CupertinoIcons.smiley,
                        size: 20 * s,
                        color: mode == KeyboardMode.emoji
                            ? const Color(0xFFFFFFFF)
                            : keyText,
                      ),
                    ),
                    SizedBox(width: keyGap),
                    Expanded(
                      child: _GboardActionKey(
                        width: double.infinity,
                        height: row4H,
                        radius: keyRadius,
                        backgroundColor: pressedKey == 'space'
                            ? specialKeyBg
                            : letterKeyBg,
                        shadowColor: keyShadow,
                        onTap: () => controller.insertKey(' '),
                        child: const SizedBox.shrink(),
                      ),
                    ),
                    SizedBox(width: keyGap),
                    _GboardActionKey(
                      width: 33.2 * s,
                      height: row4H,
                      radius: keyRadius,
                      backgroundColor: specialKeyBg,
                      shadowColor: keyShadow,
                      onTap: () => controller.insertKey('.'),
                      child: Text(
                        '.',
                        style: TextStyle(
                          color: keyText,
                          fontSize: 20 * s,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(width: keyGap),
                    _GboardActionKey(
                      width: 53.2 * s,
                      height: row4H,
                      radius: keyRadius,
                      backgroundColor: showGoBlue ? googleBlue : specialKeyBg,
                      shadowColor: keyShadow,
                      onTap: controller.submitKeyboardInput,
                      child: showGoBlue
                          ? Text(
                              'Go',
                              style: TextStyle(
                                color: const Color(0xFFFFFFFF),
                                fontSize: 15 * s,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : Icon(
                              Icons.keyboard_return,
                              size: 21 * s,
                              color: keyText,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // 2. iOS 26/27 AUTOMATIC SYSTEM BOTTOM SWITCHER & DICTATION STRIP (75.6 pt)
                SizedBox(
                  height: iosFooterH,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      30.0 * s,
                      12.0 * s,
                      30.0 * s,
                      22.0 * s,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () {
                            // Cycle between iOS 26/27 and Gboard iOS via the system globe!
                            controller.keyboardStyle.value =
                                KeyboardStyleMode.ios;
                          },
                          child: Icon(
                            CupertinoIcons.globe,
                            size: 26 * s,
                            color: keyText,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => controller.insertKey(' '),
                          child: Icon(
                            CupertinoIcons.mic,
                            size: 26 * s,
                            color: keyText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GboardToolbar extends StatelessWidget {
  const _GboardToolbar({
    required this.height,
    required this.scale,
    required this.isDark,
    required this.controller,
  });

  final double height;
  final double scale;
  final bool isDark;
  final DevicePreviewController controller;

  @override
  Widget build(BuildContext context) {
    final fg = isDark ? const Color(0xFFE5E5EA) : const Color(0xFF3C4043);
    final muted = isDark ? const Color(0xFFBDC1C6) : const Color(0xFF5F6368);
    final divider = isDark ? const Color(0xFF333538) : const Color(0xFFB8BDC4);
    final badgeBg = isDark ? const Color(0xFF353639) : const Color(0xFFFFFFFF);

    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10 * scale),
        child: Row(
          children: [
            // Circular Google 'G' badge
            Container(
              width: 34 * scale,
              height: 34 * scale,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  'G',
                  style: TextStyle(
                    color: const Color(0xFF4285F4),
                    fontSize: 20 * scale,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
              ),
            ),
            SizedBox(width: 8 * scale),
            Expanded(
              child: GestureDetector(
                onTap: () => controller.insertKey('I '),
                child: Center(
                  child: Text(
                    'I',
                    style: TextStyle(
                      color: fg,
                      fontSize: 16 * scale,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
            Container(width: 0.8, height: 18 * scale, color: divider),
            Expanded(
              child: Center(
                child: Icon(
                  Icons.translate,
                  size: 20 * scale,
                  color: muted,
                ),
              ),
            ),
            Container(width: 0.8, height: 18 * scale, color: divider),
            Expanded(
              child: Center(
                child: Icon(
                  CupertinoIcons.photo_on_rectangle,
                  size: 19 * scale,
                  color: muted,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(left: 4 * scale, right: 6 * scale),
              child: Icon(
                CupertinoIcons.mic_fill,
                size: 19 * scale,
                color: muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GboardLetterKey extends StatefulWidget {
  const _GboardLetterKey({
    required this.label,
    required this.height,
    required this.radius,
    required this.backgroundColor,
    required this.popupColor,
    required this.shadowColor,
    required this.textColor,
    required this.hintColor,
    required this.fontSize,
    required this.scale,
    required this.externallyPressed,
    required this.onTap,
    this.superscript,
  });

  final String label;
  final String? superscript;
  final double height;
  final double radius;
  final Color backgroundColor;
  final Color popupColor;
  final Color shadowColor;
  final Color textColor;
  final Color hintColor;
  final double fontSize;
  final double scale;
  final bool externallyPressed;
  final VoidCallback onTap;

  @override
  State<_GboardLetterKey> createState() => _GboardLetterKeyState();
}

class _GboardLetterKeyState extends State<_GboardLetterKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isPressed = _pressed || widget.externallyPressed;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: SizedBox(
        height: widget.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: isPressed ? widget.popupColor : widget.backgroundColor,
                  borderRadius: BorderRadius.circular(widget.radius),
                  boxShadow: [
                    BoxShadow(
                      color: widget.shadowColor,
                      offset: const Offset(0, 1),
                      blurRadius: 0.4,
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    if (widget.superscript != null)
                      Positioned(
                        top: 2 * widget.scale,
                        right: 3 * widget.scale,
                        child: Text(
                          widget.superscript!,
                          style: TextStyle(
                            color: widget.hintColor,
                            fontSize: 8.5 * widget.scale,
                            fontWeight: FontWeight.w500,
                            height: 1.0,
                          ),
                        ),
                      ),
                    Positioned.fill(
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
                  ],
                ),
              ),
            ),
            // Gboard elevated key-preview popup balloon (IMG_2183.png)
            if (isPressed)
              Positioned(
                left: -6 * widget.scale,
                right: -6 * widget.scale,
                top: -(widget.height + 6 * widget.scale),
                height: widget.height + 8 * widget.scale,
                child: Container(
                  decoration: BoxDecoration(
                    color: widget.popupColor,
                    borderRadius: BorderRadius.circular(9 * widget.scale),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      widget.label,
                      style: TextStyle(
                        color: widget.textColor,
                        fontSize: 27 * widget.scale,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GboardActionKey extends StatelessWidget {
  const _GboardActionKey({
    required this.width,
    required this.height,
    required this.radius,
    required this.backgroundColor,
    required this.shadowColor,
    required this.onTap,
    required this.child,
  });

  final double width;
  final double height;
  final double radius;
  final Color backgroundColor;
  final Color shadowColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: const Offset(0, 1),
              blurRadius: 0.4,
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}
