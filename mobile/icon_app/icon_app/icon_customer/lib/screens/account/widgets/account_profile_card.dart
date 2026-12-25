import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/theme.dart';

/// Dark green account summary banner showing greeting, avatar initial, and login/edit CTA.
class AccountProfileCard extends StatelessWidget {
  final Map<String, dynamic>? user;
  final VoidCallback onEditProfile;
  final VoidCallback onLogin;

  const AccountProfileCard({
    super.key,
    required this.user,
    required this.onEditProfile,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    final name = '${user?['name'] ?? ''}'.trim();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LegacyColors.primary,
        borderRadius: BorderRadius.circular(IconRadius.xxl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: LegacyColors.primarySoftDark,
                  shape: BoxShape.circle,
                ),
                child: user == null || name.isEmpty
                    ? const Icon(
                        Icons.person_outline,
                        color: LegacyColors.accent,
                      )
                    : Text(
                        name.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: LegacyColors.accent,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user == null
                          ? 'Welcome to iCON'
                          : (name.isEmpty ? 'iCON customer' : name),
                      style: const TextStyle(
                        color: LegacyColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user == null
                          ? 'Log in to track orders, pickups and repairs.'
                          : '+91 ${user?['phone'] ?? ''}',
                      style: const TextStyle(
                        color: LegacyColors.mutedOnDark,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (user != null)
                CircleIconButton(
                  Icons.edit_outlined,
                  tooltip: 'Edit profile',
                  dark: true,
                  onTap: onEditProfile,
                ),
            ],
          ),
          if (user == null) ...[
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: LegacyColors.accent,
                foregroundColor: LegacyColors.onAccent,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: onLogin,
              child: const Text(
                'Log in or sign up',
                style: TextStyle(fontSize: 15),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
