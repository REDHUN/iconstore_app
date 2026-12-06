import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/booking_fields.dart';
import '../../common/widgets/common.dart';
import '../../state/auth_state.dart';
import 'profile_view_model.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ProfileViewModel(c.read<AuthState>()),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView();

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  final _form = GlobalKey<FormState>();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final vm = context.read<ProfileViewModel>();
    final ok = await vm.save();
    if (!mounted) return;
    if (ok) {
      showMessage(context, 'Profile saved', success: true);
      Navigator.pop(context);
    } else if (vm.error != null) {
      showMessage(context, vm.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ProfileViewModel>();
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader('My profile', back: true),
          Expanded(
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  TextFormField(
                    controller: vm.nameController,
                    decoration: const InputDecoration(labelText: 'Name *'),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: vm.emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 18),
                  AddressFields(
                    street: vm.streetController,
                    street2: vm.street2Controller,
                    city: vm.cityController,
                    zip: vm.zipController,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAction(
        child: Selector<ProfileViewModel, bool>(
          selector: (_, m) => m.busy,
          builder: (_, busy, _) => FilledButton(
            onPressed: busy ? null : _save,
            child: const Text('Save'),
          ),
        ),
      ),
    );
  }
}
