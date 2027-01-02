import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/theme.dart';

/// The supplied line icons, each with the Material icon that stands in for it.
///
/// The files are Lucide's (ISC licence, `assets/icons/LUCIDE-LICENSE.txt`).
enum AppGlyph {
  alert('circle_alert', Icons.error_outline_rounded),
  arrowLeft('arrow_left', Icons.arrow_back_rounded),
  arrowRight('arrow_right', Icons.arrow_forward_rounded),
  archive('archive', Icons.inventory_2_outlined),
  award('award', Icons.workspace_premium_outlined),
  bag('shopping_bag', Icons.shopping_bag_outlined),
  battery('battery_full', Icons.battery_full_rounded),
  bell('bell', Icons.notifications_none_rounded),
  bookmark('bookmark', Icons.bookmark_border_rounded),
  box('box', Icons.inventory_2_outlined),
  calendar('calendar', Icons.calendar_today_outlined),
  call('phone', Icons.call_outlined),
  camera('camera', Icons.photo_camera_outlined),
  check('check', Icons.check_rounded),
  checklist('clipboard_check', Icons.assignment_turned_in_outlined),
  chevronDown('chevron_down', Icons.expand_more_rounded),
  chevronRight('chevron_right', Icons.chevron_right_rounded),
  chat('message_square', Icons.chat_bubble_outline_rounded),
  chip('cpu', Icons.memory_rounded),
  close('x', Icons.close_rounded),
  filters('sliders_horizontal', Icons.tune_rounded),
  flag('flag', Icons.flag_outlined),
  focus('focus', Icons.center_focus_strong_rounded),
  grid('layout_grid', Icons.grid_view_rounded),
  hardDrive('hard_drive', Icons.sd_storage_outlined),
  heart('heart', Icons.favorite_border_rounded),
  info('info', Icons.info_outline_rounded),
  lock('lock', Icons.lock_outline_rounded),
  logOut('log_out', Icons.logout_rounded),
  map('map', Icons.map_outlined),
  message('message_circle', Icons.chat_bubble_outline_rounded),
  mic('mic', Icons.mic_none_rounded),
  minus('minus', Icons.remove_rounded),
  pencil('pencil_line', Icons.edit_outlined),
  phone('smartphone', Icons.smartphone_rounded),
  pin('map_pin', Icons.place_outlined),
  plus('plus', Icons.add_rounded),
  plusCircle('circle_plus', Icons.add_circle_outline_rounded),
  receipt('receipt_text', Icons.receipt_long_outlined),
  refresh('refresh_cw', Icons.refresh_rounded),
  repair('wrench', Icons.handyman_outlined),
  rupee('indian_rupee', Icons.currency_rupee_rounded),
  search('search', Icons.search_rounded),
  send('send', Icons.send_rounded),
  share('share', Icons.ios_share_rounded),
  shield('shield_check', Icons.verified_user_outlined),
  sort('arrow_down_up', Icons.swap_vert_rounded),
  sparkle('sparkle', Icons.auto_awesome_outlined),
  star('star', Icons.star_border_rounded),
  store('store', Icons.storefront_outlined),
  swap('arrow_right_left', Icons.swap_horiz_rounded),
  tag('tag', Icons.sell_outlined),
  trash('trash_2', Icons.delete_outline_rounded),
  truck('truck', Icons.local_shipping_outlined),
  user('user', Icons.person_outline_rounded);

  const AppGlyph(this._file, this.fallback);

  final String _file;

  /// Drawn when the file cannot be read, so a control is never blank.
  final IconData fallback;

  String get asset => 'assets/icons/$_file.svg';
}

/// ─────────────────────────────────────────────────────────────────────────────
/// One line icon, in the ink of the text around it.
///
/// Silent to a screen reader: an icon is never the only thing that names a
/// control here, so whoever wraps this says what it does.
/// ─────────────────────────────────────────────────────────────────────────────
class AppIcon extends StatelessWidget {
  final AppGlyph glyph;
  final double size;
  final Color? color;

  /// How strongly the inside of the icon is filled with its own colour, from 0
  /// to 1. Null leaves it a line drawing.
  final double? tint;

  const AppIcon(
    this.glyph, {
    super.key,
    this.size = AppSize.iconLg,
    this.color,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final ink = color ?? context.colors.textPrimary;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: SvgPicture(
          _GlyphLoader(glyph.asset, tint),
          width: size,
          height: size,
          colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
          errorBuilder: (_, _, _) =>
              Icon(glyph.fallback, size: size, color: ink),
        ),
      ),
    );
  }
}

/// Reads a supplied icon and draws it at the app's own line weight.
///
/// The files are stroked at Lucide's stock 2. The approved design, and the bell,
/// bag and microphone animations that play over these same icons, are stroked at
/// [AppSize.glyphStroke] — so the weight is set as the file is read, and the
/// supplied files stay exactly as they were supplied.
class _GlyphLoader extends SvgLoader<ByteData> {
  final String asset;
  final double? tint;

  const _GlyphLoader(this.asset, this.tint);

  @override
  Future<ByteData?> prepareMessage(BuildContext? context) =>
      (context == null ? rootBundle : DefaultAssetBundle.of(context)).load(
        asset,
      );

  @override
  String provideSvg(ByteData? message) => utf8
      .decode(Uint8List.sublistView(message!))
      .replaceFirst('stroke-width="2"', 'stroke-width="${AppSize.glyphStroke}"')
      .replaceFirst(
        'fill="none"',
        tint == null
            ? 'fill="none"'
            : 'fill="currentColor" fill-opacity="$tint"',
      );

  @override
  bool operator ==(Object other) =>
      other is _GlyphLoader && other.asset == asset && other.tint == tint;

  @override
  int get hashCode => Object.hash(asset, tint);
}
