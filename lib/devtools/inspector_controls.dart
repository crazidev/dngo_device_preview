import 'package:dartnative/dartnative.dart';

import '../device_preview/device_preview_state.dart';
import '../device_preview/device_spec.dart';
import 'device_picker_sheet.dart';
import 'network_panel.dart';
import 'studio_theme.dart';

/// Precision 6-tab Inspector Control Deck.
///
/// Sits cleanly **underneath** the display stage when the emulated keyboard is
/// up (or on narrow screens), and docks as a 320pt rail on wide screens when
/// the keyboard is down.
class InspectorControlDeck extends StatelessWidget {
  const InspectorControlDeck({
    super.key,
    required this.controller,
    required this.palette,
    required this.isBottomDock,
    this.bottomScrollInset = 0.0,
    this.onSnapDetent,
  });

  final DevicePreviewController controller;
  final StudioPalette palette;
  final bool isBottomDock;
  final double bottomScrollInset;
  final void Function(DevToolDetent detent)? onSnapDetent;

  @override
  Widget build(BuildContext context) {
    final tab = controller.activeTab.watch(context);
    final kbUp = controller.keyboardVisible.watch(context);
    final detent = controller.sheetDetent.watch(context);
    final device = controller.selectedDevice.watch(context);
    final simBrightness = controller.brightness.watch(context);
    controller.orientation.watch(context);
    controller.freeformWidth.watch(context);
    controller.freeformHeight.watch(context);

    final size = controller.effectiveSize;
    final bp = controller.breakpoint;
    final networkCount = controller.networkLogs.watch(context).length;

    // SMALL DETENT (Collapsed): Compact single-row quick action bar so the
    // canvas expands to fill the rest of the screen height.
    if (isBottomDock && detent == DevToolDetent.small) {
      return Container(
        color: palette.panelBg,
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => onSnapDetent?.call(DevToolDetent.medium),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: palette.cardBg,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: palette.hairline, width: 0.7),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: bp.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          '${device.shortName} · ${size.width.round()}×${size.height.round()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _CompactIconButton(
              icon: CupertinoIcons.keyboard,
              active: kbUp,
              palette: palette,
              onTap: () => controller.toggleKeyboard(),
            ),
            const SizedBox(width: 6),
            _CompactIconButton(
              icon: CupertinoIcons.rotate_right,
              active: false,
              palette: palette,
              onTap: controller.toggleOrientation,
            ),
            const SizedBox(width: 6),
            _CompactIconButton(
              icon: simBrightness == Brightness.dark
                  ? CupertinoIcons.sun_max_fill
                  : CupertinoIcons.moon_fill,
              active: simBrightness == Brightness.dark,
              palette: palette,
              onTap: controller.toggleBrightness,
            ),
            const SizedBox(width: 6),
            _CompactIconButton(
              icon: CupertinoIcons.chevron_up,
              active: true,
              palette: palette,
              onTap: () => onSnapDetent?.call(DevToolDetent.medium),
            ),
          ],
        ),
      );
    }

    final tabs = [
      (InspectorTab.device, CupertinoIcons.device_phone_portrait, 'Device'),
      (InspectorTab.keyboard, CupertinoIcons.keyboard, 'Keyboard'),
      (InspectorTab.display, CupertinoIcons.sun_max, 'Display'),
      (InspectorTab.network, CupertinoIcons.arrow_right_arrow_left, 'Network'),
      (InspectorTab.a11y, CupertinoIcons.textformat_size, 'A11y'),
      (InspectorTab.inspect, CupertinoIcons.viewfinder, 'Inspect'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: palette.panelBg,
        border: Border(
          top: isBottomDock
              ? BorderSide(color: palette.hairline, width: 0.8)
              : BorderSide.none,
          left: !isBottomDock
              ? BorderSide(color: palette.hairline, width: 0.8)
              : BorderSide.none,
        ),
      ),
      child: Column(
        children: [
          // Detent switcher header (Small / Medium / Large) when in native sheet
          if (isBottomDock && onSnapDetent != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    detent == DevToolDetent.large
                        ? 'DevTools · Expanded'
                        : 'DevTools · ${device.shortName}',
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final item in [
                        (DevToolDetent.small, 'S'),
                        (DevToolDetent.medium, 'M'),
                        (DevToolDetent.large, 'L'),
                      ]) ...[
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => onSnapDetent!(item.$1),
                          child: Container(
                            width: 26,
                            height: 22,
                            decoration: BoxDecoration(
                              color: detent == item.$1
                                  ? palette.accent
                                  : palette.controlBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Center(
                              child: Text(
                                item.$2,
                                style: TextStyle(
                                  color: detent == item.$1
                                      ? const Color(0xFFFFFFFF)
                                      : palette.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

          // LARGE DETENT extra live telemetry strip
          if (isBottomDock && detent == DevToolDetent.large)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: palette.cardBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: palette.hairline, width: 0.7),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${size.width.round()}×${size.height.round()} pt @${device.pixelRatio}x',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      bp.name,
                      style: TextStyle(
                        color: bp.color,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'KB ${controller.effectiveTotalKeyboardInset.round()}pt',
                      style: TextStyle(
                        color: kbUp ? palette.warning : palette.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Top segmented tab bar
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: palette.hairline, width: 0.6),
              ),
            ),
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => controller.activeTab.value = tabs[i].$1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: tab == tabs[i].$1
                              ? palette.accent
                              : palette.controlBg,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  tabs[i].$2,
                                  size: 13,
                                  color: tab == tabs[i].$1
                                      ? const Color(0xFFFFFFFF)
                                      : palette.textSecondary,
                                ),
                                if (tabs[i].$1 == InspectorTab.keyboard &&
                                    kbUp) ...[
                                  const SizedBox(width: 3),
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: tab == tabs[i].$1
                                          ? const Color(0xFFFFFFFF)
                                          : palette.warning,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                                if (tabs[i].$1 == InspectorTab.network &&
                                    networkCount > 0) ...[
                                  const SizedBox(width: 3),
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: tab == tabs[i].$1
                                          ? const Color(0xFFFFFFFF)
                                          : palette.success,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tabs[i].$3,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: tab == tabs[i].$1
                                    ? const Color(0xFFFFFFFF)
                                    : palette.textPrimary,
                                fontSize: 10,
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
          ),
          // Active tab panel body (extra bottom inset lets you scroll controls
          // up above the device keyboard while the bar itself stays anchored).
          Expanded(
            child: tab == InspectorTab.network
                ? NetworkPanel(controller: controller, palette: palette)
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      14,
                      12,
                      14,
                      28 + bottomScrollInset,
                    ),
                    children: [
                      switch (tab) {
                        InspectorTab.device => _DeviceTab(
                            controller: controller,
                            palette: palette,
                          ),
                        InspectorTab.keyboard => _KeyboardTab(
                            controller: controller,
                            palette: palette,
                          ),
                        InspectorTab.display => _DisplayTab(
                            controller: controller,
                            palette: palette,
                          ),
                        InspectorTab.a11y => _A11yTab(
                            controller: controller,
                            palette: palette,
                          ),
                        InspectorTab.inspect => _InspectTab(
                            controller: controller,
                            palette: palette,
                          ),
                        InspectorTab.network => const SizedBox.shrink(),
                      },
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _DeviceTab extends StatelessWidget {
  const _DeviceTab({required this.controller, required this.palette});

  final DevicePreviewController controller;
  final StudioPalette palette;

  @override
  Widget build(BuildContext context) {
    final active = controller.selectedDevice.watch(context);
    final orientation = controller.orientation.watch(context);
    final showFrame = controller.showFrame.watch(context);
    final fw = controller.freeformWidth.watch(context);
    final fh = controller.freeformHeight.watch(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Active device summary card + "All Devices" sheet button
        GestureDetector(
          onTap: () => showDevicePickerSheet(
            context,
            controller: controller,
            palette: palette,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.hairline, width: 0.7),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        active.name,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${controller.effectiveSize.width.round()} × ${controller.effectiveSize.height.round()} pt  ·  @${active.pixelRatio}x  ·  ${active.platformLabel}',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Catalog',
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 14,
                  color: palette.accent,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _SectionLabel('QUICK SWITCH', palette),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final d in DeviceCatalog.quickPicks)
              _ChoiceChip(
                label: d.shortName,
                selected: d.id == active.id,
                palette: palette,
                onTap: () => controller.selectDevice(d),
              ),
          ],
        ),
        if (active.isFreeform) ...[
          const SizedBox(height: 12),
          _SectionLabel(
            'FREEFORM VIEWPORT (${fw.round()} × ${fh.round()} pt)',
            palette,
          ),
          const SizedBox(height: 4),
          _SliderRow(
            label: 'Width',
            valueLabel: '${fw.round()}pt',
            value: fw,
            min: 280,
            max: 1280,
            palette: palette,
            onChanged: (v) => controller.freeformWidth.value = v,
          ),
          _SliderRow(
            label: 'Height',
            valueLabel: '${fh.round()}pt',
            value: fh,
            min: 480,
            max: 1200,
            palette: palette,
            onChanged: (v) => controller.freeformHeight.value = v,
          ),
        ],
        const SizedBox(height: 12),
        _ToggleRow(
          label: 'Landscape Orientation',
          subtitle: orientation == PreviewOrientation.landscape
              ? 'Rotated 90° (landscape safe areas)'
              : 'Portrait orientation',
          value: orientation == PreviewOrientation.landscape,
          palette: palette,
          onChanged: (_) => controller.toggleOrientation(),
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Hardware Device Frame',
          subtitle: 'Titanium bezel, Dynamic Island & buttons',
          value: showFrame,
          palette: palette,
          onChanged: (v) => controller.showFrame.value = v,
        ),
      ],
    );
  }
}

class _KeyboardTab extends StatelessWidget {
  const _KeyboardTab({required this.controller, required this.palette});

  final DevicePreviewController controller;
  final StudioPalette palette;

  @override
  Widget build(BuildContext context) {
    final kbUp = controller.keyboardVisible.watch(context);
    final syncHostKb = controller.syncWithDeviceKeyboard.watch(context);
    final kbStyle = controller.keyboardStyle.watch(context);
    final kbMode = controller.keyboardMode.watch(context);
    final safariBar = controller.showSafariAccessoryBar.watch(context);
    final buffer = controller.keyboardBuffer.watch(context);
    final totalInset = controller.effectiveTotalKeyboardInset;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ToggleRow(
          label: 'Native Software Keyboard',
          subtitle: kbUp
              ? (controller.isFloatingKeyboard
                  ? 'Floating iPad/Desktop keyboard · drag to move'
                  : 'Display on top · viewInsets.bottom = ${totalInset.round()}pt')
              : 'Hidden · toggle ON to emulate keyboard & split layout',
          value: kbUp,
          palette: palette,
          onChanged: (v) => controller.toggleKeyboard(v),
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Sync with Phone Keyboard',
          subtitle: syncHostKb
              ? 'Auto-opens & flashes pressed keys when phone keyboard types'
              : 'Manual toggle only',
          value: syncHostKb,
          palette: palette,
          onChanged: (v) => controller.syncWithDeviceKeyboard.value = v,
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Safari Accessory Bar (^ v ✓)',
          subtitle: safariBar
              ? 'Floating Safari prev/next & done pill (+58pt inset)'
              : 'Hidden · keyboard sheet only',
          value: safariBar,
          palette: palette,
          onChanged: (v) => controller.showSafariAccessoryBar.value = v,
        ),
        const SizedBox(height: 12),
        _SectionLabel('KEYBOARD PLATFORM STYLE', palette),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in [
              (KeyboardStyleMode.auto, 'Auto'),
              (KeyboardStyleMode.ios, 'iOS 26 / 27'),
              (KeyboardStyleMode.gboardIos, 'Gboard iOS'),
              (KeyboardStyleMode.android, 'Android'),
            ])
              _ChoiceChip(
                label: item.$2,
                selected: kbStyle == item.$1,
                palette: palette,
                onTap: () => controller.keyboardStyle.value = item.$1,
              ),
          ],
        ),
        const SizedBox(height: 12),
        _SectionLabel('KEYBOARD LAYOUT PAGE', palette),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final item in [
              (KeyboardMode.alpha, 'ABC'),
              (KeyboardMode.numeric, '123 / #'),
              (KeyboardMode.emoji, 'Emoji'),
            ]) ...[
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _ChoiceChip(
                    label: item.$2,
                    selected: kbMode == item.$1,
                    palette: palette,
                    expand: true,
                    onTap: () {
                      controller.keyboardMode.value = item.$1;
                      if (!kbUp) controller.toggleKeyboard(true);
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        _SectionLabel('LIVE INPUT BUFFER', palette),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: palette.hairline, width: 0.7),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  buffer.isEmpty
                      ? '(empty — tap keys on the device above)'
                      : buffer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: buffer.isEmpty
                        ? palette.textTertiary
                        : palette.textPrimary,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  controller.keyboardBuffer.value =
                      'Testing iOS safe-area lift!';
                  if (!kbUp) controller.toggleKeyboard(true);
                },
                child: Text(
                  'Sample',
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => controller.keyboardBuffer.value = '',
                child: Text(
                  'Clear',
                  style: TextStyle(
                    color: palette.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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

class _DisplayTab extends StatefulWidget {
  const _DisplayTab({required this.controller, required this.palette});

  final DevicePreviewController controller;
  final StudioPalette palette;

  @override
  State<_DisplayTab> createState() => _DisplayTabState();
}

class _DisplayTabState extends State<_DisplayTab> {
  late final TextEditingController _urlController;
  String _lastUrlText = '';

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
    _lastUrlText = widget.controller.webUrl.value;
    _urlController = TextEditingController(text: _lastUrlText);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _submitUrl() {
    widget.controller.flashKey('return');
    widget.controller.loadWebUrl(_urlController.text);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final palette = widget.palette;
    final brightness = controller.brightness.watch(context);
    final studioDark = controller.studioDarkMode.watch(context);
    final zoom = controller.zoomMode.watch(context);
    final canvasZoom = controller.canvasZoom.watch(context);
    final demo = controller.activeDemo.watch(context);
    final currentUrl = controller.webUrl.watch(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('LOAD WEBPAGE / WEBSITE', palette),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.go,
                onChanged: (value) {
                  controller.mirrorHostTextChange(_lastUrlText, value);
                  _lastUrlText = value;
                },
                onSubmitted: (_) => _submitUrl(),
                style: TextStyle(color: palette.textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'https://example.com',
                  filled: true,
                  fillColor: palette.cardBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.hairline, width: 0.8),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.hairline, width: 0.8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.accent, width: 1.4),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: _submitUrl,
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Center(
                  child: Text(
                    'Load',
                    style: TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final site in _quickSites)
              _ChoiceChip(
                label: site.$1,
                selected:
                    demo == DemoScreenId.web &&
                    currentUrl.contains(site.$1),
                palette: palette,
                onTap: () {
                  _urlController.text = site.$2;
                  controller.loadWebUrl(site.$2);
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Status, headers, query, and JSON bodies are in the Network tab.',
          style: TextStyle(color: palette.textTertiary, fontSize: 11.5),
        ),
        const SizedBox(height: 12),
        _SectionLabel('CANVAS ZOOM (PINCH OR SLIDE)', palette),
        const SizedBox(height: 6),
        _SliderRow(
          label: 'Canvas Zoom',
          valueLabel: '${(canvasZoom * 100).round()}%',
          value: canvasZoom,
          min: 0.5,
          max: 3.0,
          palette: palette,
          onChanged: controller.setCanvasZoom,
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final preset in [0.5, 0.75, 1.0, 1.5, 2.0, 2.5])
              _ChoiceChip(
                label: '${(preset * 100).round()}%',
                selected: (canvasZoom - preset).abs() < 0.04,
                palette: palette,
                onTap: () => controller.setCanvasZoom(preset),
              ),
            _ChoiceChip(
              label: 'Reset',
              selected: false,
              palette: palette,
              onTap: controller.resetCanvasZoom,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SectionLabel('VIEWPORT SCALING', palette),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final item in [
              (ZoomMode.fit, 'Fit Stage'),
              (ZoomMode.zoom75, '75%'),
              (ZoomMode.actual100, '100% 1:1'),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _ChoiceChip(
                    label: item.$2,
                    selected: zoom == item.$1,
                    palette: palette,
                    expand: true,
                    onTap: () => controller.zoomMode.value = item.$1,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _ToggleRow(
          label: 'Simulated Device Dark Mode',
          subtitle: 'Updates simulated MediaQuery brightness & keyboard',
          value: brightness == Brightness.dark,
          palette: palette,
          onChanged: (v) => controller.brightness.value = v
              ? Brightness.dark
              : Brightness.light,
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Studio Chrome Dark Mode',
          subtitle: 'Switches devtool canvas & native AppBar trait',
          value: studioDark,
          palette: palette,
          onChanged: (v) => controller.studioDarkMode.value = v,
        ),
        const SizedBox(height: 12),
        _SectionLabel('TARGET SCREEN UNDER TEST', palette),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in [
              (DemoScreenId.web, 'Web Browser'),
              (DemoScreenId.messages, 'Messages (Keyboard)'),
              (DemoScreenId.store, 'Store (Responsive Grid)'),
              (DemoScreenId.checkout, 'Checkout (Safe Area)'),
              (DemoScreenId.typeScale, 'Typography & A11y'),
            ])
              _ChoiceChip(
                label: item.$2,
                selected: demo == item.$1,
                palette: palette,
                onTap: () => controller.activeDemo.value = item.$1,
              ),
          ],
        ),
      ],
    );
  }
}

class _A11yTab extends StatelessWidget {
  const _A11yTab({required this.controller, required this.palette});

  final DevicePreviewController controller;
  final StudioPalette palette;

  @override
  Widget build(BuildContext context) {
    final scale = controller.textScaleFactor.watch(context);
    final bold = controller.boldText.watch(context);
    final contrast = controller.highContrast.watch(context);
    final reduceMotion = controller.disableAnimations.watch(context);
    final locale = controller.locale.watch(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SliderRow(
          label: 'Dynamic Type Scale',
          valueLabel: '${(scale * 100).round()}%',
          value: scale,
          min: 0.8,
          max: 2.0,
          palette: palette,
          onChanged: (v) => controller.textScaleFactor.value = v,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final preset in [0.85, 1.0, 1.3, 1.6, 2.0])
              _ChoiceChip(
                label: '${(preset * 100).round()}%',
                selected: (scale - preset).abs() < 0.04,
                palette: palette,
                onTap: () => controller.textScaleFactor.value = preset,
              ),
          ],
        ),
        const SizedBox(height: 12),
        _ToggleRow(
          label: 'Bold Text',
          subtitle: 'Simulates iOS Accessibility Bold Text',
          value: bold,
          palette: palette,
          onChanged: (v) => controller.boldText.value = v,
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'High Contrast',
          subtitle: 'Boosts borders & secondary label contrast',
          value: contrast,
          palette: palette,
          onChanged: (v) => controller.highContrast.value = v,
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Reduce Motion',
          subtitle: 'Reports disableAnimations = true',
          value: reduceMotion,
          palette: palette,
          onChanged: (v) => controller.disableAnimations.value = v,
        ),
        const SizedBox(height: 12),
        _SectionLabel('SIMULATED LOCALE & DIRECTION', palette),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final loc in PreviewLocale.all)
              _ChoiceChip(
                label: loc.label,
                selected: loc.code == locale.code,
                palette: palette,
                onTap: () => controller.locale.value = loc,
              ),
          ],
        ),
      ],
    );
  }
}

class _InspectTab extends StatelessWidget {
  const _InspectTab({required this.controller, required this.palette});

  final DevicePreviewController controller;
  final StudioPalette palette;

  @override
  Widget build(BuildContext context) {
    final safeAreas = controller.showSafeAreas.watch(context);
    final grid = controller.showGrid.watch(context);
    final rulers = controller.showRulers.watch(context);
    final device = controller.selectedDevice.watch(context);
    controller.orientation.watch(context);
    controller.keyboardVisible.watch(context);

    final size = controller.effectiveSize;
    final pad = controller.effectiveSafeArea;
    final kb = controller.effectiveKeyboardHeight;
    final bp = controller.breakpoint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ToggleRow(
          label: 'Safe Area & Inset Visualizer',
          subtitle: 'Highlights notch, home indicator & keyboard inset',
          value: safeAreas,
          palette: palette,
          onChanged: (v) => controller.showSafeAreas.value = v,
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Responsive Column Grid',
          subtitle: 'Overlays ${bp.columns}-column layout guides',
          value: grid,
          palette: palette,
          onChanged: (v) => controller.showGrid.value = v,
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Viewport Dimension Rulers',
          subtitle: 'Shows live pt width, height & breakpoint',
          value: rulers,
          palette: palette,
          onChanged: (v) => controller.showRulers.value = v,
        ),
        const SizedBox(height: 12),
        _SectionLabel('LIVE MEDIAQUERY TELEMETRY', palette),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.hairline, width: 0.7),
          ),
          child: Column(
            children: [
              _MetricLine(
                'size',
                '${size.width.round()} × ${size.height.round()} pt',
                palette,
              ),
              _MetricLine('devicePixelRatio', '${device.pixelRatio}x', palette),
              _MetricLine('breakpoint', bp.name, palette),
              _MetricLine(
                'padding (L/T/R/B)',
                '${pad.left.round()} / ${pad.top.round()} / ${pad.right.round()} / ${pad.bottom.round()}',
                palette,
              ),
              _MetricLine('viewInsets.bottom', '${kb.round()} pt', palette),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: controller.resetAll,
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              color: palette.controlBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                'Reset All Simulation Settings',
                style: TextStyle(
                  color: palette.danger,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, this.palette);

  final String text;
  final StudioPalette palette;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: palette.textTertiary,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
    this.expand = false,
  });

  final String label;
  final bool selected;
  final StudioPalette palette;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? palette.accent : palette.cardBg,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? palette.accent : palette.hairline,
            width: 0.8,
          ),
        ),
        child: expand
            ? Center(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected
                        ? const Color(0xFFFFFFFF)
                        : palette.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  color: selected
                      ? const Color(0xFFFFFFFF)
                      : palette.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.palette,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final StudioPalette palette;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline, width: 0.7),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            activeTrackColor: palette.accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.palette,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final StudioPalette palette;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline, width: 0.7),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                valueLabel,
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: palette.accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine(this.name, this.val, this.palette);

  final String name;
  final String val;
  final StudioPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            name,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            val,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactIconButton extends StatelessWidget {
  const _CompactIconButton({
    required this.icon,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final StudioPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: active ? palette.accent : palette.cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? palette.accent : palette.hairline,
            width: 0.7,
          ),
        ),
        child: Center(
          child: Icon(
            icon,
            size: 16,
            color: active ? const Color(0xFFFFFFFF) : palette.textPrimary,
          ),
        ),
      ),
    );
  }
}
