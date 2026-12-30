// lib/features/hadith/data/hadith_model.dart
class Hadith {
  const Hadith({
    required this.id,
    required this.category,
    required this.text,
    required this.narrator,
    required this.source,
    required this.grade,
    required this.actionTip,
    this.isFavorite = false,
  });

  final int id;
  final String category;
  final String text;
  final String narrator;
  final String source;
  final String grade;
  final String actionTip;
  final bool isFavorite;

  factory Hadith.fromJson(Map<String, dynamic> json, {bool isFavorite = false}) {
    return Hadith(
      id: (json['id'] as num).toInt(),
      category: json['category'] as String? ?? 'عام',
      text: json['text'] as String? ?? '',
      narrator: json['narrator'] as String? ?? '',
      source: json['source'] as String? ?? '',
      grade: json['grade'] as String? ?? 'صحيح',
      actionTip: json['action_tip'] as String? ?? '',
      isFavorite: isFavorite,
    );
  }

  Hadith copyWith({bool? isFavorite}) => Hadith(
        id: id,
        category: category,
        text: text,
        narrator: narrator,
        source: source,
        grade: grade,
        actionTip: actionTip,
        isFavorite: isFavorite ?? this.isFavorite,
      );
}

class GoodStory {
  const GoodStory({
    required this.id,
    required this.title,
    required this.tag,
    required this.source,
    required this.summary,
    required this.lesson,
    required this.actionTip,
  });

  final int id;
  final String title;
  final String tag;
  final String source;
  final String summary;
  final String lesson;
  final String actionTip;

  factory GoodStory.fromJson(Map<String, dynamic> json) {
    return GoodStory(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String? ?? '',
      tag: json['tag'] as String? ?? '',
      source: json['source'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      lesson: json['lesson'] as String? ?? '',
      actionTip: json['action_tip'] as String? ?? '',
    );
  }
}
