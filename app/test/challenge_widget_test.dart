import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forest_sokoban/data/challenge_repository.dart';
import 'package:forest_sokoban/viewmodels/challenge_view_model.dart';
import 'package:forest_sokoban/viewmodels/campaign_view_model.dart';
import 'package:forest_sokoban/ui/campaign_app.dart';
import 'package:forest_sokoban/ui/challenge_screens.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support.dart';

class UnusedDatabase implements Database {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemoryChallengeStore extends ChallengeRepository {
  MemoryChallengeStore() : super(UnusedDatabase());
  final values = <String, Map<String, dynamic>>{};
  @override
  Future<Map<String, dynamic>?> read(String key) async => values[key];
  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    values[key] = Map.of(value);
  }

  @override
  Future<List<Map<String, dynamic>>> cachedRooms(String owner) async => [];
}

void main() {
  testWidgets(
    'challenge Figma entry creates a room and verifies a separate puzzle',
    (tester) async {
      tester.view.physicalSize = const Size(960, 432);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var active = false;
      Map<String, dynamic> snapshot() => {
        'room_id': 'room',
        'level_id': 'L01',
        'level_version': 1,
        'status': active ? 'active' : 'waiting',
        'outcome': 'pending',
        'join_deadline': '2026-12-01T12:00:00Z',
        'play_deadline': '2026-12-02T12:00:00Z',
        'invite_code': 'ABCD1234',
        'participants': [
          {
            'role': 'self',
            'display_name': 'Guest-A',
            'state': 'pending',
            'verified_steps': null,
          },
          if (active)
            {
              'role': 'opponent',
              'display_name': 'Guest-B',
              'state': 'pending',
              'verified_steps': null,
            },
        ],
      };
      final session = ChallengeSession(
        'A',
        (name, payload) async {
          if (name == 'create_challenge') return {'room_id': 'room'};
          return snapshot();
        },
        (payload) async => {
          'submission_id': payload['submission_id'],
          'status': 'accepted',
          'verified_steps': 2,
          'outcome': 'win',
        },
        () => true,
      );
      final hub = ChallengeViewModel(
        MemoryChallengeStore(),
        ({required bool allowGuest}) async => session,
      );
      final game = CampaignViewModel(
        MemoryRepository(),
        challenges: hub,
        automaticTimer: false,
      );
      addTearDown(game.dispose);
      await game.initialize();
      await tester.pumpWidget(CampaignApp(model: game));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Challenge'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Create room'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Create room'));
      await tester.pumpAndSettle();
      expect(find.text('Invite code · ABCD1234'), findsOneWidget);
      active = true;
      await tester.tap(find.widgetWithText(OutlinedButton, 'Refresh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open puzzle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('puzzle-swipe')),
        const Offset(65, 0),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('puzzle-swipe')),
        const Offset(65, 0),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Solved locally · pending verification'),
        findsOneWidget,
      );
      await tester.tap(find.text('Verify result'));
      await tester.pumpAndSettle();
      expect(find.text('Verified · win'), findsOneWidget);
      expect(game.attempt, isNull);
      expect(game.progress, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );
  for (final android in [false, true]) {
    testWidgets(
      'Challenge forms and rooms exit using ${android ? "Android" : "UI"} Back',
      (tester) async {
        final hub = ChallengeViewModel(
          MemoryChallengeStore(),
          ({required bool allowGuest}) async => null,
        );
        final game = CampaignViewModel(
          MemoryRepository(),
          challenges: hub,
          automaticTimer: false,
        );
        addTearDown(game.dispose);
        await game.initialize();
        await tester.pumpWidget(CampaignApp(model: game));
        await tester.pumpAndSettle();
        Future<void> tap(String label) async {
          await tester.tap(find.bySemanticsLabel(label));
          await tester.pumpAndSettle();
        }

        await tap('More');
        await tap('Challenge');
        for (final entry in ['Create room', 'Join room', 'My Rooms']) {
          await tap(entry);
          if (android) {
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
          } else {
            await tap(entry == 'Create room' ? 'Cancel' : 'Back');
          }
          expect(find.bySemanticsLabel('Join room'), findsOneWidget);
        }
        await tap('Back');
        expect(find.bySemanticsLabel('Chapters'), findsOneWidget);
        expect(game.attempt, isNull);
      },
    );
  }

  testWidgets('missing room snapshot still offers a visible exit', (
    tester,
  ) async {
    final hub = ChallengeViewModel(
      MemoryChallengeStore(),
      ({required bool allowGuest}) async => null,
    );
    addTearDown(hub.dispose);
    String? action;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChallengeScreens(
            page: 'challenge-room',
            model: hub,
            levels: testLevels(),
            onAction: (value) => action = value,
            onRoom: () {},
            onPlay: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('My Rooms'));
    expect(action, 'My Rooms');
  });
}
