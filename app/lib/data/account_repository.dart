enum EmailMode { link, signIn }

class OnlineAccount {
  const OnlineAccount(this.id, {required this.guest, this.email});
  final String id;
  final bool guest;
  final String? email;
}

class AccountFailure implements Exception {
  const AccountFailure(this.code);
  final String code;
}

abstract interface class AccountRepository {
  Future<OnlineAccount?> account({bool createGuest = false});
  Future<void> sendCode(
    EmailMode mode,
    String email, {
    String? sourceId,
    bool resend = false,
  });
  Future<OnlineAccount> verifyCode(
    EmailMode mode,
    String email,
    String code, {
    String? sourceId,
  });
}

abstract interface class LogoutRepository {
  Future<void> logOut();
}
