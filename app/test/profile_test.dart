import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/account_repository.dart';
import 'package:forest_sokoban/ui/campaign_app.dart';
import 'package:forest_sokoban/viewmodels/account_view_model.dart';
import 'package:forest_sokoban/viewmodels/campaign_view_model.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

class TestAccounts implements AccountRepository, LogoutRepository {
  OnlineAccount? current = const OnlineAccount('guest-a', guest: true);
  final calls = <String>[];

  @override
  Future<void> logOut() async {
    current = null;
    calls.add('logout');
  }

  @override
  Future<OnlineAccount?> account({bool createGuest = false}) async => current;

  @override
  Future<void> sendCode(
    EmailMode mode,
    String email, {
    String? sourceId,
    bool resend = false,
  }) async {
    calls.add('${mode.name}:$sourceId');
  }

  @override
  Future<OnlineAccount> verifyCode(
    EmailMode mode,
    String email,
    String code, {
    String? sourceId,
  }) async {
    if (code != '123456') throw const AccountFailure('otp_expired');
    return current = OnlineAccount(sourceId!, guest: false, email: email);
  }
}

void main() {
  testWidgets(
    'Profile Logout cancel preserves user; confirm clears session and reaches Home',
    (tester) async {
      final repo = TestAccounts()
        ..current = const OnlineAccount(
          'linked-A',
          guest: false,
          email: 'a@example.test',
        );
      final changed = <String?>[];
      final vm = CampaignViewModel(
        MemoryRepository(),
        accounts: AccountViewModel(
          repo,
          afterAuth: (user) async {
            changed.add(user?.id);
          },
        ),
        automaticTimer: false,
      );
      addTearDown(vm.dispose);
      await vm.initialize();
      await tester.pumpWidget(CampaignApp(model: vm));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repo.current!.id, 'linked-A');
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out').last);
      await tester.pumpAndSettle();
      expect(repo.current, isNull);
      expect(changed.last, isNull);
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
    },
  );

  testWidgets(
    'Profile links the guest by email and allows correcting an invalid code',
    (tester) async {
      final repo = TestAccounts();
      final vm = CampaignViewModel(
        MemoryRepository(),
        accounts: AccountViewModel(repo),
        automaticTimer: false,
      );
      addTearDown(vm.dispose);
      await vm.initialize();
      await tester.pumpWidget(CampaignApp(model: vm));
      Future<void> click(String label) async {
        await tester.tap(find.bySemanticsLabel(label));
        await tester.pumpAndSettle();
      }

      await tester.pumpAndSettle();
      await click('More');
      await click('Profile');
      await click('Link email');
      await tester.enterText(
        find.byType(TextField).first,
        'keeper@example.test',
      );
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      expect(repo.calls, ['link:guest-a']);
      await tester.enterText(find.byType(TextField).last, '111111');
      await tester.tap(find.text('Verify code'));
      await tester.pumpAndSettle();
      expect(
        find.text('That code is invalid or expired. Try again or resend.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.tap(find.text('Verify code'));
      await tester.pumpAndSettle();
      expect(find.text('keeper@example.test'), findsOneWidget);
      expect(repo.current?.id, 'guest-a');
    },
  );
}
