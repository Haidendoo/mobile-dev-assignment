import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/leaderboard_repository.dart';

class LeaderboardViewModel extends ChangeNotifier {
  LeaderboardViewModel(
    this.repository, {
    this.publicationGrace = const Duration(seconds: 1),
    this.requestDeadline = const Duration(seconds: 10),
  });
  final LeaderboardRepository repository;
  final Duration publicationGrace, requestDeadline;
  int _request = 0;
  String status = 'Loading';
  Leaderboard? board;
  LevelActivity? activity;
  OnlineBest? personalBest;
  bool insightsLoading = false;
  bool personalUnavailable = false;
  bool statsUnavailable = false;

  Future<void> _loadActivity(int request, String level, int version) async {
    try {
      final value = await repository
          .activity(level, version)
          .timeout(requestDeadline);
      if (request == _request) activity = value;
    } catch (_) {
      if (request == _request) statsUnavailable = true;
    }
  }

  Future<void> _loadPersonal(int request, String level, int version) async {
    try {
      final value = await repository
          .personalBest(level, version)
          .timeout(requestDeadline);
      if (request == _request) personalBest = value;
    } catch (_) {
      if (request == _request) personalUnavailable = true;
    }
  }

  Future<void> load(
    String level,
    int version, {
    Future<void> Function()? afterPublish,
  }) async {
    final request = ++_request;
    board = null;
    activity = null;
    personalBest = null;
    personalUnavailable = false;
    statsUnavailable = false;
    insightsLoading = false;
    status = 'Loading';
    notifyListeners();
    final clock = Stopwatch()..start();
    try {
      // A long offline outbox must not block a public read indefinitely.
      // Publication continues independently and keeps its original UUIDs.
      if (afterPublish != null) {
        try {
          await afterPublish().timeout(publicationGrace);
        } catch (_) {
          // Rankings remain readable when score publication is unavailable.
        }
      }
      if (request != _request) return;
      final remaining = requestDeadline - clock.elapsed;
      final fresh = await repository
          .refresh(level, version)
          .timeout(remaining.isNegative ? Duration.zero : remaining);
      if (request != _request) return;
      board = fresh;
      status = fresh.entries.isEmpty ? 'No scores yet' : 'Leaderboard';
      insightsLoading = true;
      notifyListeners();
      await Future.wait([
        _loadActivity(request, level, version),
        _loadPersonal(request, level, version),
      ]);
      if (request != _request) return;
      insightsLoading = false;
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
