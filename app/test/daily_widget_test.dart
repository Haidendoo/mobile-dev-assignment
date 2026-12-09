import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forest_sokoban/data/challenge_repository.dart';
import 'package:forest_sokoban/data/daily_repository.dart';
import 'package:forest_sokoban/viewmodels/daily_view_model.dart';
import 'package:forest_sokoban/ui/daily_challenge_screen.dart';
import 'package:forest_sokoban/ui/forest_theme.dart';

import 'dart:convert';

import 'package:sqflite/sqflite.dart';

class _UnusedDatabase implements Database {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemoryStore extends ChallengeRepository {
  _MemoryStore() : super(_UnusedDatabase());
  final values = <String, Map<String, dynamic>>{};
  @override
  Future<Map<String, dynamic>?> read(String key) async => values[key];
  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    values[key] = Map<String, dynamic>.from(
      jsonDecode(jsonEncode(value)) as Map,
    );
  }
}

void main() {
  for (final size in [const Size(640, 360), const Size(853, 384)]) {
    testWidgets(
      'Daily puzzle and rankings are usable at $size and large text',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final session = ChallengeSession(
          'A',
          (_, _) async => {
            'day': '2026-12-09',
            'server_day': '2026-12-09',
            'map': ['#######', '#     #', r'# @$ .#', '#     #', '#######'],
            'leaderboard': {'entries': []},
          },
          (p) async => {
            'submission_id': p['submission_id'],
            'status': 'accepted',
            'verified_steps': 2,
          },
          () => true,
        );
        final vm = DailyViewModel(
          DailyRepository(_MemoryStore(), () async => session),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: forestTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(1.3),
              ),
              child: Scaffold(
                body: DailyChallengeScreen(model: vm, onBack: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Resume'), findsOneWidget);
        await tester.tap(find.text('Resume'));
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const ValueKey('puzzle-swipe')),
          const Offset(70, 0),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pumpAndSettle();
        expect(vm.attempt!.steps, 1);
        await tester.runAsync(vm.pause);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Daily leaderboard'));
        await tester.tap(find.text('Daily leaderboard'));
        await tester.pumpAndSettle();
        expect(
          find.text('No scores for this day yet. Be the first to finish!'),
          findsOneWidget,
        );
        expect(find.text('Choose day'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
