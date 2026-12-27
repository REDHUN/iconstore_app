import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../common/widgets/shimmer.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/product_card.dart';
import '../../repair_landing/widgets/repair_phone_photo.dart';

/// The phones, row by row, and grey cards where more of them are on their way.
class PhonesGrid extends StatelessWidget {
  final List<dynamic> phones;
  final bool loading;

  /// The brand stands over each name.
  final bool brands;

  /// The room between the margins of the page.
  final double width;
  final ValueChanged<Map<String, dynamic>> onTap;

  const PhonesGrid({
    super.key,
    required this.phones,
    required this.loading,
    required this.brands,
    required this.width,
    required this.onTap,
  });

  /// The photo of a phone flies to the product page under this name.
  static String heroOf(Map<String, dynamic> phone) =>
      'product-image-list-${phone['id']}';

  @override
  Widget build(BuildContext context) {
    final size = AppPhones.name(context.text).fontSize!;
    final columns = AppPhones.columns(
      width,
      MediaQuery.textScalerOf(context).scale(size) / size,
    );
    final each = (width - AppPhones.gap * (columns - 1)) / columns;
    // The grey ones fill the last row, and stand on one more.
    final waiting = !loading
        ? 0
        : phones.isEmpty
        ? math.max(AppPhones.waiting, columns * 2)
        : columns + (columns - phones.length % columns) % columns;
    final count = phones.length + waiting;

    return SliverList.separated(
      itemCount: (count / columns).ceil(),
      separatorBuilder: (_, _) => const SizedBox(height: AppPhones.gap),
      itemBuilder: (context, line) {
        final from = line * columns;
        final to = math.min(from + columns, count);
        final row = [
          for (var i = from; i < math.min(to, phones.length); i++)
            Map<String, dynamic>.from(phones[i] as Map),
        ];
        // Phones side by side are as high as each other, with their prices on one
        // line.
        final look = ProductCardList.of(
          context,
          row,
          width: each,
          brands: brands,
        );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppPhones.gap,
          children: [
            for (final phone in row)
              ProductCard(
                key: ValueKey(phone['id']),
                product: phone,
                list: look,
                onTap: () => onTap(phone),
                photo: Hero(
                  tag: heroOf(phone),
                  child: RepairPhonePhoto(
                    phone['image']?.toString(),
                    centred: true,
                    plate: AppRadius.smallR,
                    onPlate: phone['image_is_cutout'] != true,
                  ),
                ),
              ),
            for (var i = from + row.length; i < to; i++)
              _Waiting(width: each, height: look.height),
          ],
        );
      },
    );
  }
}

/// A card whose phone has not come yet.
class _Waiting extends StatelessWidget {
  final double width;
  final double height;

  const _Waiting({required this.width, required this.height});

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    padding: const EdgeInsets.all(AppPhones.cardPad),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppPhones.cardR,
      boxShadow: context.market.cardShadow,
    ),
    child: const Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(
            width: double.infinity,
            height: AppPhones.photoHeight,
            radius: AppPhones.panelR,
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppPhones.wordsSide,
                AppPhones.wordsTop,
                AppPhones.wordsSide,
                AppPhones.wordsSide,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  FractionallySizedBox(
                    widthFactor: 0.8,
                    child: ShimmerLine(height: AppPhones.barName),
                  ),
                  FractionallySizedBox(
                    widthFactor: 0.5,
                    child: ShimmerLine(height: AppPhones.barKind),
                  ),
                  FractionallySizedBox(
                    widthFactor: 0.6,
                    child: ShimmerLine(height: AppPhones.barPrice),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
