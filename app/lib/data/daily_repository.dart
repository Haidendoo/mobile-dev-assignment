import 'challenge_repository.dart';

class DailyRepository {
  DailyRepository(this.store, this.openSession);
  final ChallengeRepository store;
  final Future<ChallengeSession?> Function() openSession;
}
