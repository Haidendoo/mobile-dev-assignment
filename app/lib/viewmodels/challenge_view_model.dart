import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/challenge_repository.dart';
import '../domain/puzzle.dart';

class ChallengeViewModel extends ChangeNotifier {
  ChallengeViewModel(this.repository, this.openSession);
  final ChallengeRepository repository;
  final Future<ChallengeSession?> Function({required bool allowGuest})
  openSession;
  ChallengeSession? session;
  List<Map<String, dynamic>> rooms = [];
  Map<String, dynamic>? room;
  String? nextCursor;
  bool busy = false, stale = false, disposed = false;
  String? error;
  int _request = 0;
  String? get owner => session?.owner;

  void _notify() {
    if (!disposed) notifyListeners();
  }

  Future<bool> _connect({bool allowGuest = false}) async {
    final current = await openSession(allowGuest: allowGuest);
    if (disposed) return false;
    if (current?.owner != session?.owner) {
      rooms = [];
      room = null;
      nextCursor = null;
    }
    session = current;
    return current != null;
  }

  Future<void> refresh({bool more = false}) async {
    if (busy || disposed) return;
    final request = ++_request;
    busy = true;
    error = null;
    _notify();
    try {
      if (!await _connect()) {
        error = 'Create or join a room to start your guest session.';
        return;
      }
      final active = session!;
      final result = await active.call('list_my_challenges', {
        'p_cursor': more ? nextCursor : null,
      });
      active.check();
      if (request != _request || disposed) return;
      rooms = more
          ? [
              ...rooms,
              ...(result['rooms'] as List).cast<Map<String, dynamic>>(),
            ]
          : (result['rooms'] as List).cast<Map<String, dynamic>>();
      nextCursor = result['next_cursor'] as String?;
      stale = false;
    } catch (_) {
      final active = session;
      if (active != null && active.isCurrent()) {
        List<Map<String, dynamic>> saved;
        try {
          saved = await repository.cachedRooms(active.owner);
        } catch (_) {
          saved = [];
        }
        if (request != _request || disposed) return;
        if (active.isCurrent()) {
          rooms = saved;
          stale = true;
        } else {
          rooms = [];
          room = null;
        }
      } else {
        rooms = [];
        room = null;
      }
      error = 'Could not refresh rooms. Saved rooms may be out of date.';
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<bool> create(Level level) => _operation(() async {
    if (!await _connect(allowGuest: true)) {
      throw const ChallengeFailure('AUTH_REQUIRED');
    }
    final active = session!;
    final key = 'challenge/create/${active.owner}';
    var pending = await repository.read(key);
    if (pending != null &&
        pending['done'] != true &&
        pending['p_level_id'] != level.id) {
      throw const ChallengeFailure(
        'Retry the pending room for its original level first.',
      );
    }
    if (pending == null || pending['done'] == true) {
      pending = {
        'p_request_id': const Uuid().v4(),
        'p_level_id': level.id,
        'p_level_version': level.version,
      };
      await repository.write(key, pending);
    }
    final payload = {
      for (final entry in pending.entries)
        if (entry.key.startsWith('p_')) entry.key: entry.value,
    };
    final receipt = await active.call('create_challenge', payload);
    active.check();
    await repository.write(key, {
      ...pending,
      'done': false,
      'receipt': receipt,
    });
    await _select(receipt['room_id'] as String);
    await repository.write(key, {...pending, 'done': true, 'receipt': receipt});
  });

  Future<bool> join(String code) => _operation(() async {
    if (!RegExp(r'^[A-Z0-9]{8}$').hasMatch(code.trim().toUpperCase())) {
      throw const ChallengeFailure('Enter an eight-character invite code.');
    }
    if (!await _connect(allowGuest: true)) {
      throw const ChallengeFailure('AUTH_REQUIRED');
    }
    final active = session!;
    final snapshot = await active.call('join_challenge', {
      'p_invite_code': code.trim().toUpperCase(),
    });
    active.check();
    await _remember(snapshot);
  });

  Future<bool> select(String id) => _operation(() async {
    if (!await _connect()) throw const ChallengeFailure('AUTH_REQUIRED');
    await _select(id);
  });

  Future<void> _select(String id) async {
    final active = session!;
    try {
      final snapshot = await active.call('get_challenge_status', {
        'p_room_id': id,
      });
      active.check();
      await _remember(snapshot);
    } catch (error) {
      active.check();
      if (error is ChallengeFailure && error.permanent) rethrow;
      final saved = await repository.read(repository.roomKey(active.owner, id));
      active.check();
      if (saved == null) rethrow;
      room = saved;
      stale = true;
    }
  }

  Future<void> _remember(Map<String, dynamic> snapshot) async {
    final active = session!;
    active.check();
    await repository.write(
      repository.roomKey(active.owner, snapshot['room_id'] as String),
      snapshot,
    );
    active.check();
    room = snapshot;
    stale = false;
  }

  Future<bool> cancel() => _operation(() async {
    final active = session!;
    active.check();
    final snapshot = await active.call('cancel_challenge', {
      'p_room_id': room!['room_id'],
    });
    active.check();
    await _remember(snapshot);
  });

  Future<bool> _operation(Future<void> Function() action) async {
    if (busy || disposed) return false;
    busy = true;
    error = null;
    _notify();
    try {
      await action();
      return !disposed;
    } catch (failure) {
      if (session?.isCurrent() == false) {
        room = null;
        rooms = [];
      }
      error = failure is ChallengeFailure
          ? failure.code.replaceAll('_', ' ')
          : 'Connection unavailable. Retry the same operation.';
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  void accountChanged() {
    _request++;
    room = null;
    rooms = [];
    session = null;
    nextCursor = null;
    error = null;
    stale = false;
    _notify();
  }

  @override
  void dispose() {
    disposed = true;
    _request++;
    super.dispose();
  }
}
