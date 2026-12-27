import 'package:flutter/material.dart';

import '../../../common/widgets/common.dart';
import '../../../core/theme.dart';
import '../../../theme/theme.dart';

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
        color: context.colors.mainBlock,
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
                decoration: BoxDecoration(
                  color: context.colors.blockWell,
                  shape: BoxShape.circle,
                ),
                child: user == null || name.isEmpty
                    ? Icon(
                        Icons.person_outline,
                        color: context.colors.markOn(context.colors.blockWell),
                      )
                    : Text(
                        name.substring(0, 1).toUpperCase(),
                        style: TextStyle(
                          color: context.colors.markOn(
                            context.colors.blockWell,
                          ),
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
                      style: TextStyle(
                        color: context.colors.textOnInverse,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user == null
                          ? 'Log in to track orders, pickups and repairs.'
                          : '+91 ${user?['phone'] ?? ''}',
                      style: TextStyle(
                        color: context.colors.textOnInverseMuted,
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
                backgroundColor: context.colors.accent,
                foregroundColor: context.colors.onAccent,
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
