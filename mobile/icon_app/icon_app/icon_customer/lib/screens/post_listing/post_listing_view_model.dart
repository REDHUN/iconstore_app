import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../repositories/catalog_repository.dart';
import '../../repositories/market_repository.dart';
import '../../state/auth_state.dart';
import '../../state/market_state.dart';
import '../../theme/theme.dart' show AppNewAd;
import '../login/login_input.dart' show mobileDigits, mobileWords;

/// Draft photo either already hosted on the server or freshly picked locally.
class ListingPhotoDraft {
  final int? id;
  final String? url;
  final Uint8List? bytes;

  const ListingPhotoDraft({this.id, this.url, this.bytes});
}

/// What an ad cannot do without, in the order of the page, and the step it is on.
enum AdPart {
  photos(1),
  title(1),
  condition(2),
  price(3),
  place(3),
  phone(3);

  const AdPart(this.step);

  final int step;
}

/// Form state and submission handler for creating or editing a marketplace listing.
class PostListingViewModel extends ChangeNotifier {
  static const int maxPhotos = 6;
  static const int titleLength = 80;
  static const int descriptionLength = 3000;
  static const int priceDigits = 7;
  static const int maxPrice = 1000000;
  static const List<String> ages = [
    'Under 6 months',
    '6–12 months',
    '1–2 years',
    '2–3 years',
    'Over 3 years',
  ];
  static const List<String> storages = [
    '4 / 64 GB',
    '6 / 128 GB',
    '8 / 128 GB',
    '8 / 256 GB',
    '12 / 256 GB',
    '12 / 512 GB',
  ];

  final MarketRepository _marketRepository;
  final Map<String, dynamic>? existingListing;

  final TextEditingController titleController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController storageController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  final List<ListingPhotoDraft> _photos = [];
  Map<String, dynamic>? _model;
  MarketPlace? _place;
  String? _condition;
  String? _age;
  bool _bill = false;
  bool _box = false;
  bool _whatsapp = true;
  bool _busy = false;
  bool _autoTitle = true;
  bool _disposed = false;

  int _step = 1;
  bool _otherSize = false;

  /// A size of the seller's own, kept while the list takes the place of its field.
  String _ownSize = '';

  /// What was missing when the button was last pressed, and still is.
  final _asked = <AdPart>{};

  /// What the page started with.
  late final List<Object?> _first;
  late (bool, String) _seen;

  PostListingViewModel({
    required AuthState authState,
    this.existingListing,
    MarketRepository? marketRepository,
  }) : _marketRepository = marketRepository ?? resolve<MarketRepository>() {
    _hydrate(authState.user ?? {});
    storageController.addListener(_syncTitle);
    _first = _filled();
    _seen = _look();
    for (final typed in _typed) {
      typed.addListener(_onTyped);
    }
  }

  List<TextEditingController> get _typed => [
    titleController,
    priceController,
    storageController,
    descriptionController,
    phoneController,
  ];

  bool get isEditing => existingListing != null;
  List<ListingPhotoDraft> get photos => List.unmodifiable(_photos);
  int get remainingPhotoSlots => maxPhotos - _photos.length;
  Map<String, dynamic>? get model => _model;
  MarketPlace? get place => _place;
  String? get condition => _condition;
  String? get age => _age;
  bool get bill => _bill;
  bool get box => _box;
  bool get whatsapp => _whatsapp;
  bool get busy => _busy;
  int get step => _step;

  /// Whether the size is typed in, and not one of [storages].
  bool get otherSize => _otherSize;

  /// Whether the seller filled in or changed something. What the app filled in by
  /// itself does not count.
  bool get changed => !listEquals(_filled(), _first);

  List<Object?> _filled() => [
    _autoTitle ? '' : titleController.text.trim(),
    priceController.text,
    storageController.text.trim(),
    descriptionController.text.trim(),
    phoneController.text,
    _model?['id'],
    _place?.lat,
    _place?.lng,
    _place?.name,
    _condition,
    _age,
    _bill,
    _box,
    _whatsapp,
    ..._photos,
  ];

  (bool, String) _look() =>
      (changed, [for (final part in AdPart.values) wrong(part)].join('|'));

  /// The page is drawn again only when what is typed changes more than the field
  /// it is typed in.
  void _onTyped() {
    _forget();
    if (_look() != _seen) notifyListeners();
  }

  void _forget() => _asked.removeWhere((part) => _missing(part) == null);

  @override
  void notifyListeners() {
    _forget();
    _seen = _look();
    super.notifyListeners();
  }

  void _hydrate(Map<String, dynamic> user) {
    String str(Object? v) => v is String ? v : '';
    final l = existingListing;
    if (l != null) {
      titleController.text = str(l['title']);
      _autoTitle = false;
      priceController.text = amountText((l['price'] as num).round());
      storageController.text = str(l['storage']);
      _otherSize =
          storageController.text.isNotEmpty &&
          !storages.contains(storageController.text);
      descriptionController.text = str(l['description']);
      if (l['lat'] is num && l['lng'] is num) {
        _place = MarketPlace(
          lat: (l['lat'] as num).toDouble(),
          lng: (l['lng'] as num).toDouble(),
          name: str(l['city']),
          label: str(l['place_label']),
          city: str(l['city']),
        );
      }
      phoneController.text = mobileWords(
        mobileDigits(str(l['contact']?['phone'])),
      );
      _whatsapp = l['contact']?['whatsapp'] != false;
      _condition = l['condition'] as String?;
      _age = l['age'] as String?;
      _bill = l['has_bill'] == true;
      _box = l['has_box'] == true;
      if (l['model_id'] != null) {
        _model = {'id': l['model_id'], 'display_name': l['model']};
      }
      for (final img in ((l['images'] as List?) ?? const [])) {
        _photos.add(
          ListingPhotoDraft(id: img['id'] as int?, url: img['url'] as String?),
        );
      }
    } else {
      var phone = str(user['phone']).replaceAll(RegExp(r'\D'), '');
      if (phone.length > 10) phone = phone.substring(phone.length - 10);
      phoneController.text = mobileWords(phone);
    }
  }

  void _syncTitle() {
    if (!_autoTitle || _model == null) return;
    final storage = storageController.text.trim();
    titleController.text = storage.isEmpty
        ? '${_model!['display_name']}'
        : '${_model!['display_name']}, $storage';
  }

  void onTitleManuallyEdited() {
    _autoTitle = false;
    _onTyped();
  }

  /// A second time takes it off.
  void selectStorage(String storage) {
    storageController.text = storageController.text == storage ? '' : storage;
    notifyListeners();
  }

  /// The field in place of the list, or the list again.
  void toggleOtherSize() {
    _otherSize = !_otherSize;
    final typed = storageController.text.trim();
    if (_otherSize) {
      if (typed.isEmpty) storageController.text = _ownSize;
    } else if (!storages.contains(typed)) {
      // Not sent while it cannot be seen.
      _ownSize = typed;
      storageController.text = '';
    } else {
      storageController.text = typed;
    }
    notifyListeners();
  }

  void addPhotos(List<ListingPhotoDraft> picked) {
    if (picked.isEmpty) return;
    _photos.addAll(picked.take(remainingPhotoSlots));
    notifyListeners();
  }

  void removePhotoAt(int index) {
    if (index < 0 || index >= _photos.length) return;
    _photos.removeAt(index);
    notifyListeners();
  }

  void makeCoverPhoto(int index) {
    if (index <= 0 || index >= _photos.length) return;
    _photos.insert(0, _photos.removeAt(index));
    notifyListeners();
  }

  void setModel(Map<String, dynamic>? picked) {
    _model = picked == null || picked['id'] == null ? null : picked;
    if (_model != null && (_autoTitle || titleController.text.trim().isEmpty)) {
      _autoTitle = true;
      _syncTitle();
    }
    notifyListeners();
  }

  void setCondition(String key) {
    _condition = key;
    notifyListeners();
  }

  void toggleAge(String value) {
    _age = _age == value ? null : value;
    notifyListeners();
  }

  void setBill(bool v) {
    _bill = v;
    notifyListeners();
  }

  void setBox(bool v) {
    _box = v;
    notifyListeners();
  }

  void setWhatsapp(bool v) {
    _whatsapp = v;
    notifyListeners();
  }

  void setPlace(MarketPlace place) {
    _place = place;
    notifyListeners();
  }

  String? _missing(AdPart part) {
    switch (part) {
      case AdPart.photos:
        return _photos.isEmpty ? 'Add at least one photo of your phone' : null;
      case AdPart.title:
        return titleController.text.trim().length < 4
            ? 'Add a short title'
            : null;
      case AdPart.condition:
        return _condition == null ? 'Choose the condition of your phone' : null;
      case AdPart.price:
        final price = amountOf(priceController.text);
        return price <= 0
            ? 'Enter your price'
            : price > maxPrice
            ? 'Price looks too high'
            : null;
      case AdPart.place:
        return _place == null ? 'Pick where the phone is' : null;
      case AdPart.phone:
        return RegExp(
              r'^[6-9]\d{9}$',
            ).hasMatch(mobileDigits(phoneController.text))
            ? null
            : 'Enter a valid 10 digit number';
    }
  }

  /// What to say under [part]. Nothing before its button has been pressed.
  String? wrong(AdPart part) => _asked.contains(part) ? _missing(part) : null;

  /// Looks at the parts of [step], or at all of them, and gives the first that
  /// something is missing in.
  AdPart? check({int? step}) {
    _asked.addAll(
      AdPart.values.where((part) => step == null || part.step == step),
    );
    notifyListeners();
    for (final part in AdPart.values) {
      if (_asked.contains(part) && (step == null || part.step == step)) {
        return part;
      }
    }
    return null;
  }

  void openStep(int step) {
    if (step == _step || step < 1 || step > AppNewAd.steps) return;
    _step = step;
    notifyListeners();
  }

  /// Sends the ad, unless [check] finds something, or it is being sent.
  Future<({bool saved, Object? error})> submit() async {
    if (_busy || check() != null) return (saved: false, error: null);

    _busy = true;
    notifyListeners();
    try {
      final body = {
        'title': titleController.text.trim(),
        'price': amountOf(priceController.text),
        'condition': _condition,
        'model_id': _model?['id'],
        'storage': storageController.text.trim(),
        'age': _age,
        'has_bill': _bill,
        'has_box': _box,
        'description': descriptionController.text.trim(),
        'lat': _place!.lat,
        'lng': _place!.lng,
        if (_place!.placeId.isNotEmpty) 'place_id': _place!.placeId,
        if (_place!.city.isNotEmpty) 'city': _place!.city,
        'phone': mobileDigits(phoneController.text),
        'whatsapp': _whatsapp,
        'images': [
          for (final p in _photos)
            p.id != null ? {'id': p.id} : {'data': base64Encode(p.bytes!)},
        ],
      };
      await _marketRepository.saveListing(
        listingId: existingListing?['id'] as int?,
        body: body,
      );
      return (saved: true, error: null);
    } catch (e) {
      return (saved: false, error: e);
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
    for (final typed in _typed) {
      typed.dispose();
    }
    super.dispose();
  }
}

/// ViewModel powering the phone model picker bottom sheet in [PostListingScreen].
class ModelPickerViewModel extends ChangeNotifier {
  final CatalogRepository _catalogRepository;
  final TextEditingController queryController = TextEditingController();

  bool _loading = true;
  Object? _error;
  List<dynamic> _models = const [];
  bool _disposed = false;

  ModelPickerViewModel({CatalogRepository? catalogRepository})
    : _catalogRepository = catalogRepository ?? resolve<CatalogRepository>();

  bool get loading => _loading;
  Object? get error => _error;
  List<dynamic> get models => _models;

  /// Counts the questions, and every letter typed since: an answer to another than
  /// the last of them comes too late.
  int _last = 0;
  Timer? _rest;

  /// Asks when no letter has been typed for a moment.
  void typed() {
    _last++;
    _rest?.cancel();
    _rest = Timer(AppNewAd.typingRest, load);
  }

  void clear() {
    queryController.clear();
    load();
  }

  Future<void> load() async {
    _rest?.cancel();
    final asked = ++_last;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _catalogRepository.fetchModels(
        service: 'all',
        query: queryController.text.trim(),
      );
      if (_disposed || asked != _last) return;
      _models = result;
    } catch (e) {
      if (_disposed || asked != _last) return;
      _error = e;
    }
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _rest?.cancel();
    queryController.dispose();
    super.dispose();
  }
}
