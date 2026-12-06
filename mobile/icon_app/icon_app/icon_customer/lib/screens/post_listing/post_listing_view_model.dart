import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../repositories/catalog_repository.dart';
import '../../repositories/market_repository.dart';
import '../../state/auth_state.dart';
import '../../state/market_state.dart';

/// Draft photo either already hosted on the server or freshly picked locally.
class ListingPhotoDraft {
  final int? id;
  final String? url;
  final Uint8List? bytes;

  const ListingPhotoDraft({this.id, this.url, this.bytes});
}

/// Form state and submission handler for creating or editing a marketplace listing.
class PostListingViewModel extends ChangeNotifier {
  static const int maxPhotos = 6;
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
  bool _placeMissing = false;
  String? _condition;
  String? _age;
  bool _bill = false;
  bool _box = false;
  bool _whatsapp = true;
  bool _busy = false;
  bool _autoTitle = true;
  bool _disposed = false;

  PostListingViewModel({
    required AuthState authState,
    this.existingListing,
    MarketRepository? marketRepository,
  }) : _marketRepository = marketRepository ?? resolve<MarketRepository>() {
    _hydrate(authState.user ?? {});
    storageController.addListener(_syncTitle);
  }

  bool get isEditing => existingListing != null;
  List<ListingPhotoDraft> get photos => List.unmodifiable(_photos);
  int get remainingPhotoSlots => maxPhotos - _photos.length;
  Map<String, dynamic>? get model => _model;
  MarketPlace? get place => _place;
  bool get placeMissing => _placeMissing;
  String? get condition => _condition;
  String? get age => _age;
  bool get bill => _bill;
  bool get box => _box;
  bool get whatsapp => _whatsapp;
  bool get busy => _busy;

  void _hydrate(Map<String, dynamic> user) {
    String str(Object? v) => v is String ? v : '';
    final l = existingListing;
    if (l != null) {
      titleController.text = str(l['title']);
      _autoTitle = false;
      priceController.text = (l['price'] as num).round().toString();
      storageController.text = str(l['storage']);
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
      phoneController.text = str(l['contact']?['phone']);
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
      phoneController.text = phone;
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
  }

  void selectStorage(String storage) {
    storageController.text = storage;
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
    _placeMissing = false;
    notifyListeners();
  }

  void markPlaceMissing() {
    _placeMissing = true;
    notifyListeners();
  }

  Future<({bool saved, Object? error, String? validationError})> submit({
    required bool formValid,
  }) async {
    if (_photos.isEmpty) {
      return (
        saved: false,
        error: null,
        validationError: 'Add at least one photo of your phone',
      );
    }
    if (_condition == null) {
      return (
        saved: false,
        error: null,
        validationError: 'Choose the condition of your phone',
      );
    }
    if (_place == null) {
      markPlaceMissing();
      return (
        saved: false,
        error: null,
        validationError: 'Pick where the phone is',
      );
    }
    if (!formValid) {
      return (saved: false, error: null, validationError: null);
    }

    _busy = true;
    notifyListeners();
    try {
      final body = {
        'title': titleController.text.trim(),
        'price': int.parse(priceController.text.replaceAll(RegExp(r'\D'), '')),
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
        'phone': phoneController.text.trim(),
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
      return (saved: true, error: null, validationError: null);
    } catch (e) {
      return (saved: false, error: e, validationError: null);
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
    storageController.removeListener(_syncTitle);
    titleController.dispose();
    priceController.dispose();
    storageController.dispose();
    descriptionController.dispose();
    phoneController.dispose();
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

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _catalogRepository.fetchModels(
        service: 'all',
        query: queryController.text.trim(),
      );
      if (_disposed) return;
      _models = result;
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

  @override
  void dispose() {
    _disposed = true;
    queryController.dispose();
    super.dispose();
  }
}
