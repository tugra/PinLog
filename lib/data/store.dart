import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum RevisionKind { created, edited }

class LocationRevision {
  const LocationRevision({
    required this.timestamp,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    required this.kind,
  });

  final DateTime timestamp;
  final String name;
  final String description;
  final String categoryId;
  final String categoryName;
  final RevisionKind kind;

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'name': name,
    'description': description,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'kind': kind.name,
  };

  factory LocationRevision.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String?;
    return LocationRevision(
      timestamp: DateTime.parse(json['timestamp'] as String),
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      categoryId:
          (json['categoryId'] as String?) ?? LocationStore.generalCategoryId,
      categoryName: (json['categoryName'] as String?) ?? 'General',
      kind: kindName == RevisionKind.edited.name
          ? RevisionKind.edited
          : RevisionKind.created,
    );
  }
}

class SavedLocation {
  const SavedLocation({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.createdAt,
    required this.updatedAt,
    required this.revisions,
  });

  final String id;
  final String name;
  final String description;
  final String categoryId;
  final double latitude;
  final double longitude;
  final double accuracy;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<LocationRevision> revisions;

  SavedLocation copyWith({
    String? name,
    String? description,
    String? categoryId,
    DateTime? updatedAt,
    List<LocationRevision>? revisions,
  }) => SavedLocation(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    categoryId: categoryId ?? this.categoryId,
    latitude: latitude,
    longitude: longitude,
    accuracy: accuracy,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revisions: revisions ?? this.revisions,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'categoryId': categoryId,
    'latitude': latitude,
    'longitude': longitude,
    'accuracy': accuracy,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    'revisions': revisions.map((revision) => revision.toJson()).toList(),
  };

  factory SavedLocation.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.parse(json['createdAt'] as String);
    final name = (json['name'] as String?) ?? '';
    final description = (json['description'] as String?) ?? '';
    final categoryId =
        (json['categoryId'] as String?) ?? LocationStore.generalCategoryId;
    final rawRevisions = json['revisions'];
    final revisions = rawRevisions is List
        ? rawRevisions
              .whereType<Map>()
              .map(
                (entry) =>
                    LocationRevision.fromJson(Map<String, dynamic>.from(entry)),
              )
              .toList()
        : <LocationRevision>[];

    if (revisions.isEmpty) {
      revisions.add(
        LocationRevision(
          timestamp: createdAt,
          name: name,
          description: description,
          categoryId: categoryId,
          categoryName: 'General',
          kind: RevisionKind.created,
        ),
      );
    }

    final updatedRaw = json['updatedAt'] as String?;
    return SavedLocation(
      id: json['id'] as String,
      name: name,
      description: description,
      categoryId: categoryId,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      accuracy: (json['accuracy'] as num).toDouble(),
      createdAt: createdAt,
      updatedAt: updatedRaw == null ? null : DateTime.parse(updatedRaw),
      revisions: revisions,
    );
  }
}

class LocationCategory {
  const LocationCategory({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  final String id;
  final String name;
  final DateTime createdAt;

  LocationCategory copyWith({String? name}) =>
      LocationCategory(id: id, name: name ?? this.name, createdAt: createdAt);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory LocationCategory.fromJson(Map<String, dynamic> json) =>
      LocationCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class CategoryCreateResult {
  const CategoryCreateResult({this.category, this.errorKey});
  final LocationCategory? category;
  final String? errorKey;
}

class LocationStore extends ChangeNotifier {
  static const generalCategoryId = 'general';
  static const _locationsKey = 'pinlog_locations_v2';
  static const _legacyLocationsKey = 'saved_locations_v1';
  static const _categoriesKey = 'pinlog_categories_v2';
  static const _lastCategoryKey = 'pinlog_last_category_v2';

  final List<SavedLocation> _items = [];
  final List<LocationCategory> _categories = [];
  String _lastCategoryId = generalCategoryId;

  List<SavedLocation> get items => List.unmodifiable(_items);
  List<LocationCategory> get categories => List.unmodifiable(_categories);
  String get lastCategoryId =>
      hasCategory(_lastCategoryId) ? _lastCategoryId : generalCategoryId;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawCategories =
          prefs.getStringList(_categoriesKey) ?? const <String>[];
      _categories
        ..clear()
        ..addAll(
          rawCategories.map(
            (entry) => LocationCategory.fromJson(
              jsonDecode(entry) as Map<String, dynamic>,
            ),
          ),
        );
      _ensureGeneralCategory();

      var rawLocations = prefs.getStringList(_locationsKey) ?? const <String>[];
      var migratedLegacy = false;
      if (rawLocations.isEmpty) {
        final legacy =
            prefs.getStringList(_legacyLocationsKey) ?? const <String>[];
        if (legacy.isNotEmpty) {
          rawLocations = legacy;
          migratedLegacy = true;
        }
      }

      _items
        ..clear()
        ..addAll(
          rawLocations.map(
            (entry) => SavedLocation.fromJson(
              jsonDecode(entry) as Map<String, dynamic>,
            ),
          ),
        );
      for (var i = 0; i < _items.length; i++) {
        final item = _items[i];
        if (!hasCategory(item.categoryId)) {
          _items[i] = item.copyWith(categoryId: generalCategoryId);
        }
      }
      _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _lastCategoryId = prefs.getString(_lastCategoryKey) ?? generalCategoryId;
      if (!hasCategory(_lastCategoryId)) _lastCategoryId = generalCategoryId;

      if (migratedLegacy) {
        await _persistAll();
      } else {
        await _persistCategories();
      }
    } catch (error, stackTrace) {
      debugPrint('Location storage bootstrap fallback: $error');
      debugPrintStack(stackTrace: stackTrace);
      _items.clear();
      _categories.clear();
      _lastCategoryId = generalCategoryId;
      _ensureGeneralCategory();
    }
  }

  void _ensureGeneralCategory() {
    final index = _categories.indexWhere(
      (category) => category.id == generalCategoryId,
    );
    if (index >= 0) {
      if (_categories[index].name == 'Genel') {
        _categories[index] = _categories[index].copyWith(name: 'General');
      }
      return;
    }
    _categories.insert(
      0,
      LocationCategory(
        id: generalCategoryId,
        name: 'General',
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
  }

  bool hasCategory(String id) =>
      _categories.any((category) => category.id == id);

  String rawCategoryName(String id) {
    for (final category in _categories) {
      if (category.id == id) return category.name;
    }
    return 'General';
  }

  SavedLocation? locationById(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  int countForCategory(String categoryId) =>
      _items.where((item) => item.categoryId == categoryId).length;

  Future<CategoryCreateResult> addCategory(String name) async {
    final clean = name.trim();
    if (clean.isEmpty)
      return const CategoryCreateResult(errorKey: 'categoryRequired');
    if (_categories.any(
      (category) => category.name.toLowerCase() == clean.toLowerCase(),
    )) {
      return const CategoryCreateResult(errorKey: 'categoryExists');
    }
    final category = LocationCategory(
      id: 'cat_${DateTime.now().microsecondsSinceEpoch}',
      name: clean,
      createdAt: DateTime.now(),
    );
    _categories.add(category);
    _lastCategoryId = category.id;
    await _persistCategories();
    await _persistLastCategory();
    notifyListeners();
    return CategoryCreateResult(category: category);
  }

  Future<String?> renameCategory(String id, String name) async {
    if (id == generalCategoryId) return 'categoryExists';
    final clean = name.trim();
    if (clean.isEmpty) return 'categoryRequired';
    if (_categories.any(
      (category) =>
          category.id != id &&
          category.name.toLowerCase() == clean.toLowerCase(),
    )) {
      return 'categoryExists';
    }
    final index = _categories.indexWhere((category) => category.id == id);
    if (index < 0) return 'categoryRequired';
    _categories[index] = _categories[index].copyWith(name: clean);
    await _persistCategories();
    notifyListeners();
    return null;
  }

  Future<void> deleteCategory(String id) async {
    if (id == generalCategoryId) return;
    if (!_categories.any((category) => category.id == id)) return;
    final now = DateTime.now();
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item.categoryId != id) continue;
      final revisions = List<LocationRevision>.from(item.revisions)
        ..add(
          LocationRevision(
            timestamp: now,
            name: item.name,
            description: item.description,
            categoryId: generalCategoryId,
            categoryName: 'General',
            kind: RevisionKind.edited,
          ),
        );
      _items[i] = item.copyWith(
        categoryId: generalCategoryId,
        updatedAt: now,
        revisions: revisions,
      );
    }
    _categories.removeWhere((category) => category.id == id);
    if (_lastCategoryId == id) _lastCategoryId = generalCategoryId;
    await _persistAll();
    notifyListeners();
  }

  Future<void> addLocation({
    required String name,
    required String description,
    required String categoryId,
    required double latitude,
    required double longitude,
    required double accuracy,
  }) async {
    final now = DateTime.now();
    final safeCategoryId = hasCategory(categoryId)
        ? categoryId
        : generalCategoryId;
    final item = SavedLocation(
      id: now.microsecondsSinceEpoch.toString(),
      name: name,
      description: description,
      categoryId: safeCategoryId,
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      createdAt: now,
      updatedAt: null,
      revisions: [
        LocationRevision(
          timestamp: now,
          name: name,
          description: description,
          categoryId: safeCategoryId,
          categoryName: rawCategoryName(safeCategoryId),
          kind: RevisionKind.created,
        ),
      ],
    );
    _items.insert(0, item);
    _lastCategoryId = safeCategoryId;
    await _persistLocations();
    await _persistLastCategory();
    notifyListeners();
  }

  Future<bool> updateLocation(
    String id, {
    required String name,
    required String description,
    required String categoryId,
  }) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return false;
    final current = _items[index];
    final safeCategoryId = hasCategory(categoryId)
        ? categoryId
        : generalCategoryId;
    if (current.name == name &&
        current.description == description &&
        current.categoryId == safeCategoryId)
      return false;

    final now = DateTime.now();
    final revisions = List<LocationRevision>.from(current.revisions)
      ..add(
        LocationRevision(
          timestamp: now,
          name: name,
          description: description,
          categoryId: safeCategoryId,
          categoryName: rawCategoryName(safeCategoryId),
          kind: RevisionKind.edited,
        ),
      );
    _items[index] = current.copyWith(
      name: name,
      description: description,
      categoryId: safeCategoryId,
      updatedAt: now,
      revisions: revisions,
    );
    _lastCategoryId = safeCategoryId;
    await _persistLocations();
    await _persistLastCategory();
    notifyListeners();
    return true;
  }

  Future<void> removeLocation(String id) async {
    _items.removeWhere((item) => item.id == id);
    await _persistLocations();
    notifyListeners();
  }

  Future<void> _persistAll() async {
    await _persistLocations();
    await _persistCategories();
    await _persistLastCategory();
  }

  Future<void> _persistLocations() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _locationsKey,
      _items.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }

  Future<void> _persistCategories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _categoriesKey,
      _categories.map((category) => jsonEncode(category.toJson())).toList(),
    );
  }

  Future<void> _persistLastCategory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastCategoryKey, _lastCategoryId);
  }
}
