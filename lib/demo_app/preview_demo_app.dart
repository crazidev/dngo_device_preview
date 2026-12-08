import 'package:dartnative/dartnative.dart';

import '../device_preview/device_preview_scope.dart';
import '../device_preview/device_preview_state.dart';
import 'web_preview_surface.dart';

/// Live iOS-first target app mounted *inside* [DevicePreviewScope].
///
/// Every screen reacts dynamically to simulated screen size, breakpoints,
/// safe areas, keyboard `viewInsets.bottom`, dark/light mode, text scale,
/// bold text, high contrast, and RTL locales — demonstrating how `device_preview`
/// surfaces real layout bugs before they reach users.
class PreviewDemoApp extends StatelessWidget {
  const PreviewDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final media = DevicePreviewScope.of(context);
    final controller = DevicePreviewScope.controllerOf(context);
    final activeDemo = controller.activeDemo.watch(context);

    final bg = media.isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
    final card = media.isDark
        ? (media.highContrast
              ? const Color(0xFF1F1F24)
              : const Color(0xFF1C1C1E))
        : const Color(0xFFFFFFFF);
    final fg = media.isDark ? const Color(0xFFFFFFFF) : const Color(0xFF111114);
    final muted = media.isDark
        ? (media.highContrast
              ? const Color(0xFFD1D1D6)
              : const Color(0xFF8E8E93))
        : (media.highContrast
              ? const Color(0xFF3A3A3C)
              : const Color(0xFF636366));
    final border = media.highContrast
        ? (media.isDark ? const Color(0xFF636366) : const Color(0xFF8E8E93))
        : (media.isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA));
    final accent = media.isDark
        ? const Color(0xFF0A84FF)
        : const Color(0xFF007AFF);

    return Container(
      color: bg,
      padding: EdgeInsets.only(
        top: media.padding.top,
        left: media.padding.left,
        right: media.padding.right,
        // Lift content cleanly above the emulated keyboard, or respect home indicator.
        bottom: media.isKeyboardOpen
            ? media.viewInsets.bottom
            : media.padding.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Simulated iOS Navigation Bar
          _SimulatedNavBar(
            media: media,
            activeDemo: activeDemo,
            fg: fg,
            muted: muted,
            border: border,
            accent: accent,
            onSelectDemo: (d) => controller.activeDemo.value = d,
          ),
          // Active Demo Body
          Expanded(
            child: switch (activeDemo) {
              DemoScreenId.web => WebPreviewSurface(controller: controller),
              DemoScreenId.messages => _MessagesDemo(
                media: media,
                controller: controller,
                card: card,
                fg: fg,
                muted: muted,
                border: border,
                accent: accent,
              ),
              DemoScreenId.store => _StoreGridDemo(
                media: media,
                card: card,
                fg: fg,
                muted: muted,
                border: border,
                accent: accent,
              ),
              DemoScreenId.checkout => _CheckoutFormDemo(
                media: media,
                controller: controller,
                card: card,
                fg: fg,
                muted: muted,
                border: border,
                accent: accent,
              ),
              DemoScreenId.typeScale => _TypeScaleDemo(
                media: media,
                card: card,
                fg: fg,
                muted: muted,
                border: border,
                accent: accent,
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _SimulatedNavBar extends StatelessWidget {
  const _SimulatedNavBar({
    required this.media,
    required this.activeDemo,
    required this.fg,
    required this.muted,
    required this.border,
    required this.accent,
    required this.onSelectDemo,
  });

  final SimulatedMediaData media;
  final DemoScreenId activeDemo;
  final Color fg;
  final Color muted;
  final Color border;
  final Color accent;
  final void Function(DemoScreenId) onSelectDemo;

  String _titleFor(DemoScreenId id) {
    if (media.locale.code == 'fr_FR') {
      return switch (id) {
        DemoScreenId.web => 'Navigateur',
        DemoScreenId.messages => 'Messages',
        DemoScreenId.store => 'Boutique',
        DemoScreenId.checkout => 'Paiement',
        DemoScreenId.typeScale => 'Typographie',
      };
    }
    if (media.locale.code == 'ar_SA') {
      return switch (id) {
        DemoScreenId.web => 'المتصفح',
        DemoScreenId.messages => 'الرسائل',
        DemoScreenId.store => 'المتجر',
        DemoScreenId.checkout => 'الدفع',
        DemoScreenId.typeScale => 'النصوص',
      };
    }
    if (media.locale.code == 'ja_JP') {
      return switch (id) {
        DemoScreenId.web => 'ウェブ',
        DemoScreenId.messages => 'メッセージ',
        DemoScreenId.store => 'ストア',
        DemoScreenId.checkout => 'お会計',
        DemoScreenId.typeScale => '文字サイズ',
      };
    }
    return switch (id) {
      DemoScreenId.web => 'Web Browser',
      DemoScreenId.messages => 'Messages',
      DemoScreenId.store => 'Store Grid',
      DemoScreenId.checkout => 'Checkout',
      DemoScreenId.typeScale => 'Type & A11y',
    };
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (DemoScreenId.web, CupertinoIcons.globe, 'Web'),
      (DemoScreenId.messages, CupertinoIcons.chat_bubble_2_fill, 'Chat'),
      (DemoScreenId.store, CupertinoIcons.square_grid_2x2_fill, 'Grid'),
      (DemoScreenId.checkout, CupertinoIcons.creditcard_fill, 'Form'),
      (DemoScreenId.typeScale, CupertinoIcons.textformat_size, 'Type'),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border, width: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: media.isRtl
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _titleFor(activeDemo),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: media.isRtl ? TextAlign.right : TextAlign.left,
                  style: TextStyle(
                    color: fg,
                    fontSize: media.scaleFont(22),
                    fontWeight: media.resolveWeight(FontWeight.w700),
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: media.breakpoint.color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${media.size.width.round()}×${media.size.height.round()}',
                  style: TextStyle(
                    color: media.breakpoint.color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < tabs.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: GestureDetector(
                    onTap: () => onSelectDemo(tabs[i].$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: activeDemo == tabs[i].$1
                            ? accent
                            : border.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            tabs[i].$2,
                            size: 13,
                            color: activeDemo == tabs[i].$1
                                ? const Color(0xFFFFFFFF)
                                : muted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            tabs[i].$3,
                            style: TextStyle(
                              color: activeDemo == tabs[i].$1
                                  ? const Color(0xFFFFFFFF)
                                  : fg,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Interactive Messages screen demonstrating live keyboard `viewInsets` lift.
class _MessagesDemo extends StatelessWidget {
  const _MessagesDemo({
    required this.media,
    required this.controller,
    required this.card,
    required this.fg,
    required this.muted,
    required this.border,
    required this.accent,
  });

  final SimulatedMediaData media;
  final DevicePreviewController controller;
  final Color card;
  final Color fg;
  final Color muted;
  final Color border;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final messages = controller.demoMessages.watch(context);
    final buffer = controller.keyboardBuffer.watch(context);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              for (final msg in messages)
                Align(
                  alignment: msg.isMe
                      ? (media.isRtl
                            ? Alignment.centerLeft
                            : Alignment.centerRight)
                      : (media.isRtl
                            ? Alignment.centerRight
                            : Alignment.centerLeft),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    constraints: BoxConstraints(
                      maxWidth: media.size.width * 0.76,
                    ),
                    decoration: BoxDecoration(
                      color: msg.isMe ? accent : card,
                      borderRadius: BorderRadius.circular(18),
                      border: msg.isMe
                          ? null
                          : Border.all(color: border, width: 0.7),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          msg.text,
                          textWidthBasis: TextWidthBasis.longestLine,
                          style: TextStyle(
                            color: msg.isMe ? const Color(0xFFFFFFFF) : fg,
                            fontSize: media.scaleFont(14),
                            fontWeight: media.resolveWeight(FontWeight.w400),
                            height: 1.32,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          msg.time,
                          style: TextStyle(
                            color: msg.isMe ? const Color(0xCCFFFFFF) : muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Keyboard-attached bottom composer bar (rides right above emulated keyboard!)
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: card,
            border: Border(top: BorderSide(color: border, width: 0.6)),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => controller.toggleKeyboard(true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: media.isDark
                          ? const Color(0xFF2C2C2E)
                          : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: media.isKeyboardOpen ? accent : border,
                        width: media.isKeyboardOpen ? 1.4 : 0.8,
                      ),
                    ),
                    child: Text(
                      buffer.isEmpty
                          ? (media.isKeyboardOpen
                                ? 'Type on emulated keyboard…'
                                : 'Tap to open native keyboard…')
                          : '$buffer|',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: buffer.isEmpty ? muted : fg,
                        fontSize: media.scaleFont(14),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: controller.submitKeyboardInput,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      CupertinoIcons.arrow_up,
                      size: 18,
                      color: Color(0xFFFFFFFF),
                    ),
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

/// Responsive multi-column grid adapting automatically to simulated width.
class _StoreGridDemo extends StatelessWidget {
  const _StoreGridDemo({
    required this.media,
    required this.card,
    required this.fg,
    required this.muted,
    required this.border,
    required this.accent,
  });

  final SimulatedMediaData media;
  final Color card;
  final Color fg;
  final Color muted;
  final Color border;
  final Color accent;

  static const _items = [
    (
      'Studio Display',
      '\$1,599',
      CupertinoIcons.desktopcomputer,
      Color(0xFF0A84FF),
    ),
    ('AirPods Pro 3', '\$249', CupertinoIcons.headphones, Color(0xFF30D158)),
    (
      'iPad Air M4',
      '\$599',
      CupertinoIcons.device_laptop,
      Color(0xFFFF9F0A),
    ),
    ('Watch Ultra', '\$799', CupertinoIcons.clock_fill, Color(0xFFFF453A)),
    ('Mac mini M4', '\$599', CupertinoIcons.cube_box_fill, Color(0xFF5E5CE6)),
    (
      'Magic Trackpad',
      '\$129',
      CupertinoIcons.hand_draw_fill,
      Color(0xFF32ADE6),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cols = media.size.width >= 900
        ? 4
        : media.size.width >= 600
        ? 3
        : media.size.width >= 380
        ? 2
        : 1;

    final rows = <List<int>>[];
    for (var i = 0; i < _items.length; i += cols) {
      final end = (i + cols).clamp(0, _items.length);
      rows.add([for (var j = i; j < end; j++) j]);
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            '$cols-column adaptive layout · ${media.breakpoint.name}',
            style: TextStyle(
              color: muted,
              fontSize: media.scaleFont(12),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var idx = 0; idx < row.length; idx++) ...[
                  if (idx > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _ProductTile(
                      title: _items[row[idx]].$1,
                      price: _items[row[idx]].$2,
                      icon: _items[row[idx]].$3,
                      tint: _items[row[idx]].$4,
                      media: media,
                      card: card,
                      fg: fg,
                      muted: muted,
                      border: border,
                      accent: accent,
                    ),
                  ),
                ],
                for (var pad = row.length; pad < cols; pad++) ...[
                  const SizedBox(width: 10),
                  const Expanded(child: SizedBox()),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.title,
    required this.price,
    required this.icon,
    required this.tint,
    required this.media,
    required this.card,
    required this.fg,
    required this.muted,
    required this.border,
    required this.accent,
  });

  final String title;
  final String price;
  final IconData icon;
  final Color tint;
  final SimulatedMediaData media;
  final Color card;
  final Color fg;
  final Color muted;
  final Color border;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: Icon(icon, size: 19, color: tint)),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: media.scaleFont(14),
              fontWeight: media.resolveWeight(FontWeight.w600),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            price,
            style: TextStyle(
              color: accent,
              fontSize: media.scaleFont(13),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Checkout form screen for testing input focus, keyboard lift, and safe area CTA.
class _CheckoutFormDemo extends StatelessWidget {
  const _CheckoutFormDemo({
    required this.media,
    required this.controller,
    required this.card,
    required this.fg,
    required this.muted,
    required this.border,
    required this.accent,
  });

  final SimulatedMediaData media;
  final DevicePreviewController controller;
  final Color card;
  final Color fg;
  final Color muted;
  final Color border;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final buffer = controller.keyboardBuffer.watch(context);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              _FormFieldBox(
                label: 'Cardholder Name',
                value: buffer.isEmpty ? 'Jane Appleseed' : buffer,
                active: media.isKeyboardOpen,
                media: media,
                card: card,
                fg: fg,
                muted: muted,
                border: border,
                accent: accent,
                onTap: () => controller.toggleKeyboard(true),
              ),
              const SizedBox(height: 12),
              _FormFieldBox(
                label: 'Shipping Address',
                value: 'One Apple Park Way, Cupertino',
                active: false,
                media: media,
                card: card,
                fg: fg,
                muted: muted,
                border: border,
                accent: accent,
                onTap: () => controller.toggleKeyboard(true),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: 0.8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total (incl. tax)',
                      style: TextStyle(
                        color: muted,
                        fontSize: media.scaleFont(13),
                      ),
                    ),
                    Text(
                      '\$268.92',
                      style: TextStyle(
                        color: fg,
                        fontSize: media.scaleFont(16),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          child: GestureDetector(
            onTap: () => controller.toggleKeyboard(false),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(
                child: Text(
                  'Pay with Apple Pay',
                  style: TextStyle(
                    color: const Color(0xFFFFFFFF),
                    fontSize: media.scaleFont(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FormFieldBox extends StatelessWidget {
  const _FormFieldBox({
    required this.label,
    required this.value,
    required this.active,
    required this.media,
    required this.card,
    required this.fg,
    required this.muted,
    required this.border,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool active;
  final SimulatedMediaData media;
  final Color card;
  final Color fg;
  final Color muted;
  final Color border;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? accent : border,
            width: active ? 1.5 : 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: active ? accent : muted,
                fontSize: media.scaleFont(11),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: fg,
                fontSize: media.scaleFont(15),
                fontWeight: media.resolveWeight(FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dynamic Type & Accessibility stress-test screen.
class _TypeScaleDemo extends StatelessWidget {
  const _TypeScaleDemo({
    required this.media,
    required this.card,
    required this.fg,
    required this.muted,
    required this.border,
    required this.accent,
  });

  final SimulatedMediaData media;
  final Color card;
  final Color fg;
  final Color muted;
  final Color border;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final samples = [
      ('Large Title', 28.0, FontWeight.w700),
      ('Headline', 17.0, FontWeight.w600),
      ('Body Copy', 15.0, FontWeight.w400),
      ('Caption', 12.0, FontWeight.w500),
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border, width: 0.8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Scale ${(media.textScaleFactor * 100).round()}% · ${media.locale.nativeName}',
                style: TextStyle(
                  color: accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                media.boldText ? 'Bold ON' : 'Regular',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ),
        for (final s in samples)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border, width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: media.isRtl
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  '${s.$1} (${(s.$2 * media.textScaleFactor).toStringAsFixed(1)}pt)',
                  style: TextStyle(color: muted, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  'Responsive typography adapts cleanly across every screen.',
                  textAlign: media.isRtl ? TextAlign.right : TextAlign.left,
                  style: TextStyle(
                    color: fg,
                    fontSize: media.scaleFont(s.$2),
                    fontWeight: media.resolveWeight(s.$3),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
