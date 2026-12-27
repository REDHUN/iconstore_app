import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/theme.dart';

class CustomerCard extends StatelessWidget {
  final String? name;
  final String? phone;
  final Map? address;
  final Map? store;
  const CustomerCard({
    super.key,
    this.name,
    this.phone,
    this.address,
    this.store,
  });

  String get _addr => store != null
      ? '${store!['name']}\n${store!['address'] ?? ''}'
      : [
          address?['street'],
          address?['street2'],
          address?['city'],
          address?['zip'],
        ].where((v) => v is String && v.isNotEmpty).join(', ');

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name ?? '',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(_addr, style: TextStyle(color: context.colors.textSecondary)),
            const SizedBox(height: 10),
            Row(
              children: [
                if (phone is String && phone!.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => launchUrl(Uri.parse('tel:$phone')),
                      icon: const Icon(Icons.call, size: 18),
                      label: Text(phone!),
                    ),
                  ),
                const SizedBox(width: 8),
                if (_addr.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(_addr)}',
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.navigation_outlined, size: 18),
                      label: const Text('Navigate'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<String?> askText(
  BuildContext context,
  String title, {
  String hint = '',
  TextInputType? type,
}) async {
  final ctrl = TextEditingController();
  try {
    return await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: type,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, ctrl.text.trim()),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  } finally {
    ctrl.dispose();
  }
}

Future<bool> confirmDialog(BuildContext context, String text) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;
