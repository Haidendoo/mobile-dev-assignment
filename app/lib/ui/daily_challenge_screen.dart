import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../viewmodels/daily_view_model.dart';
import 'campaign_stage.dart';
import 'game_menu_panel.dart';
import 'game_swipe_surface.dart';
import 'figma_dialog.dart';
import 'ui_feedback.dart';

class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({
    super.key,
    required this.model,
    required this.onBack,
    this.onMusic,
  });
  final DailyViewModel model;
  final VoidCallback onBack;
  final ValueChanged<bool>? onMusic;
  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen>
    with WidgetsBindingObserver {
  DailyViewModel get vm => widget.model;
  bool scores = false;
  Timer? timer;
  Timer? rollover;
  String? scheduledContext;
  bool foreground = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    vm.addListener(audio);
    unawaited(vm.load());
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !vm.paused) setState(() {});
    });
  }

  void audio() {
    widget.onMusic?.call(!vm.paused || vm.solved);
    final stamp = vm.context?['server_now'] as String?;
    final end = vm.context?['closes_at'] as String?;
    if (foreground &&
        stamp != null &&
        end != null &&
        stamp != scheduledContext &&
        !vm.closed &&
        !vm.cached) {
      scheduledContext = stamp;
      rollover?.cancel();
      final wait = DateTime.parse(end).difference(DateTime.parse(stamp));
      rollover = Timer(
        wait.isNegative
            ? const Duration(seconds: 1)
            : wait + const Duration(seconds: 1),
        () {
          if (mounted && foreground) unawaited(reload());
        },
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground) {
      rollover?.cancel();
      scheduledContext = null;
      unawaited(vm.pause());
    } else {
      audio();
      unawaited(reload());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    rollover?.cancel();
    vm.removeListener(audio);
    vm.dispose();
    super.dispose();
  }

  Future<void> leave() async {
    await vm.pause();
    if (mounted) widget.onBack();
  }

  Future<void> reload() async {
    await vm.pause();
    await vm.load();
  }

  Future<void> chooseDay() async {
    await vm.pause();
    if (!mounted) return;
    final last = DateTime.parse(vm.context!['server_day'] as String);
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(vm.day),
      firstDate: DateTime(2026, 12, 9),
      lastDate: last,
    );
    if (selected != null) {
      await vm.load(selectedDay: selected.toIso8601String().substring(0, 10));
    }
  }

  Future<void> restart() async {
    await vm.pause();
    if (!mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => FigmaDialog(
        title: 'Restart daily puzzle?',
        body: 'This resets today’s attempt. Your published best remains on the daily leaderboard.',
        action: 'Restart',
        onConfirm: () => Navigator.pop(ctx, true),
        onCancel: () => Navigator.pop(ctx, false),
      ),
    );
    if (yes == true) await vm.restart();
  }

  Widget button(String label, VoidCallback? action) => TextButton(
    onPressed: UiFeedback.wrap(context, action),
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    child: Text(label),
  );
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: vm,
    builder: (context, _) {
      if (vm.loading) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Loading daily challenge…'),
              button('Menu', () => unawaited(leave())),
            ],
          ),
        );
      }
      if (vm.level == null || vm.attempt == null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(vm.error ?? 'Daily challenge unavailable'),
              button('Retry', () => unawaited(reload())),
              button('Menu', () => unawaited(leave())),
            ],
          ),
        );
      }
      final elapsed = vm.elapsedMs ~/ 1000;
      if (scores) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Daily leaderboard · ${vm.day}',
                  style: const TextStyle(
                    fontSize: 22,
                    color: Color(0xffeacb80),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    button('Choose day', () => unawaited(chooseDay())),
                    button('Puzzle', () => setState(() => scores = false)),
                    button(
                      'Refresh',
                      vm.busy ? null : () => unawaited(reload()),
                    ),
                    button('Menu', () => unawaited(leave())),
                  ],
                ),
                const Text(
                  'Verified steps · Fewest steps, then active time · Resets 00:00 Vietnam time',
                ),
                if (vm.cached)
                  const Text('Saved leaderboard · Connect to refresh'),
                Expanded(
                  child: vm.ranking.isEmpty
                      ? const Center(
                          child: Text(
                            'No scores for this day yet. Be the first to finish!',
                          ),
                        )
                      : ListView.separated(
                          itemCount: vm.ranking.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, i) {
                            final row = vm.ranking[i];
                            return ListTile(
                              leading: CircleAvatar(
                                child: Text('${row['rank']}'),
                              ),
                              title: Text('${row['display_name']}'),
                              trailing: Text(
                                '${row['steps']} steps · ${((row['elapsed_ms'] as num) / 1000).toStringAsFixed(3)} s',
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      }
      final overlay = vm.paused || vm.solved || vm.error != null;
      return Stack(
        children: [
          ExcludeSemantics(
            excluding: overlay,
            child: GameSwipeSurface(
              enabled: !overlay && !vm.busy,
              playTop: CampaignStage.mapTop,
              onMove: (d) => unawaited(vm.change(d)),
              child: CampaignStage(
                level: vm.level!,
                attempt: vm.attempt!,
                elapsed:
                    '${elapsed ~/ 60}:${(elapsed % 60).toString().padLeft(2, '0')}',
                busy: vm.busy,
                paused: vm.paused,
                modeLabel: 'DAILY ${vm.day}',
                onMove: (d) => unawaited(vm.change(d)),
                onAction: (a) {
                  if (a == 'Pause') {
                    unawaited(vm.pause());
                  } else if (a == 'Undo') {
                    unawaited(vm.change(null));
                  } else if (a == 'Restart') {
                    unawaited(restart());
                  }
                },
              ),
            ),
          ),
          if (overlay)
            Positioned.fill(
              child: GameMenuPanel(
                title: vm.solved ? 'Daily complete' : 'Paused',
                subtitle: 'Daily Challenge · ${vm.day}',
                contextLabel: vm.solved
                    ? null
                    : 'DAILY · RESETS 00:00 VIETNAM TIME',
                steps: vm.attempt!.steps,
                elapsed:
                    '${elapsed ~/ 60}:${(elapsed % 60).toString().padLeft(2, '0')}',
                busy: vm.busy,
                complete: vm.solved,
                message:
                    !vm.solved && vm.error == null && !vm.cached && !vm.closed
                    ? null
                    : [
                        vm.error ?? vm.status,
                        if (vm.cached) 'Offline · Saved daily puzzle',
                        if (vm.closed)
                          'Archived day · New submissions are closed',
                      ].join('\n'),
                actions: [
                  if (!vm.solved && vm.error == null)
                    GameMenuAction(
                      'Resume',
                      Icons.play_arrow_rounded,
                      vm.resume,
                      primary: true,
                    ),
                  if (vm.solved && !vm.closed)
                    GameMenuAction(
                      'Submit / Retry',
                      Icons.cloud_upload_outlined,
                      () => unawaited(vm.submit()),
                      primary: true,
                    ),
                  GameMenuAction(
                    'Restart',
                    Icons.restart_alt,
                    () => unawaited(restart()),
                    destructive: true,
                  ),
                  GameMenuAction(
                    'Menu',
                    Icons.home_outlined,
                    () => unawaited(leave()),
                  ),
                  GameMenuAction(
                    'Daily leaderboard',
                    Icons.leaderboard_outlined,
                    () => setState(() => scores = true),
                  ),
                  if (vm.error != null || vm.cached || vm.closed)
                    GameMenuAction(
                      'Load today / Retry',
                      Icons.refresh,
                      () => unawaited(reload()),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
