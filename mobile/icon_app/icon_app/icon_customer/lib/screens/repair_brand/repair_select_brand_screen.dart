import 'package:flutter/material.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/di/service_locator.dart';
import '../../repositories/repair_repository.dart';
import '../../theme/theme.dart';
import '../../ui/components/app_feedback.dart';
import '../../ui/components/app_pressable.dart';
import '../../ui/components/fit_labels.dart';
import '../repair_landing/widgets/repair_brand_card.dart';
import '../repair_landing/widgets/repair_chosen.dart';
import '../repair_landing/widgets/repair_issue_visual.dart';
import '../repair_landing/widgets/repair_search.dart';
import '../repair_landing/widgets/repair_step_page.dart';
import '../repair_model/repair_select_model_screen.dart';

/// The first step: which brand the phone is of.
class RepairSelectBrandScreen extends StatefulWidget {
  final List<dynamic>? initialBrands;
  final List<int> preselectedIssueIds;
  final Map<int, String> issueNames;

  /// The services, when the page before has them already: their pictures are then
  /// here at once.
  final List<dynamic> issues;
  final String serviceMode;
  final String note;
  final int? storeId;

  const RepairSelectBrandScreen({
    super.key,
    this.initialBrands,
    this.preselectedIssueIds = const [],
    this.issueNames = const {},
    this.issues = const [],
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
  late Set<int> _selectedIssueIds;
  late Map<int, String> _issueNames;
  late List<dynamic> _allIssues;

  @override
  void initState() {
    super.initState();
    _selectedIssueIds = widget.preselectedIssueIds.toSet();
    _issueNames = Map<int, String>.from(widget.issueNames);
    _allIssues = widget.issues;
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
    // -1 is "Clear".
    final picked = await showAppSheet<int>(
      context: context,
      expand: true,
      radius: AppMarket.sheetR,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.page,
              right: AppSpacing.s8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Select Service',
                      style: AppRepair.section(sheet.text),
                    ),
                  ),
                ),
                AppPressable(
                  onTap: () => Navigator.pop(sheet, -1),
                  semanticLabel: 'Clear',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text('Clear', style: AppRepair.more(sheet.text)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.s4,
                AppSpacing.page,
                AppSpacing.s20 + MediaQuery.viewPaddingOf(sheet).bottom,
              ),
              child: Wrap(
                spacing: AppRepair.pillGap,
                children: [
                  for (final issue in _allIssues)
                    RepairPill(
                      label: RepairIssueVisual.shortLabel('${issue['name']}'),
                      chosen: _selectedIssueIds.contains(issue['id']),
                      onTap: () {
                        AppHaptics.tap();
                        Navigator.pop(sheet, issue['id'] as int);
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedIssueIds.clear();
      if (picked >= 0) _selectedIssueIds.add(picked);
    });
  }

  /// The service whose picture is shown. Its icon follows from its name while the
  /// services are not here.
  Map<String, dynamic> get _shownIssue {
    final id = _selectedIssueIds.first;
    for (final issue in _allIssues) {
      if (issue['id'] == id) return Map<String, dynamic>.from(issue as Map);
    }
    return {'id': id, 'name': _issueNames[id]};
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

  void _open(Map<String, dynamic> brand) {
    AppHaptics.tap();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepairSelectModelScreen(
          brand: brand,
          allBrands: _brands,
          preselectedIssueIds: _selectedIssueIds.toList(),
          issueNames: _issueNames,
          issues: _allIssues,
          serviceMode: widget.serviceMode,
          note: widget.note,
          storeId: widget.storeId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RepairStepPage(
    title: 'Select Brand',
    step: 1,
    label: 'Your Device',
    child: LayoutBuilder(
      builder: (context, box) {
        final sides = RepairStepPage.sides(context);
        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: sides.copyWith(top: AppRepair.pagePadTop),
              sliver: SliverToBoxAdapter(child: _head(context)),
            ),
            if (!_loading && _error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorView(_error!, onRetry: _loadBrands),
              )
            else
              SliverPadding(
                padding: sides.copyWith(
                  top: AppRepair.gridTop,
                  bottom:
                      AppRepair.pageFoot + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: _list(context, box.maxWidth - sides.horizontal),
              ),
          ],
        );
      },
    ),
  );

  Widget _head(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(
          'Which phone needs a repair?',
          style: AppRepair.heading(context.text),
        ),
      ),
      if (_serviceSummary case final name?) ...[
        const SizedBox(height: AppRepair.headingGap),
        RepairChosenService(
          issue: _shownIssue,
          name: name,
          onChange: _pickServices,
        ),
      ],
      const SizedBox(height: AppRepair.searchTop),
      RepairSearch(
        controller: _searchCtrl,
        hint: 'Search brand name, e.g. Samsung',
        onChanged: (_) => setState(() {}),
        onClear: () => setState(_searchCtrl.clear),
      ),
    ],
  );

  Widget _list(BuildContext context, double width) {
    final visible = _filteredBrands;
    if (!_loading && visible.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s32),
          child: Text(
            'No brands match "${_searchCtrl.text.trim()}".',
            textAlign: TextAlign.center,
            style: AppRepair.hint(context.text),
          ),
        ),
      );
    }

    final style = AppRepair.cardName(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    final columns = AppRepair.cards(
      width,
      scaler.scale(style.fontSize!) / style.fontSize!,
    );
    // Of all brands and not only of those found: the words then keep their size
    // while somebody types.
    final words = fitLabels(
      context,
      labels: [for (final brand in _brands) '${brand['name']}'],
      style: style,
      room:
          (width - AppRepair.gap * (columns - 1)) / columns -
          AppRepair.brandBigSide * 2,
    );
    return SliverGrid.builder(
      itemCount: _loading ? 9 : visible.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: AppRepair.gap,
        crossAxisSpacing: AppRepair.gap,
        mainAxisExtent:
            AppRepair.brandBig -
            AppRepair.brandBigName +
            AppMarket.line(style, words),
      ),
      itemBuilder: (context, i) => _loading
          ? const Shimmer(child: ShimmerBox(radius: AppRepair.flowCardR))
          : RepairBrandCard(
              brand: Map<String, dynamic>.from(visible[i] as Map),
              words: words,
              onTap: _open,
            ),
    );
  }
}
