import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/leaderboard_repository.dart';

class LeaderboardViewModel extends ChangeNotifier {
  LeaderboardViewModel(this.repository);
  final LeaderboardRepository repository;
  int _request = 0;
  String status = 'Loading';
  Leaderboard? board;

  Future<void> load(
    String level,
    int version, {
    Future<void> Function()? afterPublish,
  }) async {
    final request = ++_request;
    board = null;
    status = 'Loading';
    notifyListeners();
    try {
      if (afterPublish != null) await afterPublish();
      if (request != _request) return;
      final fresh = await repository.refresh(level, version);
      if (request != _request) return;
      board = fresh;
      status = fresh.entries.isEmpty ? 'No scores yet' : 'Leaderboard';
    } catch (error) {
      if (request != _request) return;
      Leaderboard? saved;
      try {
        saved = await repository.cached(level, version);
      } catch (_) {
        // A damaged cache is recoverable by refreshing the public ranking.
      }
      if (request != _request) return;
      board = saved;
      status = error is SocketException ? 'Offline' : 'Unable to refresh';
    }
    notifyListeners();
  }

  void cancelLoad() => _request++;

  @override
  void dispose() {
    _request++;
    super.dispose();
  }
}
