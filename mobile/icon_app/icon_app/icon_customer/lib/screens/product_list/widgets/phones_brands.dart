import 'package:flutter/material.dart';

import '../../../common/widgets/brand_logo.dart';
import '../../../common/widgets/common.dart';
import '../../../common/widgets/shimmer.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/app_glyph.dart';
import '../../../ui/components/app_pressable.dart';
import '../../../ui/components/fit_labels.dart';

/// "All" and the brands of the shop, side by side in a row that slides.
class PhonesBrands extends StatefulWidget {
  /// Null while the server has not said which there are.
  final List<dynamic>? brands;
  final int? chosen;
  final EdgeInsets sides;
  final ValueChanged<int?> onChosen;

  const PhonesBrands({
    super.key,
    required this.brands,
    required this.chosen,
    required this.sides,
    required this.onChosen,
  });

  /// How high the row is at this text size.
  static double heightOf(BuildContext context) {
    final style = AppPhones.brandName(context.text);
    return AppPhones.brand.height -
        style.fontSize! * style.height! +
        AppMarket.line(style, MediaQuery.textScalerOf(context));
  }

  @override
  State<PhonesBrands> createState() => _PhonesBrandsState();
}

class _PhonesBrandsState extends State<PhonesBrands> {
  final _chosen = GlobalKey();

  @override
  void initState() {
    super.initState();
    _show(moving: false);
  }

  @override
  void didUpdateWidget(PhonesBrands old) {
    super.didUpdateWidget(old);
    final arrived = old.brands == null && widget.brands != null;
    if (arrived || old.chosen != widget.chosen) _show(moving: !arrived);
  }

  /// Brings the chosen one to the middle of the row, once it has been laid out. One
  /// that is seen whole stays where it is.
  void _show({required bool moving}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = _chosen.currentContext;
      if (!mounted || card == null) return;
      final box = card.findRenderObject()! as RenderBox;
      // Only this row. The page itself stays where it is.
      final row = Scrollable.of(card);
      final left = box
          .localToGlobal(Offset.zero, ancestor: row.context.findRenderObject())
          .dx;
      if (left >= widget.sides.left - 1 &&
          left + box.size.width <=
              row.position.viewportDimension - widget.sides.right + 1) {
        return;
      }
      row.position.ensureVisible(
        box,
        alignment: 0.5,
        duration: moving
            ? AppMotion.of(context, AppMotion.standard)
            : Duration.zero,
        curve: AppMotion.curve,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final brands = widget.brands;
    return SizedBox(
      height: PhonesBrands.heightOf(context),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: widget.sides,
        child: Row(
          spacing: AppPhones.brandGap,
          children: [
            if (brands == null)
              for (var i = 0; i < AppPhones.brandsWaiting; i++)
                Shimmer(
                  child: ShimmerBox(
                    width: AppPhones.brand.width,
                    height: PhonesBrands.heightOf(context),
                    radius: AppPhones.brandR,
                  ),
                )
            else ...[
              _card(context, null),
              for (final brand in brands)
                _card(context, Map<String, dynamic>.from(brand as Map)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Map<String, dynamic>? brand) {
    final id = brand?['id'] as int?;
    final chosen = widget.chosen == id;
    return _Brand(
      key: chosen ? _chosen : null,
      brand: brand,
      chosen: chosen,
      onTap: () {
        AppHaptics.tap();
        widget.onChosen(id);
      },
    );
  }
}

class _Brand extends StatelessWidget {
  /// Null is "All".
  final Map<String, dynamic>? brand;
  final bool chosen;
  final VoidCallback onTap;

  const _Brand({
    super.key,
    required this.brand,
    required this.chosen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brand = this.brand;
    final name = brand == null ? 'All' : '${brand['name']}';
    // As wide as the heavier words need, so that nothing moves when it is chosen.
    final words = labelWidth(
      context,
      name,
      AppPhones.brandName(context.text, chosen: true),
      MediaQuery.textScalerOf(context),
    );
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: chosen,
      label: name,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: AppPressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.press),
          width: (words + 1 + AppPhones.brandSide * 2).clamp(
            AppPhones.brand.width,
            AppPhones.brandMost,
          ),
          height: PhonesBrands.heightOf(context),
          padding: const EdgeInsets.fromLTRB(
            AppPhones.brandSide,
            AppPhones.brandTop,
            AppPhones.brandSide,
            0,
          ),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: AppPhones.brandR,
            boxShadow: context.market.cardShadow,
            // Outside the card, so that nothing in it moves.
            border: chosen
                ? Border.all(
                    color: context.market.fill,
                    width: AppPhones.brandLine,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  )
                : null,
          ),
          child: Column(
            children: [
              SizedBox(
                height: AppPhones.brandBox,
                child: Center(
                  child: brand == null
                      ? AppIcon(
                          AppGlyph.grid,
                          size: AppPhones.brandGrid,
                          color: context.market.mark,
                        )
                      : BrandLogo(
                          brand,
                          area: AppPhones.brandLogo,
                          most: AppPhones.brandLogoMost,
                        ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  maxLines: 1,
                  style: AppPhones.brandName(context.text, chosen: chosen),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
