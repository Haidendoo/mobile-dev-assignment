import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/challenge_repository.dart';
import '../domain/puzzle.dart';

class ChallengePlayViewModel extends ChangeNotifier {
  ChallengePlayViewModel(
    this.repository,
    this.session,
    this.roomId,
    this.level, {
    bool automaticTimer = true,
    this.onEffect,
  }) {
    if (automaticTimer) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => checkpoint());
    }
  }
  final ChallengeRepository repository;
  final ChallengeSession session;
  final String roomId;
  final Level level;
  final void Function(String)? onEffect;
  Attempt? attempt;
  List<Map<String, dynamic>> actions = [];
  String state = 'playing';
  Map<String, dynamic>? receipt;
  Map<String, dynamic>? latestRoom;
  bool outcomeStale = true;
  bool paused = true, busy = false, disposed = false;
  String? error;
  final Stopwatch _clock = Stopwatch();
  Timer? _timer;
  int _base = 0;
  Future<void>? _pending;
  Future<void>? _checkpointDone;
  bool get inputBusy => busy && _checkpointDone == null;
  bool get solved => attempt != null && level.solved(attempt!.board);
  bool get roomClosed => const {
    'completed',
    'expired',
    'canceled',
  }.contains(latestRoom?['status']);
  int get elapsedMs => _base + _clock.elapsedMilliseconds;
  String get outcome {
    final latest = latestRoom?['outcome'] as String?;
    return latest != null && latest != 'pending'
        ? latest
        : receipt?['outcome'] as String? ?? 'pending';
  }

  String get _key => repository.attemptKey(session.owner, roomId);

  Future<void> initialize() => _run(() async {
    session.check();
    final saved = await repository.read(_key);
    var restored = Attempt.start(
      level,
      saved?['attempt_id'] as String? ?? const Uuid().v4(),
    );
    final trace = (saved?['actions'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    if (saved != null && saved['level_key'] != level.key) {
      throw const FormatException('Level changed');
    }
    if (trace.length > 5000) throw const FormatException('Trace too long');
    for (final action in trace) {
      final next = action['type'] == 'undo'
          ? GameRules.undo(level, restored)
          : GameRules.move(
              level,
              restored,
              Direction.fromCode(action['direction'] as String),
            );
      if (next == null) throw const FormatException('Damaged challenge trace');
      restored = next;
    }
    session.check();
    attempt = restored;
    actions = trace;
    _base = saved?['elapsed_ms'] as int? ?? 0;
    state = saved?['state'] as String? ?? 'playing';
    receipt = saved?['receipt'] as Map<String, dynamic>?;
    try {
      latestRoom = await repository.read(
        repository.roomKey(session.owner, roomId),
      );
    } catch (_) {
      // A damaged optional room cache must not hide a valid saved attempt.
      latestRoom = null;
    }
    session.check();
    error = saved?['error'] as String?;
    paused = true;
    await _save(restored, trace, state);
  });

  Future<void> move(Direction direction) => _change({
    'type': 'move',
    'direction': direction.name.substring(0, 1).toUpperCase(),
  });
  Future<void> undo() => _change({'type': 'undo'});

  Future<void> _change(Map<String, dynamic> action) async {
    final checkpoint = _checkpointDone;
    if (checkpoint != null) await checkpoint;
    await _run(() async {
      if (paused ||
          solved ||
          roomClosed ||
          attempt == null ||
          state != 'playing') {
        return;
      }
      session.check();
      if (actions.length >= 5000) {
        await pauseClock();
        error = 'The 5000-action limit was reached. Restart this attempt.';
        return;
      }
      final next = action['type'] == 'undo'
          ? GameRules.undo(level, attempt!)
          : GameRules.move(
              level,
              attempt!,
              Direction.fromCode(action['direction'] as String),
            );
      if (next == null) {
        onEffect?.call('blocked');
        return;
      }
      final trace = [...actions, action];
      final nextState = level.solved(next.board) ? 'pending' : 'playing';
      final pushed = next.board.crates.difference(attempt!.board.crates);
      await _save(next, trace, nextState);
      session.check();
      attempt = next;
      actions = trace;
      state = nextState;
      error = null;
      onEffect?.call(
        solved
            ? 'win'
            : action['type'] == 'undo'
            ? 'undo'
            : pushed.isEmpty
            ? 'walk'
            : 'push1',
      );
      if (!solved &&
          action['type'] != 'undo' &&
          pushed.any(level.goals.contains)) {
        onEffect?.call('target');
      }
      if (solved) {
        _base = elapsedMs;
        _clock
          ..stop()
          ..reset();
        paused = true;
      }
    });
  }

  Future<void> _save(
    Attempt value,
    List<Map<String, dynamic>> trace,
    String status,
  ) => repository.write(_key, {
    'attempt_id': value.id,
    'room_id': roomId,
    'owner_id': session.owner,
    'level_key': level.key,
    'actions': trace,
    'elapsed_ms': elapsedMs,
    'state': status,
    'receipt': receipt,
    'error': error,
  });

  void resume() {
    if (disposed ||
        busy ||
        solved ||
        roomClosed ||
        attempt == null ||
        !session.isCurrent()) {
      return;
    }
    paused = false;
    error = null;
    _clock.start();
    notifyListeners();
  }

  Future<void> pauseClock() async {
    paused = true;
    _clock.stop();
  }

  Future<void> pause() async {
    await pauseClock();
    if (!disposed) notifyListeners();
    await _pending;
    await _run(() async {
      if (attempt != null) await _save(attempt!, actions, state);
    });
  }

  Future<void> checkpoint() async {
    if (paused ||
        busy ||
        disposed ||
        _checkpointDone != null ||
        attempt == null) {
      return;
    }
    final done = Completer<void>();
    _checkpointDone = done.future;
    try {
      await _run(() async {
        if (!paused && attempt != null) await _save(attempt!, actions, state);
      });
    } finally {
      _checkpointDone = null;
      done.complete();
    }
  }

  Future<void> restart() => _run(() async {
    session.check();
    if (roomClosed || state == 'synced' || state == 'pending') return;
    final fresh = Attempt.start(level, const Uuid().v4());
    await repository.write(_key, {
      'attempt_id': fresh.id,
      'room_id': roomId,
      'owner_id': session.owner,
      'level_key': level.key,
      'actions': <Map<String, dynamic>>[],
      'elapsed_ms': 0,
      'state': 'playing',
      'receipt': null,
      'error': null,
    });
    attempt = fresh;
    actions = [];
    state = 'playing';
    receipt = null;
    error = null;
    _base = 0;
    _clock
      ..stop()
      ..reset();
    paused = true;
  });

  Future<void> submit() => _run(() async {
    if (!solved || state != 'pending') return;
    session.check();
    try {
      final response = await session.submit({
        'room_id': roomId,
        'submission_id': attempt!.id,
        'actions': actions,
      });
      session.check();
      if (response['submission_id'] != attempt!.id ||
          !const {'accepted', 'duplicate'}.contains(response['status']) ||
          response['verified_steps'] != attempt!.steps) {
        throw const FormatException('Unexpected receipt');
      }
      // Store ACK and immutable payload together before presenting verification.
      await repository.write(_key, {
        'attempt_id': attempt!.id,
        'room_id': roomId,
        'owner_id': session.owner,
        'level_key': level.key,
        'actions': actions,
        'elapsed_ms': elapsedMs,
        'state': 'synced',
        'receipt': response,
        'error': null,
      });
      session.check();
      receipt = response;
      latestRoom = null;
      outcomeStale = false;
      state = 'synced';
      error = null;
    } on ChallengeFailure catch (failure) {
      session.check();
      error = challengeFailureMessage(failure.code);
      if (failure.permanent) {
        await repository.write(_key, {
          'attempt_id': attempt!.id,
          'room_id': roomId,
          'owner_id': session.owner,
          'level_key': level.key,
          'actions': actions,
          'elapsed_ms': elapsedMs,
          'state': 'rejected',
          'receipt': null,
          'error': error,
        });
        state = 'rejected';
      }
    } catch (_) {
      error =
          'Verification pending. Reconnect and retry with this saved result.';
    }
  });

  Future<void> refreshOutcome() => _run(() async {
    if (state != 'synced') return;
    session.check();
    try {
      final snapshot = await session.call('get_challenge_status', {
        'p_room_id': roomId,
      });
      session.check();
      if (snapshot['room_id'] != roomId ||
          snapshot['level_id'] != level.id ||
          snapshot['level_version'] != level.version) {
        throw const FormatException('Unexpected room status');
      }
      await repository.cacheRoom(session.owner, snapshot);
      session.check();
      latestRoom = snapshot;
      outcomeStale = false;
      error = null;
    } catch (_) {
      session.check();
      outcomeStale = true;
      error = 'Could not refresh the room. Your verified result is kept. Try again when connected.';
    }
  });

  Future<void> _run(Future<void> Function() action) async {
    if (busy || disposed) return;
    busy = true;
    notifyListeners();
    final operation = () async {
      try {
        await action();
      } catch (_) {
        paused = true;
        _clock.stop();
        error = 'Could not complete the operation. Your last saved attempt is kept.';
      } finally {
        busy = false;
        if (!disposed) notifyListeners();
      }
    }();
    _pending = operation;
    await operation;
    _pending = null;
  }

  @override
  void dispose() {
    disposed = true;
    _timer?.cancel();
    _clock.stop();
    super.dispose();
  }
}
