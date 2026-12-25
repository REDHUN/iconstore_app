import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/colors/legacy_colors.dart';

/// Card presenting one iCON store with call and map directions actions.
class StoreCard extends StatelessWidget {
  final Map<String, dynamic> store;

  const StoreCard({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final phone = store['phone'];
    final mapUrl = store['map_url'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${store['name'] ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              '${store['address'] ?? ''}',
              style: const TextStyle(color: LegacyColors.textSecondary),
            ),
            if (store['opening_hours'] is String)
              Text(
                store['opening_hours'] as String,
                style: const TextStyle(fontSize: 12),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (phone is String)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    onPressed: () => launchUrl(Uri.parse('tel:$phone')),
                    icon: const Icon(Icons.call, size: 18),
                    label: const Text('Call'),
                  ),
                const SizedBox(width: 8),
                if (mapUrl is String)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    onPressed: () => launchUrl(
                      Uri.parse(mapUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('Directions'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
