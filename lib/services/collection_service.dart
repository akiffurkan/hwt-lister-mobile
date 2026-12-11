import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WatchGroup {
  final String id;
  final String name;
  final int colorValue;
  final List<String> watchPaths;

  WatchGroup({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.watchPaths,
  });

  Color get color => Color(colorValue);

  WatchGroup copyWith({
    String? name,
    int? colorValue,
    List<String>? watchPaths,
  }) {
    return WatchGroup(
      id: id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      watchPaths: watchPaths ?? this.watchPaths,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorValue': colorValue,
        'watchPaths': watchPaths,
      };

  factory WatchGroup.fromJson(Map<String, dynamic> json) {
    return WatchGroup(
      id: json['id'] as String,
      name: json['name'] as String,
      colorValue: json['colorValue'] as int,
      watchPaths: List<String>.from(json['watchPaths'] ?? const []),
    );
  }

  static const List<Color> presetColors = [
    Color(0xFFD4AF37), // Altın
    Color(0xFF38BDF8), // Gökyüzü Mavisi
    Color(0xFFA855F7), // Galaksi Moru
    Color(0xFF34D399), // Zümrüt Yeşili
    Color(0xFFFB7185), // Yakut Pembesi
    Color(0xFFF97316), // Turuncu
    Color(0xFF2DD4BF), // Turkuaz
    Color(0xFFEC4899), // Fuşya
    Color(0xFF6366F1), // İndigo
    Color(0xFFEAB308), // Kehribar
  ];
}

class CollectionService extends ChangeNotifier {
  static const String _favKey = 'favorite_watch_paths';
  static const String _groupsKey = 'watch_groups_data';

  final Set<String> _favorites = {};
  final List<WatchGroup> _groups = [];

  Set<String> get favorites => Set.unmodifiable(_favorites);
  List<WatchGroup> get groups => List.unmodifiable(_groups);

  CollectionService() {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favList = prefs.getStringList(_favKey);
      if (favList != null) {
        _favorites
          ..clear()
          ..addAll(favList);
      }

      final groupsRaw = prefs.getString(_groupsKey);
      if (groupsRaw != null && groupsRaw.isNotEmpty) {
        final decoded = jsonDecode(groupsRaw) as List<dynamic>;
        _groups
          ..clear()
          ..addAll(decoded.map((e) => WatchGroup.fromJson(e as Map<String, dynamic>)));
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favKey, _favorites.toList());
    } catch (_) {}
  }

  Future<void> _saveGroups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_groupsKey, jsonEncode(_groups.map((g) => g.toJson()).toList()));
    } catch (_) {}
  }

  bool isFavorite(String filePath) => _favorites.contains(filePath);

  Future<void> toggleFavorite(String filePath) async {
    if (_favorites.contains(filePath)) {
      _favorites.remove(filePath);
    } else {
      _favorites.add(filePath);
    }
    notifyListeners();
    await _saveFavorites();
  }

  Future<WatchGroup> createGroup(String name, Color color, {String? initialWatchPath}) async {
    final trimmed = name.trim();
    final group = WatchGroup(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: trimmed,
      colorValue: color.toARGB32(),
      watchPaths: initialWatchPath != null ? [initialWatchPath] : [],
    );
    _groups.add(group);
    notifyListeners();
    await _saveGroups();
    return group;
  }

  Future<void> deleteGroup(String groupId) async {
    _groups.removeWhere((g) => g.id == groupId);
    notifyListeners();
    await _saveGroups();
  }

  bool isWatchInGroup(String groupId, String filePath) {
    final idx = _groups.indexWhere((g) => g.id == groupId);
    if (idx == -1) return false;
    return _groups[idx].watchPaths.contains(filePath);
  }

  Future<void> toggleWatchInGroup(String groupId, String filePath) async {
    final idx = _groups.indexWhere((g) => g.id == groupId);
    if (idx == -1) return;
    final current = List<String>.from(_groups[idx].watchPaths);
    if (current.contains(filePath)) {
      current.remove(filePath);
    } else {
      current.add(filePath);
    }
    _groups[idx] = _groups[idx].copyWith(watchPaths: current);
    notifyListeners();
    await _saveGroups();
  }

  List<WatchGroup> getGroupsForWatch(String filePath) {
    return _groups.where((g) => g.watchPaths.contains(filePath)).toList();
  }

  Color? getPrimaryGroupColor(String filePath) {
    for (final g in _groups) {
      if (g.watchPaths.contains(filePath)) {
        return g.color;
      }
    }
    return null;
  }

  Future<void> removeWatchFromAll(String filePath) async {
    bool changed = _favorites.remove(filePath);
    for (int i = 0; i < _groups.length; i++) {
      if (_groups[i].watchPaths.contains(filePath)) {
        final updated = List<String>.from(_groups[i].watchPaths)..remove(filePath);
        _groups[i] = _groups[i].copyWith(watchPaths: updated);
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
      await _saveFavorites();
      await _saveGroups();
    }
  }
}
