import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/common.dart';
import '../../../core/api.dart';
import '../../../state/auth_state.dart';
import '../../../theme/theme.dart';

/// Asks whether the account may really go, and deletes it.
Future<void> askDeleteAccount(BuildContext context) async {
  final gone = await showDialog<bool>(
    context: context,
    builder: (_) => const _DeleteAccount(),
  );
  if (gone == true && context.mounted) {
    showMessage(context, 'Your account is deleted.', success: true);
  }
}

class _DeleteAccount extends StatefulWidget {
  const _DeleteAccount();

  @override
  State<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends State<_DeleteAccount> {
  bool _busy = false;

  /// Why it could not be deleted, such as an order that is on its way.
  String? _error;

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthState>().deleteAccount();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is ApiException ? e.message : ApiException.ourFault;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final red = context.colors.danger;
    return PopScope(
      // The answer of the server must not be missed.
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Delete your account?'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Your login, phone number, addresses, ads, chats and saved '
              'items are deleted at once. This cannot be undone.',
            ),
            const SizedBox(height: AppSpacing.s12),
            const Text(
              'We keep only the finished orders, repairs and sales that the '
              'law asks us to keep.',
            ),
            if (_error case final error?) ...[
              const SizedBox(height: AppSpacing.s12),
              Semantics(
                liveRegion: true,
                child: Text(error, style: TextStyle(color: red)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: red),
            onPressed: _busy ? null : _delete,
            child: Text(_busy ? 'Deleting…' : 'Delete'),
          ),
        ],
      ),
    );
  }
}
