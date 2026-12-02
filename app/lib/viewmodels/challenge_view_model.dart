import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/challenge_repository.dart';
import '../domain/puzzle.dart';

class _StaleChallengeOperation implements Exception {}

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

  void _checkRequest(int request) {
    if (disposed || request != _request) throw _StaleChallengeOperation();
  }

  Future<bool> _connect(int request, {bool allowGuest = false}) async {
    final current = await openSession(allowGuest: allowGuest);
    _checkRequest(request);
    current?.check();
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
      if (!await _connect(request)) {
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
      await repository.cacheRooms(active.owner, rooms);
      _checkRequest(request);
      active.check();
      stale = false;
    } catch (_) {
      if (request != _request || disposed) return;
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
          nextCursor = null;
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
      if (request == _request && !disposed) {
        busy = false;
        _notify();
      }
    }
  }

  Future<bool> create(Level level) => _operation((request) async {
    if (!await _connect(request, allowGuest: true)) {
      throw const ChallengeFailure('AUTH_REQUIRED');
    }
    final active = session!;
    final key = 'challenge/create/${active.owner}';
    var pending = await repository.read(key);
    _checkRequest(request);
    active.check();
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
      _checkRequest(request);
      active.check();
    }
    final payload = {
      for (final entry in pending.entries)
        if (entry.key.startsWith('p_')) entry.key: entry.value,
    };
    final receipt = await active.call('create_challenge', payload);
    _checkRequest(request);
    active.check();
    await repository.write(key, {
      ...pending,
      'done': false,
      'receipt': receipt,
    });
    await _select(receipt['room_id'] as String, request);
    await repository.write(key, {...pending, 'done': true, 'receipt': receipt});
  });

  Future<bool> join(String code) => _operation((request) async {
    if (!RegExp(r'^[A-Z0-9]{8}$').hasMatch(code.trim().toUpperCase())) {
      throw const ChallengeFailure('Enter an eight-character invite code.');
    }
    if (!await _connect(request, allowGuest: true)) {
      throw const ChallengeFailure('AUTH_REQUIRED');
    }
    final active = session!;
    final snapshot = await active.call('join_challenge', {
      'p_invite_code': code.trim().toUpperCase(),
    });
    active.check();
    await _remember(snapshot, request);
  });

  Future<bool> select(String id) => _operation((request) async {
    if (!await _connect(request)) throw const ChallengeFailure('AUTH_REQUIRED');
    await _select(id, request);
  });

  Future<void> _select(String id, int request) async {
    _checkRequest(request);
    final active = session!;
    try {
      final snapshot = await active.call('get_challenge_status', {
        'p_room_id': id,
      });
      active.check();
      await _remember(snapshot, request);
    } catch (error) {
      _checkRequest(request);
      active.check();
      if (error is ChallengeFailure && error.permanent) rethrow;
      final saved = await repository.read(repository.roomKey(active.owner, id));
      _checkRequest(request);
      active.check();
      if (saved == null) rethrow;
      room = saved;
      stale = true;
    }
  }

  Future<void> _remember(Map<String, dynamic> snapshot, int request) async {
    _checkRequest(request);
    final active = session!;
    active.check();
    await repository.cacheRoom(active.owner, snapshot);
    _checkRequest(request);
    active.check();
    room = snapshot;
    stale = false;
  }

  Future<bool> cancel() => _operation((request) async {
    final active = session!;
    active.check();
    final snapshot = await active.call('cancel_challenge', {
      'p_room_id': room!['room_id'],
    });
    active.check();
    await _remember(snapshot, request);
  });

  Future<bool> _operation(Future<void> Function(int) action) async {
    if (busy || disposed) return false;
    final request = ++_request;
    busy = true;
    error = null;
    _notify();
    try {
      await action(request);
      _checkRequest(request);
      return true;
    } catch (failure) {
      if (request != _request || disposed) return false;
      if (session?.isCurrent() == false) {
        room = null;
        rooms = [];
      }
      error = failure is ChallengeFailure
          ? challengeFailureMessage(failure.code)
          : 'Connection unavailable. Retry the same operation.';
      return false;
    } finally {
      if (request == _request && !disposed) {
        busy = false;
        _notify();
      }
    }
  }

  void accountChanged() {
    _request++;
    busy = false;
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
