class AudioUrlHelper {
  static String onlineAudioUrl({required String reciterKey, required int surahNumber}) {
    final formattedNumber = surahNumber.toString().padLeft(3, '0');
    return 'https://cdn.islamic.network/quran/audio/128/$reciterKey/$formattedNumber.mp3';
  }
}
