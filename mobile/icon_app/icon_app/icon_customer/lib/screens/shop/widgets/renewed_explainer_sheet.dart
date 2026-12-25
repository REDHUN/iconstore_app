import 'package:flutter/material.dart';

import '../../../theme/theme.dart';
import '../../../ui/components/components.dart';

/// One promise the iCON Renewed programme makes.
class RenewedBenefit {
  final IconData icon;
  final String title;
  final String? detail;

  const RenewedBenefit({required this.icon, required this.title, this.detail});
}

/// One cosmetic grade, with a photograph of a phone in that condition.
class RenewedGrade {
  final String name;
  final String? description;

  /// A real photo of a phone at this grade. A drawn swatch cannot tell someone
  /// what "Good" looks like, which is the only question this card answers.
  final String? imageUrl;

  const RenewedGrade({required this.name, this.description, this.imageUrl});
}

/// What iCON Renewed means, as a bottom sheet.
///
/// Every number here — the warranty months, the number of checks, the
/// replacement window, how many phones are certified — is passed in from the
/// API by the caller. None of it is written in this file: the same warranty
/// figure has to reach the product page, and the one way to guarantee that is
/// for neither screen to know it.
Future<void> showRenewedExplainer(
  BuildContext context, {
  required String title,
  String? subtitle,
  List<RenewedBenefit> benefits = const [],
  List<RenewedGrade> grades = const [],
  int? certifiedCount,
  VoidCallback? onShopRenewed,
  VoidCallback? onReadPolicy,
}) {
  return showAppSheet<void>(
    context: context,
    expand: true,
    builder: (context) => _RenewedExplainer(
      title: title,
      subtitle: subtitle,
      benefits: benefits,
      grades: grades,
      certifiedCount: certifiedCount,
      onShopRenewed: onShopRenewed,
      onReadPolicy: onReadPolicy,
    ),
  );
}

class _RenewedExplainer extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<RenewedBenefit> benefits;
  final List<RenewedGrade> grades;
  final int? certifiedCount;
  final VoidCallback? onShopRenewed;
  final VoidCallback? onReadPolicy;

  const _RenewedExplainer({
    required this.title,
    required this.subtitle,
    required this.benefits,
    required this.grades,
    required this.certifiedCount,
    required this.onShopRenewed,
    required this.onReadPolicy,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconCircleButton(
            icon: Icons.close_rounded,
            semanticLabel: 'Close',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Pixel inspects a phone and a tick pops: fifty quality checks,
                // shown rather than listed.
                Container(
                  height: 180,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: AppRadius.panelR,
                  ),
                  child: const PixelMascot(
                    pose: PixelPose.inspect,
                    size: 120,
                    semanticLabel: 'Pixel inspecting a phone',
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                Text(title, textAlign: TextAlign.center, style: text.title),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: text.body.copyWith(color: colors.textSecondary),
                  ),
                ],
                if (benefits.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s24),
                  AppCard(
                    child: Column(
                      children: [
                        for (final (i, b) in benefits.indexed) ...[
                          if (i > 0)
                            Divider(
                              height: AppSize.hairline,
                              thickness: AppSize.hairline,
                              color: colors.borderHairline,
                            ),
                          _BenefitRow(benefit: b),
                        ],
                      ],
                    ),
                  ),
                ],
                if (grades.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s24),
                  Text('Cosmetic grades', style: text.bodyStrong),
                  const SizedBox(height: AppSpacing.s12),
                  SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.zero,
                      itemCount: grades.length,
                      clipBehavior: Clip.none,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: AppSpacing.s8),
                      itemBuilder: (_, i) => _GradeCard(grade: grades[i]),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.s24),
              ],
            ),
          ),
        ),
        if (onShopRenewed != null)
          PrimaryButton(
            label: certifiedCount == null
                ? 'Shop iCON Renewed'
                : 'Shop iCON Renewed · $certifiedCount phones',
            onPressed: () {
              Navigator.of(context).maybePop();
              onShopRenewed!();
            },
          ),
        if (onReadPolicy != null) ...[
          const SizedBox(height: AppSpacing.s8),
          Center(
            child: TextAction(
              label: 'Read the full warranty policy',
              onPressed: onReadPolicy,
            ),
          ),
        ],
      ],
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final RenewedBenefit benefit;

  const _BenefitRow({required this.benefit});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        children: [
          Container(
            width: AppSize.swatch,
            height: AppSize.swatch,
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: AppRadius.smallR,
            ),
            child: Icon(
              benefit.icon,
              size: AppSize.icon,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(benefit.title, style: text.bodyStrong),
                if (benefit.detail != null) ...[
                  const SizedBox(height: AppSpacing.s4 / 2),
                  Text(
                    benefit.detail!,
                    style: text.bodySmall.copyWith(color: colors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GradeCard extends StatelessWidget {
  final RenewedGrade grade;

  const _GradeCard({required this.grade});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;

    return SizedBox(
      width: 148,
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (grade.imageUrl != null)
              Expanded(
                child: AppImagePanel(
                  url: grade.imageUrl,
                  bordered: false,
                  radius: AppRadius.small,
                ),
              ),
            const SizedBox(height: AppSpacing.s8),
            Text(grade.name, style: text.bodyStrong),
            if (grade.description != null) ...[
              const SizedBox(height: AppSpacing.s4 / 2),
              Text(
                grade.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
