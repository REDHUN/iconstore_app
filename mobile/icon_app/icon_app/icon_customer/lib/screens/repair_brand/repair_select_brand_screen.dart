import 'package:flutter/material.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/colors/legacy_colors.dart';
import '../../core/di/service_locator.dart';
import '../../repositories/repair_repository.dart';
import '../repair_landing/widgets/repair_issue_visual.dart';
import '../repair_landing/widgets/repair_step_progress.dart';
import '../repair_model/repair_select_model_screen.dart';
import '../../theme/app_spacing.dart';

/// Step 1 screen showing all device brands in a 3-column grid (iCON styled).
class RepairSelectBrandScreen extends StatefulWidget {
  final List<dynamic>? initialBrands;
  final List<int> preselectedIssueIds;
  final Map<int, String> issueNames;
  final String serviceMode;
  final String note;
  final int? storeId;

  const RepairSelectBrandScreen({
    super.key,
    this.initialBrands,
    this.preselectedIssueIds = const [],
    this.issueNames = const {},
    this.serviceMode = 'doorstep',
    this.note = '',
    this.storeId,
  });

  @override
  State<RepairSelectBrandScreen> createState() =>
      _RepairSelectBrandScreenState();
}

class _RepairSelectBrandScreenState extends State<RepairSelectBrandScreen> {
  final RepairRepository _repo = resolve<RepairRepository>();
  final TextEditingController _searchCtrl = TextEditingController();

  List<dynamic> _brands = const [];
  bool _loading = true;
  Object? _error;
  bool _showSearch = false;
  late Set<int> _selectedIssueIds;
  late Map<int, String> _issueNames;
  List<dynamic> _allIssues = const [];

  @override
  void initState() {
    super.initState();
    _selectedIssueIds = widget.preselectedIssueIds.toSet();
    _issueNames = Map<int, String>.from(widget.issueNames);
    if (widget.initialBrands != null && widget.initialBrands!.isNotEmpty) {
      _brands = widget.initialBrands!;
      _loading = false;
    } else {
      _loadBrands();
    }
    _loadIssuesSilently();
  }

  Future<void> _loadIssuesSilently() async {
    try {
      final list = await _repo.fetchIssues();
      if (!mounted) return;
      setState(() {
        _allIssues = list;
        for (final item in list) {
          _issueNames[item['id'] as int] = '${item['name']}';
        }
      });
    } catch (_) {}
  }

  Future<void> _loadBrands() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _repo.fetchBrands();
      if (!mounted) return;
      setState(() {
        _brands = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  String? get _serviceSummary {
    if (_selectedIssueIds.isEmpty) return null;
    return _selectedIssueIds
        .map((id) => RepairIssueVisual.shortLabel(_issueNames[id] ?? 'Service'))
        .join(', ');
  }

  Future<void> _pickServices() async {
    if (_allIssues.isEmpty) {
      await _loadIssuesSilently();
      if (!mounted || _allIssues.isEmpty) return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: LegacyColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const RepairSheetHandle(),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Select Service',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: LegacyColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedIssueIds.clear());
                      Navigator.pop(ctx);
                    },
                    child: const Text('Clear'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final raw in _allIssues)
                    Builder(
                      builder: (_) {
                        final issue = Map<String, dynamic>.from(raw as Map);
                        final id = issue['id'] as int;
                        final on = _selectedIssueIds.contains(id);
                        return ChoiceChip(
                          selected: on,
                          label: Text(
                            RepairIssueVisual.shortLabel('${issue['name']}'),
                          ),
                          selectedColor: LegacyColors.primary,
                          backgroundColor: LegacyColors.white,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: on
                                ? LegacyColors.white
                                : LegacyColors.textPrimary,
                          ),
                          side: BorderSide(
                            color: on
                                ? LegacyColors.primary
                                : LegacyColors.border,
                          ),
                          onSelected: (_) {
                            AppHaptics.tap();
                            setState(() {
                              _selectedIssueIds
                                ..clear()
                                ..add(id);
                            });
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  List<dynamic> get _filteredBrands {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _brands;
    return _brands
        .where((b) => '${b['name']}'.toLowerCase().contains(q))
        .toList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filteredBrands;
    return Scaffold(
      backgroundColor: LegacyColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            'Select Brand',
            back: true,
            actions: [
              CircleIconButton(
                _showSearch ? Icons.close : Icons.search_rounded,
                tooltip: 'Search brands',
                onTap: () {
                  setState(() {
                    _showSearch = !_showSearch;
                    if (!_showSearch) _searchCtrl.clear();
                  });
                },
              ),
            ],
          ),
          const RepairStepProgress(
            step: 1,
            totalSteps: 3,
            label: 'Your Device',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                18,
                AppSpacing.page,
                28,
              ),
              children: [
                const Text(
                  'Which phone needs a repair?',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: LegacyColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pick the device that needs a repair.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: LegacyColors.textSecondary,
                  ),
                ),
                if (_serviceSummary != null) ...[
                  const SizedBox(height: 16),
                  RepairSelectionSummaryCard(
                    serviceLabel: _serviceSummary,
                    onChangeService: _pickServices,
                  ),
                ],
                if (_showSearch) ...[
                  const SizedBox(height: 14),
                  SearchField(
                    controller: _searchCtrl,
                    hint: 'Search brand name, e.g. Samsung',
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Select Brand',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: LegacyColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (_loading)
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.08,
                    children: [
                      for (var i = 0; i < 9; i++)
                        const Shimmer(
                          child: ShimmerBox(
                            radius: BorderRadius.all(Radius.circular(16)),
                          ),
                        ),
                    ],
                  )
                else if (_error != null)
                  ErrorView(_error!, onRetry: _loadBrands)
                else if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        'No brands match "${_searchCtrl.text.trim()}".',
                        style: const TextStyle(
                          color: LegacyColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: visible.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.08,
                        ),
                    itemBuilder: (_, i) {
                      final brand = Map<String, dynamic>.from(
                        visible[i] as Map,
                      );
                      return _BrandLogoCard(
                        brand: brand,
                        onTap: () {
                          AppHaptics.tap();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RepairSelectModelScreen(
                                brand: brand,
                                allBrands: _brands,
                                preselectedIssueIds: _selectedIssueIds.toList(),
                                issueNames: _issueNames,
                                serviceMode: widget.serviceMode,
                                note: widget.note,
                                storeId: widget.storeId,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandLogoCard extends StatelessWidget {
  final Map<String, dynamic> brand;
  final VoidCallback onTap;

  const _BrandLogoCard({required this.brand, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final logo = brand['logo']?.toString();
    final name = '${brand['name']}';
    return Material(
      color: LegacyColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: LegacyColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: (logo != null && logo.isNotEmpty)
              ? Center(child: NetImage(logo, height: 54))
              : Center(
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: LegacyColors.textPrimary,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
