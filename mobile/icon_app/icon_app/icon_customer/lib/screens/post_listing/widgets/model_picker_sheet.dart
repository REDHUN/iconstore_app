import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../common/widgets/common.dart';
import '../../../common/widgets/shimmer.dart';
import '../post_listing_view_model.dart';

/// Modal bottom sheet allowing sellers to search and select their device model.
class ModelPickerSheet extends StatelessWidget {
  const ModelPickerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ModelPickerViewModel()..load(),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Consumer<ModelPickerViewModel>(
            builder: (context, vm, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Which phone are you selling?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 12),
                SearchField(
                  controller: vm.queryController,
                  hint: 'Search model, e.g. Galaxy S23',
                  onChanged: (_) => vm.load(),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: vm.loading
                      ? const ShimmerList(
                          count: 6,
                          itemHeight: 60,
                          padding: EdgeInsets.symmetric(vertical: 8),
                        )
                      : ListView(
                          padding: const EdgeInsets.only(bottom: 16),
                          children: [
                            for (final m in vm.models)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: SizedBox(
                                  width: 40,
                                  child: NetImage(
                                    m['image']?.toString(),
                                    height: 44,
                                  ),
                                ),
                                title: Text(
                                  '${m['display_name']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                onTap: () => Navigator.pop(
                                  context,
                                  Map<String, dynamic>.from(m as Map),
                                ),
                              ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const SizedBox(
                                width: 40,
                                child: Icon(Icons.help_outline),
                              ),
                              title: const Text('My model isn’t listed'),
                              subtitle: const Text(
                                'Just describe it in the title',
                              ),
                              onTap: () => Navigator.pop(
                                context,
                                <String, dynamic>{'id': null},
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
