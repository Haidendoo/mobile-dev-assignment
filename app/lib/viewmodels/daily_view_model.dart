import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/daily_repository.dart';
import '../data/challenge_repository.dart';
import '../domain/puzzle.dart';

class DailyViewModel extends ChangeNotifier {
  DailyViewModel(this.repository, {this.onEffect});
  final DailyRepository repository;
  final void Function(String)? onEffect;
  ChallengeSession? session;
  Map<String, dynamic>? context;
  List<Map<String, dynamic>> ranking = [];
  List<Map<String, dynamic>> actions = [];
  Level? level;
  Attempt? attempt;
  String? error;
  String status = 'Loading daily puzzle…';
  String? submissionId;
  bool loading = true,
      busy = false,
      paused = true,
      disposed = false,
      cached = false;
  final Stopwatch clock = Stopwatch();
  int baseMs = 0;
  int get elapsedMs => baseMs + clock.elapsedMilliseconds;
  bool get solved =>
      level != null && attempt != null && level!.solved(attempt!.board);
  String get day => context?['day'] as String? ?? '';
  bool get closed =>
      context != null && context!['day'] != context!['server_day'];
  bool _loadingTask = false;
  String get key => 'daily/${session!.owner}/$day';
  void emit() {
    if (!disposed) notifyListeners();
  }

  Future<void> load({String? selectedDay}) async {
    if (busy || _loadingTask) return;
    _loadingTask = true;
    loading = true;
    error = null;
    emit();
    try {
      session = await repository.openSession();
      if (disposed) return;
      if (session == null) {
        throw StateError('Connect to start a daily guest session.');
      }
      session!.check();
      Map<String, dynamic> data;
      try {
        data = await session!.call(
          'get',
          selectedDay == null ? <String, dynamic>{} : {'day': selectedDay},
        );
        session!.check();
        await repository.store.write('daily/context/${session!.owner}', data);
        cached = false;
      } catch (_) {
        session!.check();
        final old = await repository.store.read(
          'daily/context/${session!.owner}',
        );
        if (old == null || (selectedDay != null && old['day'] != selectedDay)) {
          rethrow;
        }
        data = old;
        cached = true;
      }
      if (disposed) return;
      context = data;
      ranking = ((data['leaderboard'] as Map?)?['entries'] as List? ?? [])
          .map((r) => Map<String, dynamic>.from(r as Map))
          .toList();
      level = Level.fromJson({
        'id': 'D${day.replaceAll('-', '')}',
        'version': 1,
        'name': 'Daily Forest · $day',
        'chapter': 1,
        'map': data['map'],
      });
      final saved = await repository.store.read(key);
      actions = ((saved?['actions'] as List?) ?? [])
          .map((a) => Map<String, dynamic>.from(a as Map))
          .toList();
      var restored = Attempt.start(
        level!,
        saved?['attempt_id'] as String? ?? const Uuid().v4(),
      );
      for (final a in actions) {
        final next = a['type'] == 'undo'
            ? GameRules.undo(level!, restored)
            : GameRules.move(
                level!,
                restored,
                Direction.fromCode(a['direction'] as String),
              );
        if (next == null) throw const FormatException('Invalid daily save');
        restored = next;
      }
      baseMs = saved?['elapsed_ms'] as int? ?? 0;
      attempt = restored.withTime(baseMs);
      clock.stop();
      clock.reset();
      paused = true;
      submissionId = saved?['submission_id'] as String?;
      status =
          saved?['status'] as String? ??
          (cached
              ? 'Saved puzzle · Connect before the day closes'
              : 'New puzzle · Resets at 00:00 Vietnam time');
    } catch (_) {
      error =
          'Could not load today’s puzzle. Check your connection and try again.';
    } finally {
      loading = false;
      _loadingTask = false;
      emit();
    }
  }

  Future<void> persist(
    Attempt a,
    List<Map<String, dynamic>> trace,
    String state,
  ) async {
    session!.check();
    await repository.store.write(key, {
      'attempt_id': a.id,
      'actions': trace,
      'elapsed_ms': a.elapsedMs,
      'submission_id': submissionId,
      'status': state,
    });
    session!.check();
  }

  Future<void> change(Direction? direction) async {
    if (busy || paused || solved || attempt == null || error != null) return;
    busy = true;
    emit();
    try {
      session!.check();
      final previous = attempt!.board;
      final next = direction == null
          ? GameRules.undo(level!, attempt!)
          : GameRules.move(level!, attempt!, direction);
      if (next == null) {
        onEffect?.call('blocked');
        return;
      }
      final trace = [
        ...actions,
        if (direction == null)
          {'type': 'undo'}
        else
          {
            'type': 'move',
            'direction': direction.name.substring(0, 1).toUpperCase(),
          },
      ];
      if (trace.length > 5000) throw StateError('Action limit');
      final done = level!.solved(next.board);
      if (done) {
        clock.stop();
        submissionId ??= const Uuid().v4();
      }
      final saved = next.withTime(elapsedMs);
      final state = done
          ? 'Solved locally · Submit before the daily deadline'
          : 'Saved on this device';
      await persist(saved, trace, state);
      if (disposed) return;
      attempt = saved;
      actions = trace;
      status = state;
      onEffect?.call(
        done
            ? 'win'
            : direction == null
            ? 'undo'
            : saved.board.crates.difference(previous.crates).isEmpty
            ? 'walk'
            : 'push1',
      );
      if (done) paused = true;
    } catch (_) {
      clock.stop();
      paused = true;
      error = 'Could not save this move. Retry loading the saved puzzle.';
    } finally {
      busy = false;
      emit();
    }
  }

  void resume() {
    if (!busy && !solved && attempt != null && error == null) {
      paused = false;
      clock.start();
      emit();
    }
  }

  Future<void> pause() async {
    paused = true;
    clock.stop();
    emit();
    // A pending action already saves its own acknowledged state.
    if (!busy && attempt != null) {
      try {
        final a = attempt!.withTime(elapsedMs);
        await persist(a, actions, status);
        attempt = a;
      } catch (_) {
        error = 'Could not save paused time. Retry before continuing.';
      }
      emit();
    }
  }

  Future<void> restart() async {
    if (busy || level == null) return;
    busy = true;
    clock.stop();
    emit();
    final previousSubmission = submissionId;
    try {
      final fresh = Attempt.start(level!, const Uuid().v4());
      submissionId = null;
      await persist(fresh, [], 'New attempt');
      attempt = fresh;
      actions = [];
      baseMs = 0;
      clock.reset();
      paused = true;
      error = null;
      status = 'New attempt';
    } catch (_) {
      submissionId = previousSubmission;
      error = 'Could not restart. Your last saved attempt is retained.';
    } finally {
      busy = false;
      emit();
    }
  }

  Future<void> submit() async {
    if (busy || !solved) return;
    busy = true;
    error = null;
    emit();
    try {
      final receipt = await session!.submit({
        'day': day,
        'submission_id': submissionId,
        'actions': actions,
        'elapsed_ms': attempt!.elapsedMs,
      });
      session!.check();
      if (receipt['submission_id'] != submissionId ||
          !const {'accepted', 'duplicate'}.contains(receipt['status'])) {
        throw const FormatException('Invalid receipt');
      }
      status = 'Verified · Published for $day';
      await persist(attempt!, actions, status);
      Map<String, dynamic> refreshed;
      try {
        refreshed = await session!.call('get', {'day': day});
      } catch (_) {
        error = 'Score published. Rankings could not refresh; try again.';
        return;
      }
      session!.check();
      ranking = ((refreshed['leaderboard'] as Map)['entries'] as List)
          .map((r) => Map<String, dynamic>.from(r as Map))
          .toList();
      cached = false;
    } catch (e) {
      error = e is ChallengeFailure && e.code == 'DAILY_CLOSED'
          ? 'This day has closed. Your saved solution stays local.'
          : 'Upload pending. Connect and Retry; submissions close at 00:00 Vietnam time.';
    } finally {
      busy = false;
      emit();
    }
  }

  @override
  void dispose() {
    disposed = true;
    clock.stop();
    super.dispose();
  }
}
