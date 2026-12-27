import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../theme/theme.dart';

/// Shared repair issue label formatting, fallback icon resolution, and image rendering.
class RepairIssueVisual extends StatelessWidget {
  final Map<String, dynamic> issue;
  final double size;
  final double iconSize;

  /// The main colour, unless given.
  final Color? iconColor;
  final double radius;

  const RepairIssueVisual({
    super.key,
    required this.issue,
    this.size = 44,
    this.iconSize = 22,
    this.iconColor,
    this.radius = 12,
  });

  static String shortLabel(String name) {
    var s = name;
    for (final word in [
      ' Replacement',
      ' Repair',
      ' Treatment',
      ' / Data Recovery',
    ]) {
      s = s.replaceAll(word, '');
    }
    s = s.trim();
    return s.isEmpty ? name : s;
  }

  static IconData fallbackIcon(Map<String, dynamic> issue) {
    final key = '${issue['icon'] ?? ''} ${issue['name'] ?? ''}'.toLowerCase();
    bool has(List<String> words) => words.any(key.contains);
    if (has(['water', 'liquid', 'tint'])) return Icons.water_drop_outlined;
    if (has(['front camera', 'selfie'])) return Icons.camera_front_outlined;
    if (has(['camera', 'lens'])) return Icons.photo_camera_outlined;
    if (has(['battery', 'charge cycle'])) {
      return Icons.battery_charging_full_outlined;
    }
    if (has(['charging', 'port', 'plug', 'usb'])) return Icons.power_outlined;
    if (has(['speaker', 'audio', 'sound', 'volume'])) {
      return Icons.volume_up_outlined;
    }
    if (has(['mic', 'microphone'])) return Icons.mic_none_outlined;
    if (has(['back panel', 'back glass', 'housing', 'body'])) {
      return Icons.crop_portrait_outlined;
    }
    if (has(['screen', 'display', 'lcd', 'glass', 'touch'])) {
      return Icons.smartphone_outlined;
    }
    if (has(['button', 'power key', 'home'])) {
      return Icons.radio_button_checked_outlined;
    }
    if (has(['board', 'chip', 'ic', 'logic'])) return Icons.memory_outlined;
    if (has(['software', 'os', 'update', 'cog', 'gear'])) {
      return Icons.settings_suggest_outlined;
    }
    if (has(['network', 'signal', 'wifi', 'sim'])) {
      return Icons.signal_cellular_alt_outlined;
    }
    return Icons.build_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final img = issue['image']?.toString();
    final hasImage = img != null && img.isNotEmpty;
    if (hasImage) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: NetImage(img, height: size, fit: BoxFit.contain),
      );
    }
    return Icon(
      fallbackIcon(issue),
      size: iconSize,
      color: iconColor ?? context.colors.mainInk,
    );
  }
}
