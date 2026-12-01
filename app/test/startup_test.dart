import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:forest_sokoban/main.dart' as app;

void main() {
  testWidgets(
    'first Flutter frame does not wait for orientation acknowledgement',
    (tester) async {
      final orientation = Completer<void>();
      databaseFactory = databaseFactorySqflitePlugin;
      final databasePath = Completer<String>();
      const databaseChannel = MethodChannel('com.tekartik.sqflite');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        databaseChannel,
        (_) => databasePath.future,
      );

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            await orientation.future;
          }
          return null;
        },
      );
      addTearDown(() {
        if (!orientation.isCompleted) orientation.complete();
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          databaseChannel,
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });
      await tester.runAsync(
        () => app.main().timeout(const Duration(seconds: 2)),
      );
      await tester.pump();
      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      orientation.complete();
      await tester.pumpWidget(const SizedBox());
    },
  );
}
