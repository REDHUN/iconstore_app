import 'dart:async';

import 'package:flutter/material.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../core/di/service_locator.dart';
import '../../repositories/repair_repository.dart';
import '../../theme/theme.dart';
import '../../ui/components/app_pressable.dart';
import '../../ui/components/fit_labels.dart';
import '../repair_brand/repair_select_brand_screen.dart';
import '../repair_issues/repair_issues_screen.dart';
import '../repair_landing/widgets/repair_card.dart';
import '../repair_landing/widgets/repair_chosen.dart';
import '../repair_landing/widgets/repair_issue_visual.dart';
import '../repair_landing/widgets/repair_phone_photo.dart';
import '../repair_landing/widgets/repair_search.dart';
import '../repair_landing/widgets/repair_step_page.dart';

/// [models] in the order of [series]. Inside a series, and for a phone without
/// one, which come last, the order the server gave them is kept.
List<dynamic> repairModelsBySeries(List<dynamic> models, List<String> series) {
  final groups = [for (final _ in series) <dynamic>[]];
  final rest = <dynamic>[];
  for (final model in models) {
    final at = series.indexOf('${model['series'] ?? ''}');
    (at < 0 ? rest : groups[at]).add(model);
  }
  return [for (final group in groups) ...group, ...rest];
}

/// The first step, once the brand is known: which phone it is.
class RepairSelectModelScreen extends StatefulWidget {
  final Map<String, dynamic> brand;
  final List<dynamic> allBrands;
  final List<int> preselectedIssueIds;
  final Map<int, String> issueNames;

  /// The services, for the picture of the one that was chosen.
  final List<dynamic> issues;
  final String serviceMode;
  final String note;
  final int? storeId;

  const RepairSelectModelScreen({
    super.key,
    required this.brand,
    this.allBrands = const [],
    this.preselectedIssueIds = const [],
    this.issueNames = const {},
    this.issues = const [],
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
  Timer? _debounce;

  /// Counts the questions, so that a slow answer cannot take the place of a
  /// later one.
  int _asked = 0;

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
    _debounce?.cancel();
    final asked = ++_asked;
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
      if (!mounted || asked != _asked) return;
      setState(() {
        _models = list;
        _modelsLoading = false;
      });
    } catch (e) {
      if (!mounted || asked != _asked) return;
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
          issues: widget.issues,
          serviceMode: widget.serviceMode,
          note: widget.note,
          storeId: widget.storeId,
        ),
      ),
    );
  }

  /// The service whose picture is shown. Its icon follows from its name while the
  /// services are not here.
  Map<String, dynamic> get _shownIssue {
    final id = widget.preselectedIssueIds.first;
    for (final issue in widget.issues) {
      if (issue['id'] == id) return Map<String, dynamic>.from(issue as Map);
    }
    return {'id': id, 'name': widget.issueNames[id]};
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
  Widget build(BuildContext context) => RepairStepPage(
    title: 'Select Model',
    step: 1,
    label: 'Your Device',
    child: LayoutBuilder(
      builder: (context, box) {
        final sides = RepairStepPage.sides(context);
        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.only(top: AppRepair.pagePadTop),
              sliver: SliverToBoxAdapter(child: _head(context, sides)),
            ),
            if (!_waiting && _modelsError != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorView(_modelsError!, onRetry: _loadModels),
              )
            else
              SliverPadding(
                padding: sides.copyWith(
                  top: AppRepair.modelsTop,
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

  /// Waits for the series too: the phones stand in their order.
  bool get _waiting => _modelsLoading || _seriesLoading;

  Widget _head(BuildContext context, EdgeInsets sides) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: sides,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Which phone needs a repair?',
                style: AppRepair.heading(context.text),
              ),
            ),
            const SizedBox(height: AppRepair.headingGap),
            RepairChosen(
              service: switch (_serviceSummary) {
                null => null,
                final name => (
                  issue: _shownIssue,
                  name: name,
                  onChange: () => Navigator.maybePop(context),
                ),
              },
              brand: _brand,
              onChangeBrand: _openChangeBrand,
            ),
            const SizedBox(height: AppRepair.searchTop),
            RepairSearch(
              controller: _searchCtrl,
              hint: 'Search ${_brand['name']} models...',
              onSubmitted: _loadModels,
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 320), () {
                  if (mounted) _loadModels();
                });
              },
              onClear: () {
                _searchCtrl.clear();
                _loadModels();
              },
            ),
          ],
        ),
      ),
      if (!_seriesLoading && _series.isNotEmpty) ...[
        const SizedBox(height: AppRepair.partTop),
        Padding(
          padding: sides,
          child: Semantics(
            header: true,
            child: Text(
              'Select Series',
              style: AppRepair.subheading(context.text),
            ),
          ),
        ),
        const SizedBox(height: AppRepair.pillsTop),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: sides,
          child: Row(
            spacing: AppRepair.pillGap,
            children: [
              _pill(null, 'All series'),
              for (final series in _series) _pill(series, series),
            ],
          ),
        ),
      ],
      const SizedBox(height: AppRepair.partTop),
      Padding(
        padding: sides,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Select Model',
                  style: AppRepair.subheading(context.text),
                ),
              ),
            ),
            if (!_waiting && _models.isNotEmpty)
              Text(
                _models.length == 1 ? '1 model' : '${_models.length} models',
                style: AppRepair.small(context.text),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _pill(String? series, String name) => Builder(
    builder: (context) => RepairPill(
      label: name,
      chosen: _selectedSeries == series,
      onTap: () {
        _selectSeries(series);
        // One that is half off the screen comes to the middle.
        Scrollable.ensureVisible(
          context,
          alignment: 0.5,
          duration: AppMotion.of(context, AppMotion.standard),
          curve: AppMotion.curve,
        );
      },
    ),
  );

  Widget _list(BuildContext context, double width) {
    if (!_waiting && _models.isEmpty) {
      return SliverToBoxAdapter(child: _nothing(context));
    }

    final models = _selectedSeries == null
        ? repairModelsBySeries(_models, _series)
        : _models;
    final names = [for (final model in models) _nameOf(model)];
    final style = AppRepair.modelName(context.text);
    final scaler = MediaQuery.textScalerOf(context);
    final columns = AppRepair.cards(
      width,
      scaler.scale(style.fontSize!) / style.fontSize!,
    );
    final room =
        (width - AppRepair.gap * (columns - 1)) / columns -
        AppRepair.modelSide * 2;
    final words = fitLines(
      context,
      labels: names,
      style: style,
      room: room,
      lines: 2,
    );
    final lines =
        names.any(
          (name) =>
              linesOf(
                context,
                name,
                style,
                width: room,
                max: 2,
                scaler: words,
              ) >
              1,
        )
        ? 2
        : 1;
    return SliverGrid.builder(
      itemCount: _waiting ? 6 : models.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: AppRepair.gap,
        crossAxisSpacing: AppRepair.gap,
        mainAxisExtent:
            AppRepair.model +
            (AppMarket.line(style, words) - AppRepair.modelLine) * lines,
      ),
      itemBuilder: (context, i) => _waiting
          ? const Shimmer(child: ShimmerBox(radius: AppRepair.flowCardR))
          : _ModelCard(
              model: Map<String, dynamic>.from(models[i] as Map),
              name: names[i],
              words: words,
              lines: lines,
              onTap: _openModel,
            ),
    );
  }

  /// Without the brand, which has been chosen.
  static String _nameOf(dynamic model) =>
      '${model['name'] ?? model['display_name'] ?? ''}';

  Widget _nothing(BuildContext context) => RepairCard(
    radius: AppRepair.flowCardR,
    padding: const EdgeInsets.symmetric(
      vertical: AppSpacing.s24,
      horizontal: AppSpacing.s20,
    ),
    child: Column(
      children: [
        Text(
          'No models found for this filter.',
          textAlign: TextAlign.center,
          style: AppRepair.hint(context.text),
        ),
        const SizedBox(height: AppSpacing.s12),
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
  );
}

class _ModelCard extends StatelessWidget {
  final Map<String, dynamic> model;
  final String name;
  final TextScaler words;
  final int lines;
  final ValueChanged<Map<String, dynamic>> onTap;

  const _ModelCard({
    required this.model,
    required this.name,
    required this.words,
    required this.lines,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: () => onTap(model),
    semanticLabel: name,
    child: RepairCard(
      radius: AppRepair.flowCardR,
      padding: EdgeInsets.fromLTRB(
        AppRepair.modelSide,
        AppRepair.modelTop(lines),
        AppRepair.modelSide,
        0,
      ),
      child: Column(
        children: [
          SizedBox(
            height: AppRepair.modelPhoto,
            child: RepairPhonePhoto(model['image']?.toString()),
          ),
          SizedBox(height: AppRepair.modelNameTop(lines)),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: lines,
            textScaler: words,
            style: AppRepair.modelName(context.text),
          ),
        ],
      ),
    ),
  );
}
