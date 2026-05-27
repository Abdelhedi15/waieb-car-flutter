import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService extends ChangeNotifier {
  Set<int> _ids = {};

  Set<int> get ids => Set.unmodifiable(_ids);

  FavoritesService() {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('favorites');
      if (raw != null) {
        final list = List<int>.from(jsonDecode(raw));
        _ids = Set<int>.from(list);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('favorites', jsonEncode(_ids.toList()));
    } catch (_) {}
  }

  bool isFavorite(int id) => _ids.contains(id);

  void toggle(int id) {
    if (_ids.contains(id)) {
      _ids.remove(id);
    } else {
      _ids.add(id);
    }
    _save();
    notifyListeners();
  }

  void clear() {
    _ids.clear();
    _save();
    notifyListeners();
  }
}
