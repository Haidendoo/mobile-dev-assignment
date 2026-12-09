import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/account_operation_store.dart';
import '../data/account_repository.dart';

class AccountViewModel extends ChangeNotifier {
  AccountViewModel(
    this.repository, {
    this.operations,
    this.beforeAuth,
    this.afterAuth,
  });

  final AccountRepository repository;
  final AccountOperationStore? operations;
  final Future<void> Function()? beforeAuth;
  final Future<void> Function(OnlineAccount?)? afterAuth;
  OnlineAccount? current;
  EmailOperation? operation;
  bool loading = true;
  bool busy = false;
  String? error;
  bool _disposed = false;

  bool get canLink => current == null || current!.guest;

  Future<void> refresh() async {
    loading = true;
    error = null;
    _notify();
    try {
      await beforeAuth?.call();
      current = await repository.account();
      await afterAuth?.call(current);
    } catch (_) {
      error = 'Could not load the online account. Try again when connected.';
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<void> restore() async {
    try {
      operation = await operations?.read();
    } catch (_) {
      error = 'Could not reopen email verification. Start again from Profile.';
    }
    _notify();
  }

  Future<void> cancel() async {
    if (busy) return;
    operation = null;
    error = null;
    _notify();
    await _saveOperation();
  }

  Future<void> send(EmailMode mode, String input, {bool resend = false}) async {
    if (busy) return;
    final email = input.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showError('Enter a valid email address.');
      return;
    }
    final pending = operation;
    final elapsed = pending == null
        ? null
        : DateTime.now().difference(pending.sentAt);
    if (resend &&
        elapsed != null &&
        elapsed.inSeconds >= 0 &&
        elapsed.inSeconds < 60) {
      _showError('Try resending in ${60 - elapsed.inSeconds} seconds.');
      return;
    }
    await _run(() async {
      current = await repository.account(
        createGuest: mode == EmailMode.link && !resend,
      );
      final source = resend ? pending?.sourceId : current?.id;
      if (source != current?.id) throw const AccountFailure('session_changed');
      await repository.sendCode(mode, email, sourceId: source, resend: resend);
      operation = EmailOperation(mode, source, DateTime.now());
      await _saveOperation();
    });
  }

  Future<bool> verify(String input, String code) async {
    final pending = operation;
    if (pending == null || busy) return false;
    final email = input.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showError('Enter the email address you used to request the code.');
      return false;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      _showError('Enter the six-digit code from your email.');
      return false;
    }
    return _run(() async {
      current = await repository.verifyCode(
        pending.mode,
        email,
        code,
        sourceId: pending.sourceId,
      );
      await afterAuth?.call(current);
      operation = null;
      await _saveOperation();
    });
  }

  Future<bool> logOut() => _run(() async {
    final target = repository;
    if (target is! LogoutRepository) {
      throw const AccountFailure('logout_unavailable');
    }
    await (target as LogoutRepository).logOut();
    current = null;
    operation = null;
    await _saveOperation();
    await afterAuth?.call(null);
  });

  Future<void> _saveOperation() async {
    try {
      await operations?.write(operation);
    } catch (_) {
      // Verification can still continue in the current process.
    }
  }

  Future<bool> _run(Future<void> Function() task) async {
    busy = true;
    error = null;
    _notify();
    try {
      await beforeAuth?.call();
      await task();
      return true;
    } on AccountFailure catch (failure) {
      error = switch (failure.code) {
        'otp_expired' || 'otp_disabled' || 'invalid_token' =>
          'That code is invalid or expired. Try again or resend.',
        'email_exists' || 'user_already_exists' || 'identity_already_exists' => 'That email belongs to an existing account. Use Sign in to recover it.',
        'user_not_found' ||
        'signup_disabled' ||
        'otp_not_found' => 'No linked account was found for this email.',
        'over_email_send_rate_limit' || 'over_request_rate_limit' =>
          'Too many requests. Wait before sending another code.',
        'session_changed' || 'session_not_found' || 'session_expired' =>
          'Your online session changed. Go back to Profile and start again.',
        'network_error' => 'Could not reach the account service. Check your connection and try again.',
        'link_pending' =>
          'Linking is still pending. Check the latest email code.',
        _ => 'Account verification could not be completed. Check the address and try again.',
      };
    } on SocketException {
      error = 'You are offline. Connect to the internet and try again.';
    } on TimeoutException {
      error = 'The account service timed out. Please try again.';
    } catch (_) {
      error = 'Could not reach the account service. Check your connection and try again.';
    } finally {
      busy = false;
      _notify();
    }
    return false;
  }

  void _showError(String message) {
    error = message;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
