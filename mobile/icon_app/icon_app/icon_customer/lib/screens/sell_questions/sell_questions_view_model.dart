import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/sell_repository.dart';

/// Loads condition questionnaire for a phone model and calculates the buyback quote.
class SellQuestionsViewModel extends ChangeNotifier {
  final int modelId;
  final int variantId;
  final SellRepository _repository;

  bool _loading = true;
  bool _busy = false;
  Object? _error;
  List<dynamic> _questions = const [];
  final Map<int, int> _single = {};
  final Set<int> _multi = {};
  bool _disposed = false;

  SellQuestionsViewModel({
    required this.modelId,
    required this.variantId,
    SellRepository? repository,
  }) : _repository = repository ?? resolve<SellRepository>();

  bool get loading => _loading;
  bool get busy => _busy;
  Object? get error => _error;
  List<dynamic> get questions => _questions;
  Map<int, int> get singleAnswers => Map.unmodifiable(_single);
  Set<int> get multiAnswers => Set.unmodifiable(_multi);

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final list = await _repository.fetchQuestions(modelId);
      if (_disposed) return;
      _questions = list;
    } catch (e) {
      if (_disposed) return;
      _error = e;
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  void selectSingle(int questionId, int optionId) {
    _single[questionId] = optionId;
    notifyListeners();
  }

  void toggleMulti(int optionId) {
    if (!_multi.remove(optionId)) {
      _multi.add(optionId);
    }
    notifyListeners();
  }

  Future<
    ({
      Map<String, dynamic>? quote,
      List<int> optionIds,
      String? validationError,
      Object? error,
    })
  >
  getPrice() async {
    final unanswered = _questions.where(
      (q) => q['type'] == 'single' && !_single.containsKey(q['id']),
    );
    if (unanswered.isNotEmpty) {
      return (
        quote: null,
        optionIds: const <int>[],
        validationError: 'Please answer: ${unanswered.first['question']}',
        error: null,
      );
    }

    _busy = true;
    notifyListeners();
    final optionIds = [..._single.values, ..._multi];
    try {
      final quote = await _repository.calculateQuote(
        variantId: variantId,
        optionIds: optionIds,
      );
      return (
        quote: quote,
        optionIds: optionIds,
        validationError: null,
        error: null,
      );
    } catch (e) {
      return (
        quote: null,
        optionIds: optionIds,
        validationError: null,
        error: e,
      );
    } finally {
      if (!_disposed) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
