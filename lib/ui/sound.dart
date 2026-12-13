import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/prefs.dart';

enum Sfx { correct, wrong, tap, win, star, pop, flip, applause }

/// Müzik, efektler ve İngilizce seslendirme.
class Sound {
  Sound._();
  static final Sound I = Sound._();

  final AudioPlayer _music = AudioPlayer(playerId: 'music');
  final List<AudioPlayer> _fx = List.generate(4, (i) => AudioPlayer(playerId: 'fx$i'));
  int _next = 0;
  String? _track;
  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;
  final double _musicVol = 0.35;

  Future<void> init() async {
    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      for (final p in _fx) {
        await p.setReleaseMode(ReleaseMode.stop);
      }
    } catch (_) {}
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(Prefs.I.speechRate);
      await _tts.setPitch(1.08);
      await _tts.awaitSpeakCompletion(true);
      _ttsReady = true;
    } catch (_) {}
  }

  /// 'menu' | 'game' | 'test' | null
  Future<void> music(String? track) async {
    if (!Prefs.I.music || track == null) {
      _track = null;
      try {
        await _music.stop();
      } catch (_) {}
      return;
    }
    if (_track == track) return;
    _track = track;
    try {
      await _music.stop();
      await _music.setVolume(_musicVol);
      await _music.play(AssetSource('audio/music_$track.mp3'));
    } catch (_) {
      _track = null;
    }
  }

  Future<void> refreshMusic(String? track) async {
    final t = track ?? _track;
    _track = null;
    await music(t);
  }

  Future<void> sfx(Sfx s) async {
    if (!Prefs.I.sound) return;
    final p = _fx[_next];
    _next = (_next + 1) % _fx.length;
    try {
      await p.stop();
      await p.setVolume(s == Sfx.tap ? 0.5 : 0.9);
      await p.play(AssetSource('audio/sfx_${s.name}.mp3'));
    } catch (_) {}
  }

  Future<void> say(String text) async {
    if (!_ttsReady || text.trim().isEmpty) return;
    try {
      await _music.setVolume(_musicVol * 0.3);
      await _tts.setSpeechRate(Prefs.I.speechRate);
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
    } finally {
      try {
        await _music.setVolume(_musicVol);
      } catch (_) {}
    }
  }
}
