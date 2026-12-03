import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forest_sokoban/data/leaderboard_repository.dart';
import 'package:forest_sokoban/ui/casual_leaderboard.dart';
import 'package:forest_sokoban/ui/forest_theme.dart';
import 'package:forest_sokoban/viewmodels/leaderboard_view_model.dart';
import 'package:sqflite/sqflite.dart';

class _UnusedDatabase implements Database {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final size in [const Size(640, 360), const Size(853, 384)]) {
    testWidgets(
      'ranking fits $size with large text and scrolls all 20 scores',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final model = LeaderboardViewModel(
          LeaderboardRepository(_UnusedDatabase(), (_, _) async => {}),
        );
        addTearDown(model.dispose);
        model.status = 'Leaderboard';
        model.board = Leaderboard.fromJson({
          'level_id': 'L03',
          'level_version': 1,
          'generated_at': '2026-12-03T15:00:00Z',
          'entries': [
            for (var rank = 1; rank <= 20; rank++)
              {
                'rank': rank,
                'display_name': 'Guest-with-a-very-long-display-name-$rank',
                'steps': rank + 10,
                'elapsed_ms': 355744,
              },
          ],
        });
        model.personalBest = (steps: 19, elapsedMs: 355744);
        model.activity = (players: 20, finishes: 25);
        final actions = <String>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: forestTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(1.3),
              ),
              child: Scaffold(
                body: CasualLeaderboard(
                  model: model,
                  level: 'L03',
                  levelName: 'Two Deliveries',
                  version: 1,
                  onAction: actions.add,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('YOUR ONLINE BEST'), findsOneWidget);
        expect(find.text('19 steps'), findsOneWidget);
        expect(find.text('5:55.744'), findsWidgets);
        await tester.scrollUntilVisible(
          find.bySemanticsLabel(RegExp('Rank 20,')),
          150,
          scrollable: find.descendant(
            of: find.byType(Scrollbar),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.tap(find.text('Choose level'));
        await tester.tap(find.text('Refresh'));
        await tester.tap(find.text('Menu'));
        expect(actions, ['Choose level', 'Retry', 'Menu']);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
