import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/audio_settings.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/domain/puzzle.dart';
import 'package:forest_sokoban/viewmodels/audio_view_model.dart';
import 'package:forest_sokoban/viewmodels/campaign_view_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support.dart';

class RecordingPlayer implements AndroidAudio {
  final mixes = <AudioMix>[];
  final events = <String>[];
  final taps = <double>[];
  @override
  Future<void> uiTap(double volume) async {
    taps.add(volume);
    events.add('tap');
  }

  @override
  Future<void> mix(AudioMix mix) async => mixes.add(mix);
  @override
  Future<void> play(String name) async => events.add(name);
}

void main() {
  late SqliteCampaignRepository db;
  late RecordingPlayer player;
  late AudioViewModel audio;
  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await SqliteCampaignRepository.open(path: inMemoryDatabasePath);
    player = RecordingPlayer();
    audio = AudioViewModel(AudioSettingsStore(db.database), player);
  });
  tearDown(() => db.close());

  test(
    'independent preferences survive reopening, mute and lifecycle transitions',
    () async {
      addTearDown(audio.dispose);
      await db.database.insert('metadata', {
        'key': 'sound_enabled',
        'value': 'false',
      });
      await audio.initialize();
      expect(player.mixes.single, (chapter: 1, music: 0.7, effects: 0.0));
      await Future.wait([
        audio.update(music: false),
        audio.update(effects: true, effectsVolume: .35),
      ]);
      expect((await audio.store.load()), (
        music: false,
        effects: true,
        musicVolume: .7,
        effectsVolume: .35,
      ));
      audio.scene(2);
      audio.scene(2);
      expect(player.mixes.where((m) => m.chapter == 2).length, 1);
      audio.scene(0);
      audio.effect('tap');
      expect(player.events, isEmpty);
      audio.scene(2);
      audio.effect('tap');
      expect(player.events, ['tap']);
    },
  );

  test('only acknowledged moves play the matching effects', () async {
    final repo = MemoryRepository();
    final game = CampaignViewModel(repo, audio: audio, automaticTimer: false);
    addTearDown(game.dispose);
    await game.initialize();
    await game.start(game.levels.first);
    await game.move(Direction.up);
    await game.move(Direction.up);
    await game.undo();
    await game.move(Direction.right);
    repo.failWrites = true;
    await game.move(Direction.right);
    expect(player.events, ['walk', 'blocked', 'undo', 'push1']);
    repo.failWrites = false;
    await game.retrySave();
    game.resume();
    await game.move(Direction.right);
    expect(player.events.last, 'win');
  });
  test(
    'UI clicks work during pause and respect SFX mute volume and foreground',
    () async {
      addTearDown(audio.dispose);
      await audio.initialize();
      audio.scene(0);
      audio.uiTap();
      expect(player.taps, [1.0]);
      audio.foreground = false;
      audio.uiTap();
      expect(player.taps, [1.0]);
      audio.foreground = true;
      await audio.update(effects: false);
      audio.uiTap();
      expect(player.taps, [1.0]);
      await audio.update(effects: true, effectsVolume: .4, music: false);
      audio.uiTap();
      expect(player.taps, [1.0, .4]);
    },
  );
}
