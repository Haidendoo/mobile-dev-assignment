import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forest_sokoban/data/leaderboard_repository.dart';
import 'package:forest_sokoban/ui/campaign_app.dart';
import 'package:forest_sokoban/viewmodels/campaign_view_model.dart';
import 'package:forest_sokoban/viewmodels/leaderboard_view_model.dart';
import 'package:sqflite/sqflite.dart';

import 'support.dart';

class _UnusedDatabase implements Database {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Rankings extends LeaderboardRepository {
  _Rankings(LevelRead fetch) : super(_UnusedDatabase(), fetch);
  final saved = <String, Leaderboard>{};
  @override
  Future<Leaderboard?> cached(String level, int version) async =>
      saved['$level/$version'];
  @override
  Future<Leaderboard> refresh(String level, int version) async {
    final board = Leaderboard.fromJson(await fetch(level, version));
    saved['$level/$version'] = board;
    return board;
  }
}

void main() {
  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pumpAndSettle();
  }

  for (final state in [
    'loading',
    'empty',
    'error',
    'offline',
    'cached',
    'populated',
  ]) {
    testWidgets('ranking $state and picker always have a menu exit', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final pending = Completer<Map<String, dynamic>>();
      Map<String, dynamic> board(String id, int version) => {
        'level_id': id,
        'level_version': version,
        'generated_at': '2026-12-01T00:00:00Z',
        'entries': state == 'populated' || state == 'cached'
            ? [
                {
                  'rank': 1,
                  'display_name': 'Guest-Test',
                  'steps': 2,
                  'elapsed_ms': 1000,
                },
              ]
            : [],
      };
      var fail = false;
      final repository = _Rankings((id, version) async {
        if (fail || state == 'offline') throw const SocketException('offline');
        if (state == 'error') throw StateError('server unavailable');
        if (state == 'loading') return pending.future;
        return board(id, version);
      });
      if (state == 'cached') {
        await repository.refresh('L01', 1);
        fail = true;
      }
      final rankings = LeaderboardViewModel(repository);
      final vm = CampaignViewModel(
        MemoryRepository(),
        rankings: rankings,
        automaticTimer: false,
      );
      addTearDown(vm.dispose);
      await vm.initialize();
      await tester.pumpWidget(CampaignApp(model: vm));
      await tester.pumpAndSettle();
      await tap(tester, 'More');
      await tap(tester, 'Leaderboard');
      await tap(tester, 'Choose level');
      await tap(tester, 'Back');
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Chapters'), findsOneWidget);
      await tap(tester, 'Leaderboard');
      await tap(tester, 'Choose level');
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Chapters'), findsOneWidget);
      if (state == 'loading') {
        pending.complete(board('L01', 1));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Chapters'), findsOneWidget);
      }
      await tap(tester, 'Back');
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
      expect(vm.attempt, isNull);
      expect(tester.takeException(), isNull);
    });
  }

  for (final android in [false, true]) {
    testWidgets('${android ? 'Android' : 'UI'} Back follows menu hierarchy', (
      tester,
    ) async {
      final vm = CampaignViewModel(MemoryRepository(), automaticTimer: false);
      addTearDown(vm.dispose);
      await vm.initialize();
      await tester.pumpWidget(CampaignApp(model: vm));
      await tester.pumpAndSettle();
      Future<void> back() async {
        if (android) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        } else {
          await tap(tester, 'Back');
        }
      }

      await tap(tester, 'More');
      for (final leaf in ['Settings', 'Profile', 'How to Play', 'Challenge']) {
        await tap(tester, leaf);
        if (leaf == 'How to Play') {
          await tap(tester, 'More rules');
          await back();
          expect(find.bySemanticsLabel('More rules'), findsOneWidget);
        }
        await back();
        expect(find.bySemanticsLabel('Chapters'), findsOneWidget);
      }
      await tap(tester, 'Leaderboard');
      await tap(tester, 'Choose level');
      await back();
      if (android) {
        await back();
      } else {
        await tester.tap(find.text('Menu'));
        await tester.pumpAndSettle();
      }
      expect(find.bySemanticsLabel('Chapters'), findsOneWidget);
      await back();
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
      expect(find.bySemanticsLabel('PoC Overview'), findsNothing);
    });
  }

  testWidgets(
    'Android Back pauses gameplay then returns home without losing the save',
    (tester) async {
      final repository = MemoryRepository();
      final vm = CampaignViewModel(repository, automaticTimer: false);
      addTearDown(vm.dispose);
      await vm.initialize();
      await tester.pumpWidget(CampaignApp(model: vm));
      await tester.pumpAndSettle();
      await tap(tester, 'Play');
      await tap(tester, 'The Awakening');
      await tap(tester, 'L01   First Steps');
      final id = vm.attempt!.id;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(vm.paused, isTrue);
      expect(find.bySemanticsLabel('Resume'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Continue'), findsOneWidget);
      expect(vm.attempt!.id, id);
      expect(repository.saved, isNotNull);
    },
  );
}
