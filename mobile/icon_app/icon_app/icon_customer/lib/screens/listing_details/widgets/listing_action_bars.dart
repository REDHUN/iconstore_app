import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';
import '../../../ui/components/fit_labels.dart';

/// The white foot of the page, with a soft shadow over it.
class _Foot extends StatelessWidget {
  final List<Widget> children;

  const _Foot({required this.children});

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        boxShadow: AppRepair.barShadow(context.colors),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page + inset.left,
          AppListing.footPad,
          AppSpacing.page + inset.right,
          AppListing.footPad + inset.bottom,
        ),
        child: Row(children: children),
      ),
    );
  }
}

/// A pale button of the foot. What is on it gets smaller and is never cut.
class _Quiet extends StatelessWidget {
  final double? width;

  /// What a screen reader says.
  final String label;
  final VoidCallback? onTap;
  final Widget child;

  const _Quiet({
    this.width,
    required this.label,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    semanticLabel: label,
    enforceMinTap: false,
    child: Container(
      width: width,
      height: AppListing.button,
      padding: const EdgeInsets.symmetric(horizontal: AppListing.buttonSide),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppListing.quietButton(context.colors),
        borderRadius: AppListing.buttonR,
      ),
      child: child,
    ),
  );
}

/// For a buyer: Call, WhatsApp where the seller allows it, and the chat.
class ListingBuyerBar extends StatelessWidget {
  final bool allowWhatsApp;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;
  final VoidCallback onChat;

  const ListingBuyerBar({
    super.key,
    required this.allowWhatsApp,
    required this.onCall,
    required this.onWhatsApp,
    required this.onChat,
  });

  static const _whatsApp = 'WhatsApp';

  Widget _way(
    BuildContext context,
    AppGlyph glyph,
    String word, {
    required double width,
    required String label,
    required VoidCallback onTap,
  }) => _Quiet(
    width: width,
    label: label,
    onTap: onTap,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(glyph, size: AppListing.buttonIcon, color: context.market.mark),
        const SizedBox(height: AppListing.buttonWordTop),
        Text(
          word,
          maxLines: 1,
          // Both words alike, and no larger than the longer one has room for.
          textScaler: fitLabels(
            context,
            labels: const [_whatsApp],
            style: AppListing.buttonWord(
              context.text,
              AppMarket.ink(context.text),
            ),
            room: AppListing.whatsApp - AppListing.buttonSide * 2,
          ),
          style: AppListing.buttonWord(
            context.text,
            AppMarket.ink(context.text),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => _Foot(
    children: [
      _way(
        context,
        AppGlyph.call,
        'Call',
        width: AppListing.call,
        label: 'Call the seller',
        onTap: onCall,
      ),
      if (allowWhatsApp) ...[
        const SizedBox(width: AppListing.buttonGap),
        _way(
          context,
          AppGlyph.message,
          _whatsApp,
          width: AppListing.whatsApp,
          label: _whatsApp,
          onTap: onWhatsApp,
        ),
      ],
      const SizedBox(width: AppListing.buttonGapWide),
      Expanded(
        child: PrimaryButton(
          label: 'Chat with seller',
          glyph: AppGlyph.chat,
          onPressed: onChat,
          height: AppListing.button,
          radius: AppListing.buttonR,
          color: context.market.fill,
          side: AppListing.chatSide,
          labelStyle: AppListing.chat(context.text),
        ),
      ),
    ],
  );
}

/// For the seller: Remove, Edit, and Mark as sold or Relist ad.
class ListingOwnerBar extends StatelessWidget {
  final String state;
  final bool busy;
  final VoidCallback onRemove;
  final VoidCallback onEdit;
  final VoidCallback onToggleSold;

  const ListingOwnerBar({
    super.key,
    required this.state,
    required this.busy,
    required this.onRemove,
    required this.onEdit,
    required this.onToggleSold,
  });

  static const _narrow = 2;
  static const _wide = 3;

  String get _toggle => state == 'sold' ? 'Relist ad' : 'Mark as sold';

  @override
  Widget build(BuildContext context) {
    if (state == 'hidden') return const SizedBox.shrink();
    final colors = context.colors;
    return _Foot(
      children: [
        _Quiet(
          width: AppListing.remove,
          label: 'Remove ad',
          onTap: busy ? null : onRemove,
          child: AppIcon(
            AppGlyph.trash,
            size: AppListing.buttonIcon,
            color: busy ? colors.textDisabled : colors.danger,
          ),
        ),
        const SizedBox(width: AppListing.buttonGap),
        Expanded(
          flex: _narrow,
          child: _Quiet(
            label: 'Edit',
            onTap: busy ? null : onEdit,
            child: LayoutBuilder(
              builder: (context, box) {
                final style = AppListing.chat(context.text);
                return Text(
                  'Edit',
                  maxLines: 1,
                  // No larger than the words of the button beside it.
                  textScaler: fitLabels(
                    context,
                    labels: [_toggle],
                    style: style,
                    room: box.maxWidth * _wide / _narrow,
                  ),
                  style: style.copyWith(
                    color: busy
                        ? colors.textDisabled
                        : AppMarket.ink(context.text),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: AppListing.buttonGap),
        Expanded(
          flex: _wide,
          child: PrimaryButton(
            label: _toggle,
            onPressed: busy ? null : onToggleSold,
            height: AppListing.button,
            radius: AppListing.buttonR,
            color: context.market.fill,
            restColor: AppRepair.rest(colors),
            side: AppListing.chatSide,
            labelStyle: AppListing.chat(context.text),
          ),
        ),
      ],
    );
  }
}
