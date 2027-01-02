/// ─────────────────────────────────────────────────────────────────────────────
/// Every reusable piece of the iCON interface, in one import.
///
/// A screen is composed from these; no screen re-implements a card, a chip or a
/// button. Each one reads nothing but theme tokens — there is not a colour,
/// size, radius or duration written inside any of them — so a palette swap
/// re-themes the whole app without a screen-level edit.
///
/// Each has a widget test for its behaviour and a golden for each of its
/// states; see test/ui/components/.
library;

export 'amount_bar.dart';
export 'amount_field.dart';
export 'app_bottom_nav.dart';
export 'app_buttons.dart';
export 'app_chips.dart';
export 'app_feedback.dart';
export 'app_glyph.dart';
export 'app_notice.dart';
export 'app_pressable.dart';
export 'app_surface.dart';
export 'app_tab_bar.dart';
export 'auto_advance.dart';
export 'banner_carousel.dart';
export 'brand_illustration.dart';
export 'colour_swatch_picker.dart';
export 'condition_line.dart';
export 'folder_tabs.dart';
export 'heart_button.dart';
export 'masthead_search.dart';
export 'motion_glyph.dart';
export 'pill_button.dart';
export 'pixel_mascot.dart';
export 'price_block.dart';
export 'product_card.dart';
export 'tinted_photo.dart';
export 'search_field.dart';
export 'section_header.dart';
export 'segmented_switcher.dart';
export 'sheet_head.dart';
export 'sheet_scaffold.dart';
export 'sheet_top.dart';
export 'soft_glow.dart';
export 'sticky_action_bar.dart';
export 'tile_picture.dart';
export 'trust_columns.dart';
export 'underline_tabs.dart';
