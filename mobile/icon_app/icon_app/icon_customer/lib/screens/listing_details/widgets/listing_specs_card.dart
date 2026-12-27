import 'package:flutter/material.dart';

import '../../../theme/theme.dart';

/// Structured details card (brand, model, storage, condition, age, bill, box).
class ListingSpecsCard extends StatelessWidget {
  final Map<String, dynamic> listing;

  const ListingSpecsCard({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      if (listing['brand'] != null) ('Brand', '${listing['brand']}'),
      if (listing['model'] != null) ('Model', '${listing['model']}'),
      if (listing['storage'] != null)
        ('RAM / storage', '${listing['storage']}'),
      ('Condition', '${listing['condition_label']}'),
      if (listing['age'] != null) ('Phone age', '${listing['age']}'),
      ('Original bill', listing['has_bill'] == true ? 'Yes' : 'No'),
      ('Box & accessories', listing['has_box'] == true ? 'Yes' : 'No'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Details',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.colors.borderHairline),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: i < rows.length - 1
                        ? Border(
                            bottom: BorderSide(
                              color: context.colors.borderHairline,
                            ),
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      Text(
                        rows[i].$1,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          rows[i].$2,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
