import 'package:flutter/foundation.dart';

import '../data/story_repository.dart';
import '../domain/story.dart';
import '../domain/puzzle.dart';

class StoryViewModel extends ChangeNotifier {
  StoryViewModel(this.repository);
  final StoryRepository repository;
  List<StoryScene> scenes = [];
  Set<String> handled = {};
  StoryCursor? cursor;
  List<Level> _levels = [];
  Set<String> _completed = {};
  bool busy = false;
  bool ready = false;
  bool _disposed = false;
  String? error;
  StoryScene? get current =>
      cursor == null ? null : scenes.firstWhere((s) => s.id == cursor!.scene);
  bool available(StoryScene scene) => scene.available(_levels, _completed);
  List<StoryScene> get pending => scenes
      .where(
        (s) => !s.id.endsWith('I') && available(s) && !handled.contains(s.id),
      )
      .toList();

  void progress(List<Level> levels, Set<String> completed) {
    _levels = levels;
    _completed = Set.of(completed);
  }

  Future<void> initialize() async {
    if (busy || _disposed) return;
    busy = true;
    _notify();
    try {
      scenes = await repository.scenes();
      final saved = await repository.load();
      if (_disposed) return;
      handled = saved.handled.intersection(scenes.map((s) => s.id).toSet());
      final active = saved.cursor;
      cursor =
          active != null &&
              scenes.any(
                (s) =>
                    s.id == active.scene &&
                    const {
                      'game',
                      '13-103',
                      '13-137',
                      '23-159',
                      '23-193',
                      '23-222',
                    }.contains(active.destination) &&
                    available(s) &&
                    active.line >= 0 &&
                    active.line < s.lines.length,
              )
          ? active
          : null;
      error = null;
      ready = true;
    } catch (_) {
      ready = false;
      error = 'Story progress could not be loaded. Your campaign is available. Retry to open the archive.';
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<bool> open(
    String id,
    String destination, {
    bool replay = false,
  }) async {
    if (busy || !ready || _disposed) return false;
    final selected = scenes.where((s) => s.id == id && available(s));
    if (selected.isEmpty || (!replay && handled.contains(id))) return false;
    return _write(handled, StoryCursor(id, 0, destination, replay: replay));
  }

  Future<bool> offerPending() async {
    if (!ready) return false;
    if (cursor != null) return true;
    if (pending.isEmpty) return false;
    return open(pending.first.id, '13-103');
  }

  Future<String?> advance({bool skip = false}) async {
    if (busy || cursor == null || _disposed) return null;
    final active = cursor!;
    final scene = current!;
    if (!skip && active.line + 1 < scene.lines.length) {
      await _write(
        handled,
        StoryCursor(
          active.scene,
          active.line + 1,
          active.destination,
          replay: active.replay,
        ),
      );
      return null;
    }
    final seen = {...handled, active.scene};
    final rest = scenes.where(
      (s) => !s.id.endsWith('I') && available(s) && !seen.contains(s.id),
    );
    final next =
        !active.replay && !active.scene.endsWith('I') && rest.isNotEmpty
        ? StoryCursor(rest.first.id, 0, active.destination)
        : null;
    final saved = await _write(seen, next);
    return saved && next == null ? active.destination : null;
  }

  Future<bool> _write(Set<String> nextHandled, StoryCursor? next) async {
    busy = true;
    _notify();
    try {
      await repository.save(nextHandled, next);
      if (_disposed) return false;
      handled = Set.of(nextHandled);
      cursor = next;
      error = null;
      return true;
    } catch (_) {
      error = 'Your story progress could not be saved. Try Next or Skip again.';
      return false;
    } finally {
      busy = false;
      _notify();
    }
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
