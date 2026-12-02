import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/data/story_repository.dart';
import 'package:forest_sokoban/domain/story.dart';
import 'package:forest_sokoban/domain/puzzle.dart';
import 'package:forest_sokoban/viewmodels/campaign_view_model.dart';
import 'package:forest_sokoban/viewmodels/story_view_model.dart';
import 'package:forest_sokoban/ui/campaign_app.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

class FailingStoryRepository extends StoryRepository {
  FailingStoryRepository(super.db);
  bool fail = false;
  Completer<void>? gate;
  @override
  Future<void> save(Set<String> handled, StoryCursor? cursor) async {
    await gate?.future;
    if (fail) throw StateError('injected write failure');
    await super.save(handled, cursor);
  }
}

class MemoryStoryRepository extends StoryRepository {
  MemoryStoryRepository(super.db, this.content);
  final List<StoryScene> content;
  Set<String> handled = {};
  StoryCursor? cursor;
  @override
  Future<List<StoryScene>> scenes() async => content;
  @override
  Future<({Set<String> handled, StoryCursor? cursor})> load() async =>
      (handled: handled, cursor: cursor);
  @override
  Future<void> save(Set<String> seen, StoryCursor? active) async {
    handled = Set.of(seen);
    cursor = active;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SqliteCampaignRepository db;
  late FailingStoryRepository repository;
  late StoryViewModel stories;
  final levels = testLevels();
  CampaignViewModel? campaign;
  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await SqliteCampaignRepository.open(path: inMemoryDatabasePath);
    repository = FailingStoryRepository(db.database);
    stories = StoryViewModel(repository)..progress(levels, {});
    await stories.initialize();
  });
  tearDown(() async {
    if (campaign != null) {
      campaign!.dispose();
      campaign = null;
    } else {
      stories.dispose();
    }
    await db.close();
  });

  test('intro availability derives from completed boards, independently of seen state', () async {
    expect(stories.scenes.length, 7);
    expect(await stories.open('ST-02I', '13-103'), isFalse);
    expect(await stories.open('ST-END', '13-137', replay: true), isFalse);
    expect(await stories.open('ST-01I', '23-159'), isTrue);
    expect(await stories.advance(skip: true), '23-159');
    expect(await stories.open('ST-01I', '23-159'), isFalse);
    expect(await stories.open('ST-01I', '13-137', replay: true), isTrue);
    expect(await stories.advance(skip: true), '13-137');
    stories.progress(levels, levels.take(5).map((l) => l.key).toSet());
    expect(await stories.open('ST-02I', '23-159'), isTrue);
  });

  test('cursor survives process replacement and only completed or skipped scenes are handled', () async {
    await stories.open('ST-01I', '23-159');
    await stories.advance();
    final restored = StoryViewModel(repository)..progress(levels, {});
    addTearDown(restored.dispose);
    await restored.initialize();
    expect(restored.cursor!.line, 1);
    expect(restored.handled, isEmpty);
    await restored.advance();
    expect(await restored.advance(), '23-159');
    expect((await repository.load()).cursor, isNull);
    expect((await repository.load()).handled, {'ST-01I'});
  });

  test('last board in any order offers outro then ending and survives a kill between them', () async {
    stories.progress(levels, levels.take(9).map((l) => l.key).toSet());
    await stories.offerPending();
    await stories.advance(skip: true);
    await stories.advance(skip: true);
    stories.progress(
      levels,
      levels.where((l) => l.id != 'L10').map((l) => l.key).toSet(),
    );
    expect(stories.pending, isEmpty);
    stories.progress(levels, levels.map((l) => l.key).toSet());
    expect(await stories.offerPending(), isTrue);
    expect(stories.current!.id, 'ST-03O');
    expect(await stories.advance(skip: true), isNull);
    expect(stories.current!.id, 'ST-END');
    final restored = StoryViewModel(repository)
      ..progress(levels, levels.map((l) => l.key).toSet());
    addTearDown(restored.dispose);
    await restored.initialize();
    expect(restored.current!.id, 'ST-END');
    expect(await restored.advance(skip: true), '13-103');
    expect(await restored.offerPending(), isFalse);
    expect(await restored.open('ST-END', '13-137', replay: true), isTrue);
    expect(await restored.advance(skip: true), '13-137');
    expect(await db.database.query('progress'), isEmpty);
    expect(await db.database.query('score_outbox'), isEmpty);
    expect(await db.database.query('campaign_save'), isEmpty);
  });

  test(
    'failed or overlapping writes cannot skip a line or acknowledge an ending',
    () async {
      await stories.open('ST-01I', '23-159');
      repository.fail = true;
      await stories.advance(skip: true);
      expect(stories.cursor!.line, 0);
      expect(stories.handled, isEmpty);
      expect(stories.error, isNotNull);
      repository.fail = false;
      repository.gate = Completer<void>();
      final first = stories.advance();
      await stories.advance();
      repository.gate!.complete();
      await first;
      expect(stories.cursor!.line, 1);
      expect(stories.error, isNull);
    },
  );

  testWidgets(
    'chapter intro can be skipped and replayed without starting a board',
    (tester) async {
      final memory = MemoryStoryRepository(db.database, stories.scenes);
      stories.dispose();
      stories = StoryViewModel(memory);
      final game = CampaignViewModel(
        MemoryRepository(),
        stories: stories,
        automaticTimer: false,
      );
      campaign = game;
      await game.initialize();
      // The widget owns the campaign; dispose it before the test fixture database.
      await tester.pumpWidget(CampaignApp(model: game));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Play'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('The Awakening'));
      await tester.pumpAndSettle();
      expect(find.text('Next'), findsOneWidget);
      expect(game.attempt, isNull);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(stories.cursor!.line, 1);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('L01   First Steps'), findsOneWidget);
      expect(game.progress, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'final campaign completion routes through outro and ending to World Map',
    (tester) async {
      final memory = MemoryStoryRepository(db.database, stories.scenes);
      memory.handled = {'ST-01I', 'ST-01O', 'ST-02I', 'ST-02O', 'ST-03I'};
      stories.dispose();
      stories = StoryViewModel(memory);
      final campaignStore = MemoryRepository();
      campaignStore.progress = {
        for (final level in levels.where((level) => level.id != 'L10'))
          level.key: const BestScore(1, 100),
      };
      final game = CampaignViewModel(
        campaignStore,
        stories: stories,
        automaticTimer: false,
      );
      campaign = game;
      await game.initialize();
      await game.start(game.levels.firstWhere((level) => level.id == 'L10'));
      await game.pause();
      await tester.pumpWidget(CampaignApp(model: game));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Resume'));
      await tester.pumpAndSettle();
      final solution =
          levelJson().firstWhere((level) => level['id'] == 'L10')['solution']
              as String;
      for (final step in solution.split('')) {
        await game.move(Direction.fromCode(step));
      }
      await tester.pumpAndSettle();
      expect(game.solved, isTrue);
      expect(find.text('Level clear'), findsOneWidget);
      expect(stories.cursor, isNull);
      await tester.tap(find.bySemanticsLabel('Levels'));
      await tester.pumpAndSettle();
      expect(stories.current!.id, 'ST-03O');
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(stories.current!.id, 'ST-END');
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('World Map'), findsOneWidget);
      expect(stories.cursor, isNull);
      expect(memory.handled, contains('ST-END'));
      expect(campaignStore.completions, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    },
  );
}
