import 'package:flutter/material.dart';
import 'package:sakina_app/core/audio/audio_player_service.dart';

class AudioControlButton extends StatefulWidget {
  final int surahNumber;
  final List<Map<String, dynamic>> allAyahs;

  const AudioControlButton({
    super.key,
    required this.surahNumber,
    required this.allAyahs,
  });

  @override
  State<AudioControlButton> createState() => _AudioControlButtonState();
}

class _AudioControlButtonState extends State<AudioControlButton> {
  final _audioService = AudioPlayerService.instance;

  bool _isDownloaded = false;
  bool _isDownloading = false;
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _checkStatus();
    _audioService.addListener(_handleServiceChange);
  }

  @override
  void dispose() {
    _audioService.removeListener(_handleServiceChange);
    super.dispose();
  }

  void _handleServiceChange() {
    if (mounted) setState(() {});
  }

  Future<void> _checkStatus() async {
    if (widget.allAyahs.isEmpty) return;
    final firstAyah = widget.allAyahs.first['ayah_number'] as int;

    // تم التوحيد: استخدام المعاملات المسماة (named parameters)
    final status = await _audioService.isAyahDownloaded(
      surah: widget.surahNumber,
      ayah: firstAyah,
    );

    if (mounted) {
      setState(() => _isDownloaded = status);
    }
  }

  Future<void> _handlePress() async {
    if (widget.allAyahs.isEmpty) return;
    final firstAyah = widget.allAyahs.first['ayah_number'] as int;

    // 1. حالة التحميل
    if (!_isDownloaded) {
      setState(() => _isDownloading = true);

      // تم التوحيد: استخدام المعاملات المسماة (named parameters)
      await _audioService.downloadAyah(
        surah: widget.surahNumber,
        ayah: firstAyah,
        onProgress: (p) => setState(() => _progress = p),
      );

      if (mounted) {
        setState(() {
          _isDownloading = false;
          _isDownloaded = true;
        });
      }
      return;
    }

    // 2. حالة التشغيل (إذا كان محمل)
    final isPlayingThisSurah = _audioService.isPlaying &&
        _audioService.currentSurah == widget.surahNumber;

    if (isPlayingThisSurah) {
      await _audioService.pause();
    } else {
      await _audioService.playSurah(
        surah: widget.surahNumber,
        allAyahs: widget.allAyahs,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPlayingThisSurah = _audioService.isPlaying &&
        _audioService.currentSurah == widget.surahNumber;

    return GestureDetector(
      onTap: _isDownloading ? null : _handlePress,
      child: SizedBox(
        width: 45,
        height: 45,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (_isDownloading)
              CircularProgressIndicator(
                value: _progress > 0 ? _progress : null,
                strokeWidth: 3,
                color: Colors.green,
              ),
            Icon(
              _isDownloading
                  ? Icons.downloading
                  : (isPlayingThisSurah
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_fill),
              size: 40,
              color: _isDownloading ? Colors.grey : Colors.green,
            ),
          ],
        ),
      ),
    );
  }
}