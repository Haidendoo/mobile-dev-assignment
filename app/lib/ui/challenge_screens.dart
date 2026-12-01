import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/puzzle.dart';
import '../viewmodels/challenge_view_model.dart';
import '../viewmodels/challenge_play_view_model.dart';
import 'figma_board.dart';
import 'figma_dialog.dart';
import 'figma_scene.dart';

class ChallengeScreens extends StatefulWidget {
  const ChallengeScreens({
    super.key,
    required this.page,
    required this.model,
    required this.levels,
    required this.onAction,
    required this.onRoom,
    required this.onPlay,
  });
  final String page;
  final ChallengeViewModel model;
  final List<Level> levels;
  final ValueChanged<String> onAction;
  final VoidCallback onRoom, onPlay;
  @override
  State<ChallengeScreens> createState() => _ChallengeScreensState();
}

class _ChallengeScreensState extends State<ChallengeScreens> {
  final _code = TextEditingController();
  String _level = 'L01';
  ChallengeViewModel get vm => widget.model;
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (await vm.create(
          widget.levels.firstWhere((level) => level.id == _level),
        ) &&
        mounted) {
      widget.onRoom();
    }
  }

  Future<void> _join() async {
    if (await vm.join(_code.text) && mounted) widget.onRoom();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: vm,
    builder: (context, _) {
      if (widget.page == 'challenge-room') return _room();
      if (widget.page == '13-1408') {
        return FigmaScene(
          scene: widget.page,
          onAction: (action) =>
              action == 'Join' ? unawaited(_join()) : widget.onAction(action),
          hidden: const {'24:14590'},
          enabled: {'Join': !vm.busy},
          text: {
            '13:1413': vm.busy
                ? 'Joining…'
                : vm.error ?? 'Enter the eight-character invite code.',
          },
          replacements: {
            '13:1464': TextField(
              controller: _code,
              maxLength: 8,
              textCapitalization: TextCapitalization.characters,
              enabled: !vm.busy,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Invite code',
                counterText: '',
              ),
              onSubmitted: (_) => _join(),
            ),
          },
        );
      }
      if (widget.page == '13-1402') {
        return Stack(
          children: [
            FigmaScene(
              scene: widget.page,
              onAction: widget.onAction,
              hidden: const {'13:1460', '25:8782'},
              text: {
                '13:1407': vm.busy
                    ? 'Creating room…'
                    : vm.error ?? 'Both players solve the same puzzle.',
              },
            ),
            _panel(
              Alignment.centerRight,
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _level,
                    decoration: const InputDecoration(labelText: 'Puzzle'),
                    items: widget.levels
                        .where((l) => l.chapter == 1)
                        .map(
                          (l) => DropdownMenuItem(
                            value: l.id,
                            child: Text(
                              '${l.id} · ${l.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: vm.busy
                        ? null
                        : (value) => setState(() => _level = value!),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: vm.busy ? null : _create,
                    child: const Text('Create room'),
                  ),
                ],
              ),
            ),
          ],
        );
      }
      return Stack(
        children: [
          FigmaScene(
            scene: '24-14562',
            onAction: widget.onAction,
            hidden: const {'24:14569', '24:14571'},
            text: {
              '24:14566': vm.busy
                  ? 'Loading rooms…'
                  : vm.error ??
                        (vm.rooms.isEmpty
                            ? 'No rooms yet. Create or join a room.'
                            : vm.stale
                            ? 'Saved rooms · Refresh when connected'
                            : 'Your challenge rooms'),
            },
          ),
          _panel(
            Alignment.centerRight,
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(vm.stale ? 'Saved rooms' : 'My Rooms'),
                    ),
                    TextButton(
                      onPressed: vm.busy ? null : () => vm.refresh(),
                      child: const Text('Refresh'),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final room in vm.rooms)
                        ListTile(
                          title: Text(
                            '${room['level_id']} · ${room['status']}',
                          ),
                          subtitle: Text('${room['outcome']}'),
                          onTap: vm.busy
                              ? null
                              : () async {
                                  if (await vm.select(
                                        room['room_id'] as String,
                                      ) &&
                                      mounted) {
                                    widget.onRoom();
                                  }
                                },
                        ),
                      if (vm.nextCursor != null)
                        TextButton(
                          onPressed: vm.busy
                              ? null
                              : () => vm.refresh(more: true),
                          child: const Text('Load more'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _panel(Alignment alignment, Widget child) => Align(
    alignment: alignment,
    child: FractionallySizedBox(
      widthFactor: .49,
      heightFactor: .84,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          color: const Color(0xf2172c23),
          borderRadius: BorderRadius.circular(12),
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    ),
  );

  Widget _room() {
    final room = vm.room;
    if (room == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(vm.error ?? 'Open a room from My Rooms.'),
            TextButton(
              onPressed: () => widget.onAction('My Rooms'),
              child: const Text('My Rooms'),
            ),
          ],
        ),
      );
    }
    final active = room['status'] == 'active';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 650),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${room['level_id']} · ${room['status']}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (room['invite_code'] != null)
                Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        'Invite code · ${room['invite_code']}',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy invite code',
                      icon: const Icon(Icons.copy),
                      onPressed: () => Clipboard.setData(
                        ClipboardData(text: room['invite_code'] as String),
                      ),
                    ),
                  ],
                ),
              Text(
                vm.stale
                    ? 'Saved snapshot · reconnect to confirm the current result'
                    : 'Server outcome · ${room['outcome']}',
              ),
              Text(
                'Deadline · ${room['play_deadline'] ?? room['join_deadline']}',
              ),
              for (final player in (room['participants'] as List))
                Text(
                  '${player['role']} · ${player['display_name']} · ${player['verified_steps'] ?? player['state']}',
                ),
              if (vm.error != null) Text(vm.error!),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (active ||
                      const {'completed', 'expired'}.contains(room['status']))
                    FilledButton(
                      onPressed: vm.busy ? null : widget.onPlay,
                      child: Text(
                        active ? 'Open puzzle' : 'Review saved attempt',
                      ),
                    ),
                  OutlinedButton(
                    onPressed: vm.busy
                        ? null
                        : () => vm.select(room['room_id'] as String),
                    child: const Text('Refresh'),
                  ),
                  if (room['status'] == 'waiting' &&
                      room['invite_code'] != null)
                    OutlinedButton(
                      onPressed: vm.busy ? null : () => vm.cancel(),
                      child: const Text('Cancel room'),
                    ),
                  TextButton(
                    onPressed: () => widget.onAction('My Rooms'),
                    child: const Text('My Rooms'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChallengePlay extends StatelessWidget {
  const ChallengePlay({
    super.key,
    required this.model,
    required this.onBack,
    required this.onSubmit,
    required this.onRestart,
  });
  final ChallengePlayViewModel model;
  final VoidCallback onBack, onSubmit, onRestart;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final vm = model;
      if (vm.attempt == null) {
        return FigmaDialog(
          title: 'Challenge unavailable',
          body: vm.error ?? 'Loading saved attempt…',
          action: 'Retry',
          onConfirm: vm.initialize,
          onCancel: onBack,
          enabled: !vm.busy,
        );
      }
      if (!vm.session.isCurrent()) {
        return FigmaDialog(
          title: 'Account changed',
          body: 'Sign in with the original account to continue this challenge.',
          action: 'My Rooms',
          onConfirm: onBack,
          onCancel: onBack,
        );
      }
      return Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: FigmaBoard(
                key: ValueKey(vm.attempt!.id),
                level: vm.level,
                board: vm.attempt!.board,
                animate: !vm.paused || vm.solved,
                onMove: (direction) => unawaited(vm.move(direction)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Challenge · ${vm.level.id}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      '${vm.attempt!.steps} steps · ${vm.elapsedMs ~/ 1000}s',
                    ),
                    if (vm.solved)
                      Text(switch (vm.state) {
                        'synced' =>
                          'Verified · ${vm.receipt?['outcome'] ?? 'pending'}',
                        'rejected' => 'Submission rejected',
                        _ => 'Solved locally · pending verification',
                      })
                    else
                      Text(vm.paused ? 'Paused' : 'Swipe the board to move'),
                    if (vm.error != null) Text(vm.error!),
                    const SizedBox(height: 10),
                    if (vm.solved && vm.state == 'pending')
                      FilledButton(
                        onPressed: vm.busy ? null : onSubmit,
                        child: const Text('Verify result'),
                      ),
                    if (!vm.solved)
                      FilledButton(
                        onPressed: vm.busy
                            ? null
                            : vm.paused
                            ? vm.resume
                            : vm.pause,
                        child: Text(vm.paused ? 'Resume' : 'Pause'),
                      ),
                    if (!vm.solved)
                      OutlinedButton(
                        onPressed:
                            vm.busy || vm.paused || vm.attempt!.history.isEmpty
                            ? null
                            : vm.undo,
                        child: const Text('Undo'),
                      ),
                    if (vm.state == 'playing' || vm.state == 'rejected')
                      OutlinedButton(
                        onPressed: vm.busy ? null : onRestart,
                        child: const Text('Restart'),
                      ),
                    TextButton(
                      onPressed: vm.busy ? null : onBack,
                      child: const Text('Back to room'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
