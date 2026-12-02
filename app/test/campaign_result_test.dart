import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forest_sokoban/ui/campaign_result.dart';
import 'package:forest_sokoban/domain/puzzle.dart';

import 'support.dart';

void main() {
  for (final size in [const Size(640, 360), const Size(853, 384)]) {
    testWidgets(
      'result actions fit and score publication does not shift the card at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final level = testLevels().first;
        final attempt = Attempt.start(level, 'test');
        final actions = <String>[];
        Future<void> show(bool pending) async {
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: const MediaQueryData(
                  disableAnimations: true,
                  textScaler: TextScaler.linear(1.3),
                ),
                child: Scaffold(
                  body: CampaignResult(
                    level: level,
                    attempt: attempt,
                    elapsed: '00:02',
                    personalBest: true,
                    status: pending
                        ? 'Saved on this device · Upload pending · Tap to retry'
                        : 'Saved on this device · Score published',
                    retryable: pending,
                    nextAction: 'Next level',
                    onAction: actions.add,
                    onRetry: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await show(true);
        final rect = tester.getRect(
          find.byKey(const ValueKey('campaign-result-card')),
        );
        for (final label in ['Next level', 'Replay', 'Levels']) {
          final button = tester.getRect(find.text(label));
          expect(button.bottom, lessThan(size.height));
          expect(button.top, greaterThan(0));
        }
        await show(false);
        expect(
          tester.getRect(find.byKey(const ValueKey('campaign-result-card'))),
          rect,
        );
        await tester.tap(find.text('Replay'));
        expect(actions, ['Replay']);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
