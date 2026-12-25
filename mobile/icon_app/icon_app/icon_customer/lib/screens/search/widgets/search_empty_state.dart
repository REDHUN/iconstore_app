import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart' show NetImage;
import '../../../core/format.dart';
import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// Nothing matched. Pixel looks around and points at the way out.
///
/// The way out is the filters, not the search: when a filter is on, it is far
/// more often the filter that emptied the page than the words. So "Clear N
/// filters" is the primary action and editing the search is the quiet one —
/// and when no filter is on, there is nothing to clear and only the search is
/// offered.
class SearchEmptyState extends StatelessWidget {
  final String query;
  final int filterCount;

  /// What the search did return before the filters took it away, offered as
  /// somewhere to go rather than a dead end.
  final List<Map<String, dynamic>> popular;

  final VoidCallback onClearFilters;
  final VoidCallback onEditSearch;
  final ValueChanged<Map<String, dynamic>> onOpenProduct;

  const SearchEmptyState({
    super.key,
    required this.query,
    required this.filterCount,
    required this.popular,
    required this.onClearFilters,
    required this.onEditSearch,
    required this.onOpenProduct,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final filtered = filterCount > 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.s12,
        AppSpacing.page,
        AppSpacing.s24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PixelMascot(
                pose: PixelPose.point,
                size: 112,
                semanticLabel: 'Pixel, pointing at how to widen the search',
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('No phones found', style: text.title),
                    const SizedBox(height: AppSpacing.s8),
                    Text(
                      [
                        if (query.isEmpty)
                          'Nothing matches those filters.'
                        else
                          'Nothing matches \u201C$query\u201D',
                        if (filtered && query.isNotEmpty)
                          ' with $filterCount '
                              '${filterCount == 1 ? 'filter' : 'filters'} on.',
                      ].join(),
                      style: text.body.copyWith(color: colors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    if (filtered)
                      PrimaryButton(
                        label:
                            'Clear $filterCount '
                            '${filterCount == 1 ? 'filter' : 'filters'}',
                        onPressed: onClearFilters,
                      ),
                    const SizedBox(height: AppSpacing.s8),
                    Center(
                      child: TextAction(
                        label: 'Edit search',
                        onPressed: onEditSearch,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (popular.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s32),
            Text('Popular right now', style: text.bodyStrong),
            const SizedBox(height: AppSpacing.s12),
            AppCard(
              child: Column(
                children: [
                  for (final (i, p) in popular.indexed) ...[
                    if (i > 0)
                      Divider(
                        height: AppSize.hairline,
                        thickness: AppSize.hairline,
                        color: colors.borderHairline,
                      ),
                    _PopularRow(product: p, onTap: () => onOpenProduct(p)),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PopularRow extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onTap;

  const _PopularRow({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final name = displayName(product['name']);
    final price = product['new_price'] ?? product['price'] ?? 0;

    return AppPressable(
      onTap: onTap,
      semanticLabel: '$name, ${inr(price is num ? price : 0)}',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Row(
          children: [
            SizedBox(
              width: AppSize.thumb,
              height: AppSize.thumb,
              child: NetImage(
                product['image'] as String?,
                height: AppSize.thumb,
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.productName,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(inr(price is num ? price : 0), style: text.price),
          ],
        ),
      ),
    );
  }
}
