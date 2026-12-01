import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/ui/campaign_app.dart';
import 'package:forest_sokoban/ui/locked_chapter.dart';
import 'package:forest_sokoban/viewmodels/campaign_view_model.dart';

import 'support.dart';

void main() {
  testWidgets(
    'locked chapter names the missing campaign level and links to it',
    (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = MemoryRepository();
      final levels = testLevels();
      repository.progress = {
        for (final level in levels.take(5).skip(1))
          level.key: const BestScore(6, 1000),
      };
      final vm = CampaignViewModel(repository, automaticTimer: false);
      addTearDown(vm.dispose);
      await vm.initialize();
      await tester.pumpWidget(CampaignApp(model: vm));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Play'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Forgotten Ruins'));
      await tester.pumpAndSettle();
      expect(
        find.text('4/5 campaign levels completed. Still missing:'),
        findsOneWidget,
      );
      expect(find.text('L01 — First Steps'), findsOneWidget);
      expect(find.text('L02 — Around the Bend'), findsNothing);
      await tester.tap(find.text('L01 — First Steps'));
      await tester.pumpAndSettle();
      expect(vm.level!.id, 'L01');
      for (var step = 0; step < 2; step++) {
        await tester.drag(
          find.byKey(const ValueKey('puzzle-swipe')),
          const Offset(65, 0),
        );
        await tester.pumpAndSettle();
      }
      expect(vm.unlocked(2), isTrue);
      expect(vm.missingLevelsForChapter(2), isEmpty);
      await tester.tap(find.bySemanticsLabel('Levels'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Forgotten Ruins'));
      await tester.pumpAndSettle();
      expect(find.text('Moss Gate'), findsOneWidget);
      expect(
        vm.progress.keys,
        containsAll(levels.take(5).map((level) => level.key)),
      );
    },
  );

  testWidgets('completed cards have top-right stars and remain playable', (
    tester,
  ) async {
    final repository = MemoryRepository();
    final levels = testLevels();
    repository.progress = {
      levels[1].key: const BestScore(6, 1000),
      levels[2].key: const BestScore(10, 2000),
    };
    final vm = CampaignViewModel(repository, automaticTimer: false);
    addTearDown(vm.dispose);
    await vm.initialize();
    await tester.pumpWidget(CampaignApp(model: vm));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('The Awakening'));
    await tester.pumpAndSettle();
    expect(find.byType(CompletedLevelStar), findsNWidgets(2));
    expect(find.byKey(const ValueKey('completed-L01/v1')), findsNothing);
    final star = find.byKey(const ValueKey('completed-L02/v1'));
    expect(star, findsOneWidget);
    final card = find.bySemanticsLabel('L02   Around the Bend · Completed');
    final starRect = tester.getRect(star);
    final cardRect = tester.getRect(card);
    expect(starRect.center.dx, greaterThan(cardRect.center.dx));
    expect(starRect.center.dy, lessThan(cardRect.center.dy));
    await tester.tapAt(starRect.center);
    await tester.pumpAndSettle();
    expect(vm.level!.id, 'L02');
    expect(vm.progress, hasLength(2));
  });

  testWidgets(
    'all missing prerequisites stay scrollable on a small landscape screen',
    (tester) async {
      tester.view.physicalSize = const Size(640, 360);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final vm = CampaignViewModel(MemoryRepository(), automaticTimer: false);
      addTearDown(vm.dispose);
      await vm.initialize();
      await tester.pumpWidget(CampaignApp(model: vm));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Play'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Heart of the Forest'));
      await tester.pumpAndSettle();
      expect(vm.missingLevelsForChapter(3), hasLength(9));
      await tester.scrollUntilVisible(
        find.text('L09 — Echoing Altars'),
        120,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('L09 — Echoing Altars'), findsOneWidget);
      expect(find.text('World Map'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
