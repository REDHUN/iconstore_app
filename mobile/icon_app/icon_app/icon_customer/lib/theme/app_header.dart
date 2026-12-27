import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_inverse.dart';
import 'app_masthead.dart';
import 'app_motion.dart';
import 'app_palette.dart';
import 'app_theme.dart';
import 'app_typography.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// The look the shop has chosen in Odoo for the top of the app: two colours, and
/// perhaps a picture, an animation, and colours for the words and icons.
///
/// Null everywhere this is asked for means that no header is switched on, and
/// the app wears its own navy.
/// ─────────────────────────────────────────────────────────────────────────────
@immutable
class HeaderLook {
  /// Dark words on a light header. False is the app's own white on navy, over
  /// the shop's colours.
  final bool light;

  /// Behind everything, from the top of the screen to the foot of the search
  /// field. [bottom] is also what the rows that stay sit on once the page has
  /// been scrolled.
  final Color top;
  final Color bottom;

  /// The names; those of the open tab and the chosen page; the logo and the
  /// icons; the open tab's icon and the line under the chosen page. Null is the
  /// app's own, and for [selectedText] it is [text] first.
  final Color? text;
  final Color? selectedText;
  final Color? icon;
  final Color? highlight;

  final String? picture;
  final String? animation;

  const HeaderLook({
    required this.light,
    required this.top,
    required this.bottom,
    this.text,
    this.selectedText,
    this.icon,
    this.highlight,
    this.picture,
    this.animation,
  });

  /// The colours behind the header, alone: with no cards under it, and over
  /// Marketplace and Repair.
  LinearGradient sky({required double end, required double height}) =>
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0, (end / height).clamp(0.0, 1.0)],
        colors: [top, bottom],
      );

  /// The colour of [sky] at [y].
  Color skyAt(double y, {required double end}) =>
      Color.lerp(top, bottom, (y / end).clamp(0.0, 1.0))!;

  @override
  bool operator ==(Object other) =>
      other is HeaderLook &&
      other.light == light &&
      other.top == top &&
      other.bottom == bottom &&
      other.text == text &&
      other.selectedText == selectedText &&
      other.icon == icon &&
      other.highlight == highlight &&
      other.picture == picture &&
      other.animation == animation;

  @override
  int get hashCode => Object.hash(
    light,
    top,
    bottom,
    text,
    selectedText,
    icon,
    highlight,
    picture,
    animation,
  );
}

/// ─────────────────────────────────────────────────────────────────────────────
/// What each part of the masthead is drawn in.
///
/// [AppColors] has one ink and one quieter ink. The masthead needs a few more:
/// on a light header the names, the icons, the words in the search field and the
/// lines are five different blues. They are here, by the part they belong to, so
/// that a tab asks for `context.masthead.tab` and never whether the header is
/// light.
///
/// Outside a header that Odoo has dressed, every value comes from the palette
/// ([MastheadColors.of]) and is what it always was.
/// ─────────────────────────────────────────────────────────────────────────────
@immutable
class MastheadColors extends ThemeExtension<MastheadColors> {
  /// The logo and the word beside it, the bell, the bag, and the icons in the
  /// search field.
  final Color mark;

  /// Store, Marketplace, Repair: the open one, and the others.
  final Color tab;
  final Color tabRest;
  final Color tabIcon;
  final Color tabIconRest;

  /// The open one where it is cut from the page under it.
  final Color pageTab;
  final Color pageTabIcon;

  /// Brand New / iCON Renewed, and the line under the chosen one.
  final Color choice;
  final Color choiceRest;
  final Color line;

  /// The thin line under them.
  final Color rule;

  final Color field;
  final Color fieldEdge;
  final Color fieldText;
  final Color fieldRule;

  /// The open tab and the panel under it.
  final LinearGradient panel;
  final LinearGradient panelEdge;

  /// Solid, under the rows that stay when the page is scrolled.
  final Color ground;

  /// Laid over the hero cards to either side.
  final Color wash;

  /// The dashes under the hero: the open one, and the others. They stand on the
  /// hero and not on the header, so no colour chosen for the header is theirs.
  final Color dash;
  final Color dashRest;

  /// How much of [wash] is mixed into the blurred hero picture before the veil
  /// goes over it. None on navy; on a light header a dark photograph would
  /// otherwise come through as smoke.
  final double haze;

  /// Under the hero card.
  final List<BoxShadow> lift;

  const MastheadColors({
    required this.mark,
    required this.tab,
    required this.tabRest,
    required this.tabIcon,
    required this.tabIconRest,
    required this.pageTab,
    required this.pageTabIcon,
    required this.choice,
    required this.choiceRest,
    required this.line,
    required this.rule,
    required this.field,
    required this.fieldEdge,
    required this.fieldText,
    required this.fieldRule,
    required this.panel,
    required this.panelEdge,
    required this.ground,
    required this.wash,
    required this.dash,
    required this.dashRest,
    required this.haze,
    required this.lift,
  });

  /// The app's own masthead, in the colours [c] it is drawn in.
  factory MastheadColors.of(
    AppColors c, {
    LinearGradient? panel,
    Color? ground,
    Color? wash,
  }) {
    final rule = AppMasthead.rule(c.textPrimary);
    return MastheadColors(
      mark: c.textPrimary,
      tab: c.textPrimary,
      tabRest: c.textSecondary,
      tabIcon: AppMasthead.openIcon(c),
      tabIconRest: c.textSecondary,
      pageTab: c.textOnInverse,
      pageTabIcon: c.accentSoft,
      choice: c.textPrimary,
      choiceRest: c.textSecondary,
      line: c.accent,
      rule: rule,
      field: AppMasthead.field(c),
      fieldEdge: rule,
      fieldText: c.textSecondary,
      fieldRule: rule,
      panel: panel ?? AppMasthead.folderFill(c.textPrimary),
      panelEdge: AppMasthead.folderEdge(c.textPrimary),
      ground: ground ?? c.surface,
      wash: wash ?? c.inverseGroundEnd,
      dash: c.textPrimary,
      dashRest: AppMasthead.dashRest(c.textPrimary),
      haze: 0,
      lift: AppMasthead.lift,
    );
  }

  /// The light style. [ground] is the shop's own bottom colour; everything else
  /// is the app's.
  factory MastheadColors.light(Color ground) => MastheadColors(
    mark: AppPalette.headerMark,
    tab: AppPalette.headerInk,
    tabRest: AppPalette.headerInk,
    tabIcon: AppPalette.headerOpen,
    tabIconRest: AppPalette.headerMark,
    pageTab: AppPalette.headerInk,
    pageTabIcon: AppPalette.headerOpen,
    choice: AppPalette.headerInk,
    choiceRest: AppPalette.headerInkRest,
    line: AppPalette.tangerineSoft,
    rule: AppPalette.headerMark.withValues(alpha: 0.14),
    field: AppPalette.white,
    fieldEdge: AppPalette.headerFieldEdge,
    fieldText: AppPalette.headerFieldText,
    fieldRule: AppPalette.headerFieldRule,
    panel: _white(
      const [0, 0.20, 0.45, 0.78, 1],
      const [1, 0.92, 0.66, 0.30, 0],
    ),
    panelEdge: _white(const [0, 0.20, 0.50, 0.85], const [1, 0.95, 0.30, 0]),
    ground: ground,
    wash: AppPalette.headerVeilCard,
    dash: AppPalette.headerMark,
    dashRest: AppPalette.headerMark.withValues(alpha: 0.24),
    haze: 0.45,
    lift: AppMasthead.liftLight,
  );

  static LinearGradient _white(List<double> stops, List<double> strengths) =>
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: stops,
        colors: [
          for (final a in strengths) AppPalette.white.withValues(alpha: a),
        ],
      );

  /// These, with the words and icons in the colours the shop has chosen for
  /// them. What it left out stays as it is.
  ///
  /// The words in the search field keep their grey: they are a hint, on a field
  /// with a colour of its own. So does an open tab that is cut from the page
  /// under it, in the dark style: it is white there, and these are for navy.
  MastheadColors wearing(HeaderLook look) {
    final HeaderLook(:text, :icon, :highlight, :light) = look;
    final selected = look.selectedText ?? text;
    if (selected == null && icon == null && highlight == null) return this;
    Color? quiet(Color? c) => c?.withValues(alpha: AppMasthead.restStrength);
    return copyWith(
      mark: icon,
      tab: selected,
      tabRest: light ? text : quiet(text),
      tabIcon: highlight,
      tabIconRest: light ? icon : quiet(icon),
      pageTab: light ? selected : null,
      pageTabIcon: light ? highlight : null,
      choice: selected,
      choiceRest: quiet(text),
      line: highlight,
    );
  }

  @override
  MastheadColors copyWith({
    Color? mark,
    Color? tab,
    Color? tabRest,
    Color? tabIcon,
    Color? tabIconRest,
    Color? pageTab,
    Color? pageTabIcon,
    Color? choice,
    Color? choiceRest,
    Color? line,
  }) => MastheadColors(
    mark: mark ?? this.mark,
    tab: tab ?? this.tab,
    tabRest: tabRest ?? this.tabRest,
    tabIcon: tabIcon ?? this.tabIcon,
    tabIconRest: tabIconRest ?? this.tabIconRest,
    pageTab: pageTab ?? this.pageTab,
    pageTabIcon: pageTabIcon ?? this.pageTabIcon,
    choice: choice ?? this.choice,
    choiceRest: choiceRest ?? this.choiceRest,
    line: line ?? this.line,
    rule: rule,
    field: field,
    fieldEdge: fieldEdge,
    fieldText: fieldText,
    fieldRule: fieldRule,
    panel: panel,
    panelEdge: panelEdge,
    ground: ground,
    wash: wash,
    dash: dash,
    dashRest: dashRest,
    haze: haze,
    lift: lift,
  );

  @override
  MastheadColors lerp(MastheadColors? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    LinearGradient g(LinearGradient a, LinearGradient b) =>
        LinearGradient.lerp(a, b, t)!;
    return MastheadColors(
      mark: c(mark, other.mark),
      tab: c(tab, other.tab),
      tabRest: c(tabRest, other.tabRest),
      tabIcon: c(tabIcon, other.tabIcon),
      tabIconRest: c(tabIconRest, other.tabIconRest),
      pageTab: c(pageTab, other.pageTab),
      pageTabIcon: c(pageTabIcon, other.pageTabIcon),
      choice: c(choice, other.choice),
      choiceRest: c(choiceRest, other.choiceRest),
      line: c(line, other.line),
      rule: c(rule, other.rule),
      field: c(field, other.field),
      fieldEdge: c(fieldEdge, other.fieldEdge),
      fieldText: c(fieldText, other.fieldText),
      fieldRule: c(fieldRule, other.fieldRule),
      panel: g(panel, other.panel),
      panelEdge: g(panelEdge, other.panelEdge),
      ground: c(ground, other.ground),
      wash: c(wash, other.wash),
      dash: c(dash, other.dash),
      dashRest: c(dashRest, other.dashRest),
      haze: haze + (other.haze - haze) * t,
      lift: BoxShadow.lerpList(lift, other.lift, t)!,
    );
  }
}

extension MastheadContext on BuildContext {
  /// What the masthead's parts are drawn in here. See [MastheadColors].
  MastheadColors get masthead =>
      Theme.of(this).extension<MastheadColors>() ?? MastheadColors.of(colors);
}

extension AppColorsLightHeader on AppColors {
  /// This palette as it reads on a light header.
  AppColors onLightHeader() => copyWith(
    surface: AppPalette.white,
    inverseGroundEnd: AppPalette.headerVeilCard,
    textPrimary: AppPalette.headerInk,
    textSecondary: AppPalette.headerText,
    textTertiary: AppPalette.headerText,
    actionPrimary: AppPalette.headerMark,
    actionPrimaryPressed: AppPalette.headerInk,
    onActionPrimary: AppPalette.white,
    border: AppPalette.headerFieldEdge,
    illustrationInk: AppPalette.headerMark,
  );
}

/// Dark words on a light block that is not the page's own white, for a part of a
/// page that is always light: the product stage. The counterpart of
/// [InverseColors].
class LightBlockColors extends StatelessWidget {
  final Widget child;

  const LightBlockColors({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors.onLightHeader();
    return Theme(
      data: Theme.of(context).copyWith(
        extensions: <ThemeExtension<dynamic>>[colors, AppTextStyles.of(colors)],
      ),
      child: child,
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Re-roles the colours for a header, for the look the shop has chosen.
///
/// With no [look], and with a dark one, this is [InverseColors]: white on navy.
/// With a light one it is dark blue on white. Everything inside goes on asking
/// for the same roles. When the look changes — the other condition tab has its
/// own header, or one has been switched on — the colours fade across.
/// ─────────────────────────────────────────────────────────────────────────────
class HeaderColors extends StatefulWidget {
  final HeaderLook? look;

  /// The dark block this is drawn on; see [InverseColors.ground].
  final Color ground;

  /// What the folder is made of in the app's own look. Null is glass.
  final LinearGradient? panel;

  final Widget child;

  const HeaderColors({
    super.key,
    required this.look,
    required this.ground,
    required this.child,
    this.panel,
  });

  @override
  State<HeaderColors> createState() => _HeaderColorsState();
}

class _HeaderColorsState extends State<HeaderColors> {
  /// Kept between builds. A header is rebuilt on every frame of a scroll, and a
  /// new set of colours each time would start the fade over each time.
  ThemeData? _data;
  Object? _madeFrom;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final look = widget.look;
    final from = (
      theme,
      look?.light,
      look?.bottom,
      look?.text,
      look?.selectedText,
      look?.icon,
      look?.highlight,
      widget.ground,
      widget.panel,
    );
    if (_data == null || from != _madeFrom) {
      _madeFrom = from;
      _data = _make(theme, context.colors);
    }
    return AnimatedTheme(
      data: _data!,
      duration: AppMotion.of(context, AppMotion.screen),
      curve: AppMotion.curveMove,
      child: widget.child,
    );
  }

  ThemeData _make(ThemeData theme, AppColors base) {
    final look = widget.look;
    final AppColors colors;
    final MastheadColors parts;
    if (look != null && look.light) {
      colors = base.onLightHeader();
      parts = MastheadColors.light(look.bottom);
    } else {
      final ground = widget.ground;
      // A palette with white chrome keeps it, as InverseColors does.
      colors = ground == base.surface ? base : base.onInverseGround(ground);
      parts = MastheadColors.of(
        colors,
        panel: widget.panel,
        ground: ground,
        wash: base.inverseGroundEnd,
      );
    }
    return theme.copyWith(
      extensions: <ThemeExtension<dynamic>>[
        colors,
        AppTextStyles.of(colors),
        look == null ? parts : parts.wearing(look),
      ],
    );
  }
}
