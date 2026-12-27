import 'dart:async';

import 'package:flutter/material.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/di/service_locator.dart';
import '../../repositories/repair_repository.dart';
import '../../theme/theme.dart';
import '../repair_brand/repair_select_brand_screen.dart';
import '../repair_issues/repair_issues_screen.dart';
import '../repair_landing/widgets/repair_issue_visual.dart';
import '../repair_landing/widgets/repair_step_progress.dart';

/// Step 1 screen displaying selected brand, series filter grid, and 3-column model grid.
class RepairSelectModelScreen extends StatefulWidget {
  final Map<String, dynamic> brand;
  final List<dynamic> allBrands;
  final List<int> preselectedIssueIds;
  final Map<int, String> issueNames;
  final String serviceMode;
  final String note;
  final int? storeId;

  const RepairSelectModelScreen({
    super.key,
    required this.brand,
    this.allBrands = const [],
    this.preselectedIssueIds = const [],
    this.issueNames = const {},
    this.serviceMode = 'doorstep',
    this.note = '',
    this.storeId,
  });

  @override
  State<RepairSelectModelScreen> createState() =>
      _RepairSelectModelScreenState();
}

class _RepairSelectModelScreenState extends State<RepairSelectModelScreen> {
  final RepairRepository _repo = resolve<RepairRepository>();
  final TextEditingController _searchCtrl = TextEditingController();

  late Map<String, dynamic> _brand;
  List<String> _series = const [];
  String? _selectedSeries;
  bool _seriesLoading = true;

  List<dynamic> _models = const [];
  bool _modelsLoading = true;
  Object? _modelsError;
  bool _showSearch = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _brand = widget.brand;
    _loadBrandData();
  }

  Future<void> _loadBrandData() async {
    _loadSeries();
    _loadModels();
  }

  Future<void> _loadSeries() async {
    setState(() => _seriesLoading = true);
    try {
      final list = await _repo.fetchSeries(brandId: _brand['id'] as int);
      if (!mounted) return;
      setState(() {
        _series = list;
        _seriesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _series = const [];
        _seriesLoading = false;
      });
    }
  }

  Future<void> _loadModels() async {
    setState(() {
      _modelsLoading = true;
      _modelsError = null;
    });
    try {
      final list = await _repo.fetchModels(
        brandId: _brand['id'] as int,
        series: _selectedSeries,
        query: _searchCtrl.text.trim(),
        limit: 200,
      );
      if (!mounted) return;
      setState(() {
        _models = list;
        _modelsLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _modelsError = e;
        _modelsLoading = false;
      });
    }
  }

  String? get _serviceSummary {
    if (widget.preselectedIssueIds.isEmpty) return null;
    return widget.preselectedIssueIds
        .map(
          (id) =>
              RepairIssueVisual.shortLabel(widget.issueNames[id] ?? 'Service'),
        )
        .join(', ');
  }

  void _selectSeries(String? series) {
    AppHaptics.tap();
    setState(() {
      _selectedSeries = (_selectedSeries == series) ? null : series;
    });
    _loadModels();
  }

  void _openChangeBrand() {
    AppHaptics.tap();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => RepairSelectBrandScreen(
          initialBrands: widget.allBrands,
          preselectedIssueIds: widget.preselectedIssueIds,
          issueNames: widget.issueNames,
          serviceMode: widget.serviceMode,
          note: widget.note,
          storeId: widget.storeId,
        ),
      ),
    );
  }

  void _openModel(Map<String, dynamic> model) {
    AppHaptics.tap();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepairIssuesScreen(
          modelId: model['id'] as int,
          preselectedIssueIds: widget.preselectedIssueIds,
          serviceMode: widget.serviceMode,
          note: widget.note,
          storeId: widget.storeId,
          issueNames: widget.issueNames,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.pageGround,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            'Select Model',
            back: true,
            actions: [
              CircleIconButton(
                _showSearch ? Icons.close : Icons.search_rounded,
                tooltip: 'Search models',
                onTap: () {
                  setState(() {
                    _showSearch = !_showSearch;
                    if (!_showSearch && _searchCtrl.text.isNotEmpty) {
                      _searchCtrl.clear();
                      _loadModels();
                    }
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
                Text(
                  'Which phone needs a repair?',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pick the device that needs a repair.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                RepairSelectionSummaryCard(
                  serviceLabel: _serviceSummary,
                  onChangeService: _serviceSummary == null
                      ? null
                      : () => Navigator.maybePop(context),
                  brandLabel: '${_brand['name']}',
                  onChangeBrand: _openChangeBrand,
                ),
                if (_showSearch) ...[
                  const SizedBox(height: 14),
                  SearchField(
                    controller: _searchCtrl,
                    hint: 'Search ${_brand['name']} models...',
                    onSubmitted: (_) => _loadModels(),
                    onChanged: (_) {
                      _debounce?.cancel();
                      _debounce = Timer(const Duration(milliseconds: 320), () {
                        if (mounted) _loadModels();
                      });
                    },
                  ),
                ],
                if (!_seriesLoading && _series.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Select Series',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                      if (_selectedSeries != null)
                        TextButton(
                          onPressed: () => _selectSeries(null),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: context.colors.mainInk,
                          ),
                          child: const Text(
                            'All series',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: _series.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.35,
                        ),
                    itemBuilder: (_, i) {
                      final s = _series[i];
                      final on = _selectedSeries == s;
                      return Material(
                        color: on
                            ? context.colors.actionPrimary
                            : context.colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: on
                                ? context.colors.mainInk
                                : context.colors.borderHairline,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _selectSeries(s),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Center(
                              child: Text(
                                s,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: on
                                      ? context.colors.onActionPrimary
                                      : context.colors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select Model',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ),
                    if (!_modelsLoading && _models.isNotEmpty)
                      Text(
                        '${_models.length} models',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: context.colors.textSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_modelsLoading)
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.72,
                    children: [
                      for (var i = 0; i < 6; i++)
                        const Shimmer(
                          child: ShimmerBox(
                            radius: BorderRadius.all(Radius.circular(16)),
                          ),
                        ),
                    ],
                  )
                else if (_modelsError != null)
                  ErrorView(_modelsError!, onRetry: _loadModels)
                else if (_models.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.colors.borderHairline),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'No models found for this filter.',
                          style: TextStyle(color: context.colors.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            _selectedSeries = null;
                            _loadModels();
                          },
                          child: const Text('Show all models'),
                        ),
                      ],
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: _models.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.72,
                        ),
                    itemBuilder: (_, i) {
                      final m = Map<String, dynamic>.from(_models[i] as Map);
                      return _ModelTileCard(
                        model: m,
                        onTap: () => _openModel(m),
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

class _ModelTileCard extends StatelessWidget {
  final Map<String, dynamic> model;
  final VoidCallback onTap;

  const _ModelTileCard({required this.model, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final img = model['image']?.toString();
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: context.colors.borderHairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: (img != null && img.isNotEmpty)
                      ? NetImage(img, height: 84)
                      : const PhoneMock(height: 76),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${model['display_name'] ?? model['name']}',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.25,
                  fontWeight: FontWeight.w500,
                  color: context.colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
