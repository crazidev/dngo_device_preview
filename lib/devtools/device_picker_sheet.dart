import 'package:dartnative/dartnative.dart';

import '../device_preview/device_preview_state.dart';
import '../device_preview/device_spec.dart';
import 'studio_theme.dart';

/// Opens a native iOS detent sheet (`UISheetPresentationController` via
/// DartNative's `showModalSheet`) to browse and select any device from the
/// `device_preview` catalog.
Future<void> showDevicePickerSheet(
  BuildContext context, {
  required DevicePreviewController controller,
  required StudioPalette palette,
}) {
  return showModalSheet<void>(
    context: context,
    detent: SheetDetent.large,
    showDragHandle: true,
    builder: (sheetCtx) => _DevicePickerContent(
      controller: controller,
      palette: palette,
      onPicked: (device) {
        controller.selectDevice(device);
        Navigator.pop(sheetCtx);
      },
    ),
  );
}

class _DevicePickerContent extends StatelessWidget {
  const _DevicePickerContent({
    required this.controller,
    required this.palette,
    required this.onPicked,
  });

  final DevicePreviewController controller;
  final StudioPalette palette;
  final void Function(DeviceSpec) onPicked;

  @override
  Widget build(BuildContext context) {
    final active = controller.selectedDevice.watch(context);

    final sections = <(String, List<DeviceSpec>)>[
      (
        'iPhone',
        DeviceCatalog.all
            .where(
              (d) =>
                  d.platform == SimulatedPlatform.ios &&
                  d.category == DeviceCategory.phone,
            )
            .toList(),
      ),
      (
        'iPad',
        DeviceCatalog.all
            .where(
              (d) =>
                  d.platform == SimulatedPlatform.ios &&
                  d.category == DeviceCategory.tablet,
            )
            .toList(),
      ),
      (
        'Android & Foldables',
        DeviceCatalog.all
            .where((d) => d.platform == SimulatedPlatform.android)
            .toList(),
      ),
      (
        'Desktop & Freeform',
        DeviceCatalog.all
            .where(
              (d) =>
                  d.category == DeviceCategory.desktop ||
                  d.category == DeviceCategory.freeform,
            )
            .toList(),
      ),
    ];

    return Container(
      color: palette.panelBg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Device Catalog',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${DeviceCatalog.all.length} presets ported from device_preview',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: palette.controlBg,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        CupertinoIcons.xmark,
                        size: 15,
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.hairline),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                for (final section in sections) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                    child: Text(
                      section.$1.toUpperCase(),
                      style: TextStyle(
                        color: palette.textTertiary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: palette.cardBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.hairline, width: 0.7),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < section.$2.length; i++) ...[
                          if (i > 0)
                            Divider(height: 1, color: palette.hairline),
                          _DeviceRow(
                            device: section.$2[i],
                            selected: section.$2[i].id == active.id,
                            palette: palette,
                            onTap: () => onPicked(section.$2[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.device,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final DeviceSpec device;
  final bool selected;
  final StudioPalette palette;
  final VoidCallback onTap;

  IconData _iconFor(DeviceSpec d) => switch (d.category) {
    DeviceCategory.phone => CupertinoIcons.device_phone_portrait,
    DeviceCategory.tablet => CupertinoIcons.device_laptop,
    DeviceCategory.foldable => CupertinoIcons.rectangle_split_3x1,
    DeviceCategory.desktop => CupertinoIcons.desktopcomputer,
    DeviceCategory.freeform => CupertinoIcons.arrow_up_left_arrow_down_right,
  };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        color: selected ? palette.accentTint : const Color(0x00000000),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: selected ? palette.accent : palette.controlBg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Center(
                child: Icon(
                  _iconFor(device),
                  size: 18,
                  color: selected
                      ? const Color(0xFFFFFFFF)
                      : palette.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${device.screenSize.width.round()}×${device.screenSize.height.round()} pt  ·  @${device.pixelRatio}x  ·  KB ${device.portraitKeyboardHeight.round()}pt',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(
                CupertinoIcons.checkmark_circle_fill,
                size: 20,
                color: palette.accent,
              ),
          ],
        ),
      ),
    );
  }
}
