// lib/features/quran/presentation/widgets/audio_player_sheet.dart
import 'package:flutter/material.dart';
import 'package:sakina_app/core/audio/audio_player_service.dart';

class AudioPlayerSheet extends StatefulWidget {
  final int surahNumber;
  final String surahName;
  final List<Map<String, dynamic>> ayahs;

  const AudioPlayerSheet({
    super.key,
    required this.surahNumber,
    required this.surahName,
    required this.ayahs,
  });

  @override
  State<AudioPlayerSheet> createState() => _AudioPlayerSheetState();
}

class _AudioPlayerSheetState extends State<AudioPlayerSheet> {
  final _svc = AudioPlayerService.instance;

  static const _emerald      = Color(0xFF1D9E75);
  static const _emeraldDark  = Color(0xFF0F6E56);
  static const _emeraldLight = Color(0xFFE1F5EE);
  static const _bg           = Color(0xFFFAFAF8);
  static const _divider      = Color(0xFFEEEEEE);
  static const _textPrimary  = Color(0xFF1A1A1A);
  static const _textMuted    = Color(0xFF6B6B6B);

  @override
  void initState() {
    super.initState();
    _svc.addListener(_refresh);
    if (!_svc.isPlaying || _svc.currentSurah != widget.surahNumber) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _svc.playSurah(surah: widget.surahNumber, allAyahs: widget.ayahs);
      });
    }
  }

  @override
  void dispose() {
    _svc.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() { if (mounted) setState(() {}); }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get _currentAyahLabel {
    if (_svc.currentAyah == 0) return '—';
    return 'الآية ${_svc.currentAyah} / ${widget.ayahs.length}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: _divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Header: سورة + قارئ
          Row(
            children: [
              Container(
                width: 48, height: 48,
                decoration: const BoxDecoration(
                  color: _emeraldLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.graphic_eq_rounded,
                    color: _emeraldDark, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'سورة ${widget.surahName}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    Text(
                      _svc.reciterName,
                      style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: _textMuted),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: _showReciterPicker,
                icon: const Icon(Icons.swap_horiz_rounded,
                    size: 18, color: _emerald),
                label: const Text('القارئ',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: _emerald)),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // نص الآية الحالية
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _divider),
            ),
            child: Text(
              _svc.currentAyah > 0
                  ? _ayahText(_svc.currentAyah)
                  : 'اضغط تشغيل لبدء الاستماع',
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 16,
                height: 1.8,
                color: _textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              _currentAyahLabel,
              style: const TextStyle(
                  fontFamily: 'Cairo', fontSize: 12, color: _textMuted),
            ),
          ),
          const SizedBox(height: 16),

          // شريط التقدم
          Column(
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: _emerald,
                  inactiveTrackColor: _emeraldLight,
                  thumbColor: _emeraldDark,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 6),
                  trackHeight: 3,
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 14),
                ),
                child: Slider(
                  value: _svc.duration.inSeconds > 0
                      ? _svc.position.inSeconds
                          .clamp(0, _svc.duration.inSeconds)
                          .toDouble()
                      : 0,
                  max: _svc.duration.inSeconds > 0
                      ? _svc.duration.inSeconds.toDouble()
                      : 1,
                  onChanged: (v) =>
                      _svc.seekTo(Duration(seconds: v.toInt())),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(_svc.duration),
                        style: const TextStyle(
                            fontSize: 12,
                            color: _textMuted,
                            fontFamily: 'Cairo')),
                    Text(_fmt(_svc.position),
                        style: const TextStyle(
                            fontSize: 12,
                            color: _textMuted,
                            fontFamily: 'Cairo')),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // أزرار التحكم
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _controlBtn(
                icon: Icons.skip_previous_rounded,
                size: 32,
                onTap: () => _skipAyah(-1),
              ),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: _togglePlay,
                child: Container(
                  width: 64, height: 64,
                  decoration: const BoxDecoration(
                      color: _emerald, shape: BoxShape.circle),
                  child: _svc.isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(18),
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white),
                        )
                      : Icon(
                          _svc.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 36,
                        ),
                ),
              ),
              const SizedBox(width: 16),
              _controlBtn(
                icon: Icons.skip_next_rounded,
                size: 32,
                onTap: () => _skipAyah(1),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // تشغيل السورة كاملة
          GestureDetector(
            onTap: () => _svc.playSurah(
              surah: widget.surahNumber,
              allAyahs: widget.ayahs,
            ),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              decoration: BoxDecoration(
                border: Border.all(color: _emerald, width: 0.8),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'تشغيل السورة كاملة',
                style: TextStyle(
                    fontFamily: 'Cairo', fontSize: 13, color: _emerald),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _controlBtn({
    required IconData icon,
    required double size,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48, height: 48,
        decoration: const BoxDecoration(
            color: _emeraldLight, shape: BoxShape.circle),
        child: Icon(icon, color: _emeraldDark, size: size),
      ),
    );
  }

  void _togglePlay() {
    if (_svc.currentSurah == widget.surahNumber && _svc.currentAyah > 0) {
      _svc.isPlaying ? _svc.pause() : _svc.resume();
    } else {
      _svc.playSurah(surah: widget.surahNumber, allAyahs: widget.ayahs);
    }
  }

  void _skipAyah(int delta) {
    final next   = _svc.currentAyah + delta;
    final exists = widget.ayahs.any((a) => a['ayah_number'] == next);
    if (!exists) return;
    _svc.playAyah(
      surah:    widget.surahNumber,
      ayah:     next,
      allAyahs: widget.ayahs,
    );
  }

  String _ayahText(int num) {
    final ayah = widget.ayahs.firstWhere(
      (a) => a['ayah_number'] == num,
      orElse: () => {'text': ''},
    );
    return ayah['text'] as String? ?? '';
  }

  void _showReciterPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          const Text('اختر القارئ',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...AudioPlayerService.reciters.map((r) {
            // ✅ مقارنة صحيحة بالـ key وليس الاسم
            final isSelected = r['key'] == _svc.reciterKey;
            return ListTile(
              title: Text(
                r['name']!,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    color: isSelected ? _emerald : _textPrimary),
              ),
              trailing: isSelected
                  ? const Icon(Icons.check_circle_rounded, color: _emerald)
                  : null,
              onTap: () {
                _svc.setReciter(r['key']!, r['name']!);
                Navigator.pop(context);
              },
            );
          }),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}