class QuranAyah {
  final int id;
  final int surahNumber;
  final int ayahNumber;
  final String text;
  final String translation;

  QuranAyah({
    required this.id,
    required this.surahNumber,
    required this.ayahNumber,
    required this.text,
    required this.translation,
  });

  // تحويل البيانات من Map (القادمة من SQLite) إلى كائن (Object)
  factory QuranAyah.fromMap(Map<String, dynamic> map) {
    return QuranAyah(
      id: map['id'],
      surahNumber: map['surah_number'],
      ayahNumber: map['ayah_number'],
      text: map['text'],
      translation: map['translation'],
    );
  }

  // تحويل الكائن إلى Map لتخزينه في قاعدة البيانات
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'surah_number': surahNumber,
      'ayah_number': ayahNumber,
      'text': text,
      'translation': translation,
    };
  }
}