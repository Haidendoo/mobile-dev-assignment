import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

typedef AudioMix = ({int chapter, double music, double effects});
typedef AudioSettings = ({
  bool music,
  bool effects,
  double musicVolume,
  double effectsVolume,
});

const defaultAudio = (
  music: true,
  effects: true,
  musicVolume: 0.7,
  effectsVolume: 1.0,
);

class AudioSettingsStore {
  AudioSettingsStore(this.db);
  final Database db;

  Future<AudioSettings> load() async {
    final rows = await db.query(
      'metadata',
      where: 'key IN (?, ?)',
      whereArgs: ['audio.v1', 'sound_enabled'],
    );
    final values = {for (final row in rows) row['key']: row['value']};
    final raw = values['audio.v1'];
    if (raw == null) {
      final legacy = values['sound_enabled'];
      return (
        music: true,
        effects: !['false', '0'].contains(legacy?.toString()),
        musicVolume: 0.7,
        effectsVolume: 1.0,
      );
    }
    final data = jsonDecode(raw as String) as Map;
    double volume(String key, double fallback) =>
        data[key] is num ? (data[key] as num).clamp(0, 1).toDouble() : fallback;
    return (
      music: data['music'] != false,
      effects: data['effects'] != false,
      musicVolume: volume('musicVolume', 0.7),
      effectsVolume: volume('effectsVolume', 1),
    );
  }

  Future<void> save(AudioSettings value) async {
    await db.insert('metadata', {
      'key': 'audio.v1',
      'value': jsonEncode({
        'music': value.music,
        'effects': value.effects,
        'musicVolume': value.musicVolume,
        'effectsVolume': value.effectsVolume,
      }),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

class AndroidAudio {
  static const _channel = MethodChannel('forest/audio');

  Future<void> mix(AudioMix mix) => _send('mix', {
    'chapter': mix.chapter,
    'music': mix.music,
    'effects': mix.effects,
  });
  Future<void> uiTap(double volume) => _send('uiTap', volume);

  Future<void> play(String name) => _send('effect', name);

  Future<void> _send(String method, Object arguments) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on PlatformException {
      // Audio hardware availability must not interrupt a puzzle.
    } on MissingPluginException {
      // Widget tests and non-Android hosts have no Android audio engine.
    }
  }
}
