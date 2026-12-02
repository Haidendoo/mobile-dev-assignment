import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/audio_settings.dart';

class AudioViewModel extends ChangeNotifier {
  AudioViewModel(this.store, this.player);
  final AudioSettingsStore store;
  final AndroidAudio player;
  AudioSettings settings = defaultAudio;
  bool ready = false;
  bool foreground = true;
  String? error;
  Future<void> _pending = Future.value();
  bool _disposed = false;
  int _chapter = 1;
  AudioMix? _last;

  Future<void> initialize() async {
    try {
      settings = await store.load();
    } catch (_) {
      error = 'Audio preferences could not be loaded.';
    }
    if (_disposed) return;
    ready = true;
    _apply();
    notifyListeners();
  }

  void scene(int chapter) {
    _chapter = chapter;
    _apply();
  }

  void _apply() {
    if (!ready || _disposed) return;
    final mix = (
      chapter: _chapter,
      music: settings.music ? settings.musicVolume : 0.0,
      effects: settings.effects ? settings.effectsVolume : 0.0,
    );
    if (mix == _last) return;
    _last = mix;
    unawaited(player.mix(mix));
  }

  void uiTap() {
    if (ready &&
        !_disposed &&
        foreground &&
        settings.effects &&
        settings.effectsVolume > 0) {
      unawaited(player.uiTap(settings.effectsVolume));
    }
  }

  void effect(String name) {
    if (ready &&
        !_disposed &&
        _chapter != 0 &&
        settings.effects &&
        settings.effectsVolume > 0) {
      unawaited(player.play(name));
    }
  }

  Future<void> update({
    bool? music,
    bool? effects,
    double? musicVolume,
    double? effectsVolume,
  }) {
    return _pending = _pending.then((_) async {
      if (_disposed || !ready) return;
      final next = (
        music: music ?? settings.music,
        effects: effects ?? settings.effects,
        musicVolume: (musicVolume ?? settings.musicVolume)
            .clamp(0.0, 1.0)
            .toDouble(),
        effectsVolume: (effectsVolume ?? settings.effectsVolume)
            .clamp(0.0, 1.0)
            .toDouble(),
      );
      try {
        await store.save(next);
        if (_disposed) return;
        settings = next;
        error = null;
        _apply();
      } catch (_) {
        error = 'Audio preferences could not be saved. Try again.';
      } finally {
        if (!_disposed) notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    scene(0);
    _disposed = true;
    super.dispose();
  }
}
