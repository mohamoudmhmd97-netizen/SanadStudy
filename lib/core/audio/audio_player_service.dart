// lib/core/audio/audio_player_service.dart
import 'dart:async';
import 'dart:io';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';

class AudioPlayerService extends ChangeNotifier {
  static final AudioPlayerService instance = AudioPlayerService._();
  AudioPlayerService._() {
    _initStreams();
  }

  final AudioPlayer _player = AudioPlayer();
  
  // لإدارة الاشتراكات ومنع تسريب الذاكرة
  StreamSubscription? _posSub;
  StreamSubscription? _durSub;
  StreamSubscription? _stateSub;

  bool _isPlaying = false;
  bool _isLoading = false;
  int _currentAyah = 0;
  int _currentSurah = 0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String _reciterKey = 'ar.alafasy';
  String _reciterName = 'مشاري العفاسي';

  // القائمة المحدثة بالقراء المطلوبين
  static const List<Map<String, String>> reciters = [
    {'key': 'ar.alafasy', 'name': 'مشاري العفاسي'},
    {'key': 'ar.minshawi', 'name': 'محمد صديق المنشاوي'},
    {'key': 'ar.alabbana', 'name': 'محمود علي البنا'},
    {'key': 'ar.husary', 'name': 'محمود خليل الحصري'},
    {'key': 'ar.abdurrahmaansudais', 'name': 'عبدالرحمن السديس'},
  ];

  // Getters
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  int get currentAyah => _currentAyah;
  int get currentSurah => _currentSurah;
  Duration get position => _position;
  Duration get duration => _duration;
  String get reciterName => _reciterName;
  String get reciterKey => _reciterKey;

  // مصفوفة بدايات السور الصحيحة (تراكمية) لـ 114 سورة
  static const List<int> _surahOffsets = [
    0, 7, 293, 493, 669, 789, 954, 1160, 1235, 1364, 1473, 1596, 1707, 1750, 1802, 1901, 2029, 2140, 2250, 2348, 2483, 
    2595, 2673, 2791, 2855, 2932, 3159, 3252, 3340, 3409, 3469, 3503, 3533, 3606, 3660, 3705, 3788, 3970, 4058, 4133, 4218, 
    4272, 4325, 4414, 4473, 4510, 4545, 4583, 4612, 4630, 4675, 4735, 4784, 4846, 4901, 4979, 5075, 5104, 5126, 5150, 5163, 
    5177, 5188, 5199, 5217, 5229, 5241, 5271, 5323, 5375, 5419, 5447, 5475, 5495, 5551, 5591, 5622, 5672, 5712, 5758, 5800, 
    5829, 5848, 5884, 5909, 5931, 5948, 5967, 5993, 6023, 6043, 6058, 6079, 6090, 6098, 6106, 6125, 6130, 6138, 6146, 6157, 
    6168, 6176, 6179, 6188, 6193, 6197, 6204, 6207, 6213, 6216, 6221, 6225, 6230
  ];

  List<Map<String, dynamic>> _currentPlaylist = [];

  void _initStreams() {
    _posSub = _player.positionStream.listen((pos) {
      _position = pos;
      notifyListeners();
    });
    _durSub = _player.durationStream.listen((dur) {
      _duration = dur ?? Duration.zero;
      notifyListeners();
    });
    _stateSub = _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        _playNext();
      }
    });
  }

  int _getGlobalNumber(int surah, int ayah) {
    if (surah < 1 || surah > 114) return 1;
    return _surahOffsets[surah - 1] + ayah;
  }

  String _audioUrl(int globalNum) => 
      'https://cdn.islamic.network/quran/audio/128/$_reciterKey/$globalNum.mp3';

  Future<String> _getAyahPath(int globalNum) async {
    final dir = await getApplicationDocumentsDirectory();
    final folderPath = Directory('${dir.path}/$_reciterKey');
    if (!await folderPath.exists()) {
      await folderPath.create(recursive: true);
    }
    return '${folderPath.path}/$globalNum.mp3';
  }

  // --- تم التعديل هنا: استخدام Named Parameters ---
  Future<bool> isAyahDownloaded({required int surah, required int ayah}) async {
    final globalNum = _getGlobalNumber(surah, ayah);
    final path = await _getAyahPath(globalNum);
    return File(path).exists();
  }

  // --- تم التعديل هنا: استخدام Named Parameters ---
  Future<void> downloadAyah({
    required int surah,
    required int ayah,
    Function(double)? onProgress,
  }) async {
    final globalNum = _getGlobalNumber(surah, ayah);
    final path = await _getAyahPath(globalNum);
    final url = _audioUrl(globalNum);

    try {
      final dio = Dio();
      await dio.download(
        url,
        path,
        onReceiveProgress: (count, total) {
          if (total != -1 && onProgress != null) {
            onProgress(count / total);
          }
        },
        options: Options(headers: {
          'User-Agent': 'Mozilla/5.0',
          'Referer': 'https://islamic.network/',
        }),
      );
      notifyListeners();
    } catch (e) {
      debugPrint("خطأ في التحميل: $e");
      rethrow;
    }
  }

  Future<void> playAyah({
    required int surah, 
    required int ayah, 
    required List<Map<String, dynamic>> allAyahs
  }) async {
    _currentSurah = surah;
    _currentAyah = ayah;
    _currentPlaylist = allAyahs;
    _isLoading = true;
    _isPlaying = false;
    notifyListeners();

    try {
      await _initSession();
      await _player.stop();
      
      final globalNum = _getGlobalNumber(surah, ayah);
      final path = await _getAyahPath(globalNum);

      if (await File(path).exists()) {
        await _player.setFilePath(path);
      } else {
        final url = _audioUrl(globalNum);
        await _player.setAudioSource(
          AudioSource.uri(
            Uri.parse(url),
            headers: {
              'User-Agent': 'Mozilla/5.0',
              'Referer': 'https://islamic.network/',
            },
          ),
        );
      }

      await _player.play();
      _isPlaying = true;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint("خطأ في تشغيل الصوت: $e");
      _isLoading = false;
      _isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> _playNext() async {
    final nextAyahIndex = _currentPlaylist.indexWhere((a) => a['ayah_number'] == _currentAyah) + 1;
    
    if (nextAyahIndex < _currentPlaylist.length) {
      final nextAyah = _currentPlaylist[nextAyahIndex]['ayah_number'];
      await playAyah(
        surah: _currentSurah, 
        ayah: nextAyah, 
        allAyahs: _currentPlaylist
      );
    } else {
      _isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> playSurah({required int surah, required List<Map<String, dynamic>> allAyahs}) async {
    if (allAyahs.isEmpty) return;
    await playAyah(surah: surah, ayah: allAyahs.first['ayah_number'], allAyahs: allAyahs);
  }

  Future<void> setReciter(String key, String name) async {
    _reciterKey = key;
    _reciterName = name;
    if (_isPlaying) {
      await playAyah(surah: _currentSurah, ayah: _currentAyah, allAyahs: _currentPlaylist);
    }
    notifyListeners();
  }

  Future<void> _initSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playback,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.music, 
        usage: AndroidAudioUsage.media
      ),
      androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
    ));
  }

  Future<void> seekTo(Duration position) async => await _player.seek(position);
  Future<void> pause() async { await _player.pause(); _isPlaying = false; notifyListeners(); }
  Future<void> resume() async { await _player.play(); _isPlaying = true; notifyListeners(); }
  Future<void> stop() async {
    await _player.stop();
    _isPlaying = false;
    _position = Duration.zero;
    notifyListeners();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}