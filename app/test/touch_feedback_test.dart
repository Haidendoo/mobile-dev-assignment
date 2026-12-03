import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forest_sokoban/ui/campaign_app.dart';
import 'package:forest_sokoban/ui/figma_scene.dart';
import 'package:forest_sokoban/ui/figma_home.dart';
import 'package:forest_sokoban/ui/figma_dialog.dart';
import 'package:forest_sokoban/ui/ui_feedback.dart';
import 'package:forest_sokoban/viewmodels/campaign_view_model.dart';

import 'support.dart';

import 'package:forest_sokoban/ui/campaign_stage.dart';
import 'package:forest_sokoban/ui/forest_theme.dart';
import 'package:forest_sokoban/domain/puzzle.dart';

import 'package:forest_sokoban/data/audio_settings.dart';
import 'package:forest_sokoban/viewmodels/audio_view_model.dart';

class _Preferences implements AudioSettingsStore {
  @override
  Future<AudioSettings> load() async => defaultAudio;
  @override
  Future<void> save(AudioSettings settings) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Clicks implements AndroidAudio {
  int count = 0;
  @override
  Future<void> mix(AudioMix mix) async {}
  @override
  Future<void> play(String name) async {}
  @override
  Future<void> uiTap(double volume) async {
    count++;
  }
}

void main() {
  testWidgets('an active swipe survives a timer-only checkpoint rebuild', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = MemoryRepository();
    final vm = CampaignViewModel(repository, automaticTimer: false);
    addTearDown(vm.dispose);
    await vm.initialize();
    await tester.pumpWidget(CampaignApp(model: vm));
    await tester.pumpAndSettle();
    for (final label in ['Play', 'The Awakening', 'L01   First Steps']) {
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pumpAndSettle();
    }
    final gesture = await tester.startGesture(const Offset(20, 170));
    await gesture.moveBy(const Offset(0, -30));
    await tester.pump();
    repository.writeGate = Completer<void>();
    final checkpoint = vm.checkpoint();
    await tester.pump();
    repository.writeGate!.complete();
    await checkpoint;
    await tester.pump();
    await gesture.moveBy(const Offset(0, -35));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(vm.attempt!.steps, 1);
    expect(vm.attempt!.board.player.y, 1);
  });
  for (final size in [const Size(640, 360), const Size(853, 384)]) {
    for (final index in [0, 5, 7, 9]) {
      testWidgets(
        'square map is centered and maximally fitted at $size level ${index + 1}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final level = testLevels()[index];
          await tester.pumpWidget(
            MaterialApp(
              theme: forestTheme(),
              home: Scaffold(
                body: CampaignStage(
                  level: level,
                  attempt: Attempt.start(level, 'layout'),
                  elapsed: '00:00',
                  busy: false,
                  paused: false,
                  onMove: (_) {},
                  onAction: (_) {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final grid = tester.getRect(
            find.byKey(const ValueKey('rendered-board-grid')),
          );
          final available = Rect.fromLTWH(
            8,
            CampaignStage.mapTop,
            size.width - 16,
            size.height - CampaignStage.mapTop - 8,
          );
          expect(grid.center.dx, closeTo(available.center.dx, .01));
          expect(grid.center.dy, closeTo(available.center.dy, .01));
          expect(grid.width, lessThanOrEqualTo(available.width + .01));
          expect(grid.height, lessThanOrEqualTo(available.height + .01));
          expect(
            grid.width / level.width,
            closeTo(grid.height / level.height, .01),
          );
          expect(
            (grid.width - available.width).abs() < .01 ||
                (grid.height - available.height).abs() < .01,
            isTrue,
          );
          final player = tester.getRect(find.byKey(const ValueKey('player')));
          expect(
            player.width / player.height,
            closeTo(level.chapter == 1 ? 26 / 28 : 1, .01),
          );
          final toolbar = tester.getRect(
            find.byKey(const ValueKey('campaign-toolbar')),
          );
          for (final label in ['Pause', 'Undo', 'Restart']) {
            final button = tester.getRect(find.bySemanticsLabel(label));
            expect(button.height, greaterThanOrEqualTo(48));
            expect(button.bottom, lessThanOrEqualTo(toolbar.bottom));
            expect(button.top, greaterThanOrEqualTo(toolbar.top));
            expect(grid.overlaps(button), isFalse);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('native Menu and paused Resume receive the app sound scope', (
    tester,
  ) async {
    final clicks = _Clicks();
    final vm = CampaignViewModel(
      MemoryRepository(),
      audio: AudioViewModel(_Preferences(), clicks),
      automaticTimer: false,
    );
    addTearDown(vm.dispose);
    await vm.initialize();
    await tester.pumpWidget(CampaignApp(model: vm));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pumpAndSettle();
    }

    await tap('More');
    await tap('Leaderboard');
    await tap('Menu');
    expect(clicks.count, 3);
    await tap('Chapters');
    await tap('The Awakening');
    await tap('L01   First Steps');
    await tap('Pause');
    await tap('Resume');
    expect(clicks.count, 8);
  });

  testWidgets('scenery swipes move once; controls and pause stay independent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final vm = CampaignViewModel(MemoryRepository(), automaticTimer: false);
    addTearDown(vm.dispose);
    await vm.initialize();
    await tester.pumpWidget(CampaignApp(model: vm));
    await tester.pumpAndSettle();
    for (final label in ['Play', 'The Awakening', 'L01   First Steps']) {
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pumpAndSettle();
    }
    final grid = tester.getRect(
      find.byKey(const ValueKey('rendered-board-grid')),
    );
    expect(grid.contains(const Offset(20, 170)), isFalse);
    await tester.dragFrom(const Offset(20, 170), const Offset(0, -65));
    await tester.pumpAndSettle();
    expect(vm.attempt!.steps, 1);
    expect(vm.attempt!.board.player.y, 1);
    await tester.drag(
      find.byKey(const ValueKey('puzzle-swipe')),
      const Offset(65, 0),
    );
    await tester.pumpAndSettle();
    expect(vm.attempt!.steps, 2);
    await tester.dragFrom(const Offset(700, 30), const Offset(0, -65));
    await tester.pumpAndSettle();
    expect(vm.attempt!.steps, 2);
    expect(grid.contains(const Offset(780, 170)), isFalse);
    await tester.dragFrom(const Offset(780, 170), const Offset(0, 65));
    await tester.pumpAndSettle();
    expect(vm.attempt!.steps, 3);
    await tester.tap(find.bySemanticsLabel('Undo'));
    await tester.pumpAndSettle();
    expect(vm.attempt!.steps, 4);
    await tester.tap(find.bySemanticsLabel('Pause'));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(20, 170), const Offset(65, 0));
    await tester.pumpAndSettle();
    expect(vm.attempt!.steps, 4);
  });

  testWidgets(
    'Figma saved Home and dialogs emit one click per enabled activation',
    (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var clicks = 0, actions = 0;
      Future<void> show(Widget child) async {
        await tester.pumpWidget(
          MaterialApp(
            builder: (_, child) =>
                UiFeedback(onActivate: () => clicks++, child: child!),
            home: Scaffold(body: child),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(
        FigmaScene(
          scene: '7-11079',
          onAction: (_) => actions++,
          enabled: const {'Play': false},
        ),
      );
      await tester.tap(find.bySemanticsLabel('Play'));
      expect(clicks, 0);
      await tester.tap(find.bySemanticsLabel('More'));
      expect(clicks, 1);
      expect(actions, 1);
      await show(
        FigmaHome(
          savedLevelName: 'First Steps',
          onContinue: () => actions++,
          onMore: () => actions++,
        ),
      );
      await tester.tap(find.bySemanticsLabel('Continue'));
      expect(clicks, 2);
      await show(
        FigmaDialog(
          title: 'Restart?',
          body: 'Test',
          action: 'Restart',
          onConfirm: () => actions++,
          onCancel: () => actions++,
        ),
      );
      await tester.tap(find.text('Cancel'));
      expect(clicks, 3);
      await tester.tap(find.text('Restart'));
      expect(clicks, 4);
      expect(actions, 4);
    },
  );
}
