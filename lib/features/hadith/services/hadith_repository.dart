// lib/features/hadith/services/hadith_repository.dart
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sakina_app/features/hadith/data/hadith_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HadithRepository {
  HadithRepository._();
  static final HadithRepository instance = HadithRepository._();

  static const _favoritesKey = 'favorite_hadith_ids';
  static const _hadithsAsset = 'assets/data/hadiths.json';
  static const _storiesAsset = 'assets/data/stories.json';

  List<Hadith>? _cachedHadiths;
  List<GoodStory>? _cachedStories;

  Future<List<Hadith>> getAllHadiths() async {
    final prefs = await SharedPreferences.getInstance();
    final favs = prefs.getStringList(_favoritesKey)?.toSet() ?? <String>{};

    if (_cachedHadiths == null) {
      final raw = await rootBundle.loadString(_hadithsAsset);
      final list = jsonDecode(raw) as List<dynamic>;
      _cachedHadiths = list
          .map((e) => Hadith.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return _cachedHadiths!
        .map((h) => h.copyWith(isFavorite: favs.contains(h.id.toString())))
        .toList();
  }

  Future<List<GoodStory>> getAllStories() async {
    if (_cachedStories != null) return _cachedStories!;
    final raw = await rootBundle.loadString(_storiesAsset);
    final list = jsonDecode(raw) as List<dynamic>;
    _cachedStories = list
        .map((e) => GoodStory.fromJson(e as Map<String, dynamic>))
        .toList();
    return _cachedStories!;
  }

  Future<Set<String>> toggleFavorite(int hadithId) async {
    final prefs = await SharedPreferences.getInstance();
    final favs = (prefs.getStringList(_favoritesKey) ?? <String>[]).toSet();
    final key = hadithId.toString();
    if (!favs.add(key)) {
      favs.remove(key);
    }
    await prefs.setStringList(_favoritesKey, favs.toList());
    return favs;
  }

  /// حديث اليوم يتغير تلقائياً حسب يوم السنة (Local-First بدون نت).
  Hadith? pickHadithOfTheDay(List<Hadith> hadiths, {DateTime? now}) {
    if (hadiths.isEmpty) return null;
    final date = now ?? DateTime.now();
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays;
    return hadiths[dayOfYear % hadiths.length];
  }

  List<String> categoriesFrom(List<Hadith> hadiths) {
    return {'الكل', ...hadiths.map((h) => h.category)}.toList();
  }
}
