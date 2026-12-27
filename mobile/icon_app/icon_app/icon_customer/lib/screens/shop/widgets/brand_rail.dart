import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// Shop by Brand in the new home design: a row of logos, each in a circle.
///
/// The names are not drawn, because a logo is a name. A screen reader is still
/// given them, and a brand with no logo, or one that will not load, shows its
/// first letter. No brand starts chosen: the orange ring is there only while a
/// finger is.
class BrandRail extends StatelessWidget {
  final List<({String name, String? logo, VoidCallback onTap})> brands;

  const BrandRail({super.key, required this.brands});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppHome.brand,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: AppSpacing.pageH,
      itemCount: brands.length,
      clipBehavior: Clip.none,
      separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s12),
      itemBuilder: (_, i) => _BrandCircle(brand: brands[i]),
    ),
  );
}

class _BrandCircle extends StatefulWidget {
  final ({String name, String? logo, VoidCallback onTap}) brand;

  const _BrandCircle({required this.brand});

  @override
  State<_BrandCircle> createState() => _BrandCircleState();
}

class _BrandCircleState extends State<_BrandCircle> {
  bool _held = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (:name, :logo, :onTap) = widget.brand;
    return AppPressable(
      onTap: onTap,
      semanticLabel: name,
      onHighlight: (held) => setState(() => _held = held),
      child: Container(
        width: AppHome.brand,
        height: AppHome.brand,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
        ),
        foregroundDecoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: _held ? colors.accentSoft : colors.border,
            width: _held ? AppHome.brandRing : AppSize.hairline,
          ),
        ),
        child: SizedBox.square(
          dimension: AppHome.brandLogo,
          child: TilePicture(
            logo,
            fallback: Center(
              child: Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                textScaler: TextScaler.noScaling,
                style: context.text.bodyStrong,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
