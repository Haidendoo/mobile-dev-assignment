import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/leaderboard_repository.dart';
import '../viewmodels/leaderboard_view_model.dart';
import 'ui_feedback.dart';

const _cream = Color(0xfffff1d2);
const _gold = Color(0xffeacb80);
const _muted = Color(0xffbac8b8);
const _line = Color(0xff42594a);
const _surface = Color(0xef172c23);
const _digits = [FontFeature.tabularFigures()];

class CasualLeaderboard extends StatelessWidget {
  const CasualLeaderboard({
    super.key,
    required this.model,
    required this.level,
    required this.version,
    required this.onAction,
    this.levelName = '',
  });
  final LeaderboardViewModel model;
  final String level, levelName;
  final int version;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final board = model.board;
      final cached =
          model.status == 'Offline' || model.status == 'Unable to refresh';
      final updated = board?.updated.toLocal();
      final timestamp = updated == null
          ? null
          : '${updated.hour.toString().padLeft(2, '0')}:${updated.minute.toString().padLeft(2, '0')}';
      return Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            'assets/figma/scenes/c3989c9a-bad1-4176-aebe-20276500a128.svg',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xf2101e19), Color(0xd9101e19)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Leaderboard',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'CormorantGaramond',
                                fontSize: 32,
                                height: 1.05,
                                fontWeight: FontWeight.w700,
                                color: _cream,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Casual · Unverified',
                              style: TextStyle(fontSize: 11, color: _muted),
                            ),
                          ],
                        ),
                      ),
                      _Action(
                        label: 'Choose level',
                        icon: Icons.grid_view_rounded,
                        onTap: () => onAction('Choose level'),
                        primary: true,
                      ),
                      const SizedBox(width: 8),
                      _Action(
                        label: 'Refresh',
                        icon: Icons.refresh_rounded,
                        onTap: () => onAction('Retry'),
                      ),
                      const SizedBox(width: 8),
                      _Action(
                        label: 'Menu',
                        icon: Icons.menu_rounded,
                        onTap: () => onAction('Menu'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: (constraints.maxWidth * .29).clamp(164, 240),
                            child: _PersonalCard(
                              model: model,
                              level: level,
                              levelName: levelName,
                              version: version,
                              cached: cached,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _Panel(
                              child: board != null && board.entries.isNotEmpty
                                  ? _Scores(entries: board.entries)
                                  : _EmptyScores(status: model.status),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        cached ? Icons.cloud_off_rounded : Icons.info_outline,
                        size: 14,
                        color: cached ? _gold : _muted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          cached
                              ? board == null
                                    ? 'Connect to load this level.'
                                    : 'Saved rankings · Refresh when online'
                              : 'Fewest steps first · Time breaks ties',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: _muted),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        cached
                            ? '${model.status}${timestamp == null ? '' : ' · Saved $timestamp'}'
                            : timestamp == null
                            ? model.status == 'Loading'
                                  ? 'Connecting…'
                                  : 'Live rankings'
                            : 'Updated $timestamp',
                        style: TextStyle(
                          fontSize: 11,
                          color: cached ? _gold : _muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: UiFeedback.wrap(context, onTap),
    icon: Icon(icon, size: 18),
    label: Text(label),
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      foregroundColor: primary ? const Color(0xff172c23) : _cream,
      backgroundColor: primary ? _gold : _surface,
      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: primary ? const Color(0xffffe4a5) : _line),
      ),
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _line),
    ),
    child: child,
  );
}

class _PersonalCard extends StatelessWidget {
  const _PersonalCard({
    required this.model,
    required this.level,
    required this.levelName,
    required this.version,
    required this.cached,
  });
  final LeaderboardViewModel model;
  final String level, levelName;
  final int version;
  final bool cached;

  @override
  Widget build(BuildContext context) {
    final best = cached ? null : model.personalBest;
    final stats = cached ? null : model.activity;
    return _Panel(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$level / v$version',
              style: const TextStyle(
                color: _gold,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: .8,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              levelName.isEmpty ? 'Forest trail' : levelName,
              style: const TextStyle(
                fontFamily: 'CormorantGaramond',
                fontSize: 25,
                height: 1.05,
                color: _cream,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: _line),
            ),
            const Text(
              'YOUR ONLINE BEST',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 1,
                color: _muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (best != null) ...[
              Text(
                '${best.steps} steps',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: _gold,
                  fontFeatures: _digits,
                ),
              ),
              Text(
                _duration(best.elapsedMs),
                style: const TextStyle(
                  fontSize: 13,
                  color: _cream,
                  fontFeatures: _digits,
                ),
              ),
            ] else
              Text(
                cached
                    ? 'Go online to see your best.'
                    : model.insightsLoading || model.status == 'Loading'
                    ? 'Checking your best…'
                    : model.personalUnavailable
                    ? 'Unavailable · Try Refresh'
                    : 'Your next finish starts here.',
                style: const TextStyle(
                  fontSize: 12,
                  color: _cream,
                  height: 1.4,
                ),
              ),
            if (stats != null) ...[
              const SizedBox(height: 16),
              Text(
                '${stats.players} players · ${stats.finishes} finishes',
                style: const TextStyle(fontSize: 11, color: _muted),
              ),
            ] else if (!cached && model.statsUnavailable) ...[
              const SizedBox(height: 12),
              const Text(
                'Level activity unavailable',
                style: TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Scores extends StatelessWidget {
  const _Scores({required this.entries});
  final List<RankedScore> entries;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final stepsWidth = 50.0 * scale;
    final timeWidth = 76.0 * scale;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: DefaultTextStyle(
            style: const TextStyle(
              fontFamily: 'DMSans',
              fontSize: 10,
              letterSpacing: .7,
              fontWeight: FontWeight.w700,
              color: _muted,
            ),
            child: Row(
              children: [
                const Expanded(child: Text('TOP 20 · PLAYERS')),
                SizedBox(
                  width: stepsWidth,
                  child: const Text('STEPS', textAlign: TextAlign.right),
                ),
                SizedBox(
                  width: timeWidth,
                  child: const Text('TIME', textAlign: TextAlign.right),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: _line),
        Expanded(
          child: Scrollbar(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 5),
              itemBuilder: (context, index) {
                final score = entries[index];
                final leading = score.rank == 1;
                return Semantics(
                  label:
                      'Rank ${score.rank}, ${score.name}, ${score.steps} steps, ${_duration(score.elapsedMs)}',
                  excludeSemantics: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: leading
                          ? const Color(0xff304432)
                          : const Color(0xff20362b),
                      borderRadius: BorderRadius.circular(10),
                      border: leading
                          ? Border.all(color: const Color(0xff87764d))
                          : null,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: leading ? _gold : const Color(0xff2e4738),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${score.rank}',
                            style: TextStyle(
                              color: leading ? const Color(0xff172c23) : _cream,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              fontFeatures: _digits,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            score.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _cream,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: stepsWidth,
                          child: Text(
                            '${score.steps}',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: leading ? _gold : _cream,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              fontFeatures: _digits,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: timeWidth,
                          child: Text(
                            _duration(score.elapsedMs),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 11,
                              fontFeatures: _digits,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyScores extends StatelessWidget {
  const _EmptyScores({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final (icon, title, body) = switch (status) {
      'Loading' => (
        Icons.hourglass_empty_rounded,
        'Loading scores',
        'Finding this trail’s best finishes…',
      ),
      'No scores yet' => (
        Icons.emoji_events_outlined,
        'A place for your first win',
        'No scores yet. Finish this level and publish your result.',
      ),
      'Offline' => (
        Icons.cloud_off_rounded,
        'You’re offline',
        'No saved rankings for this level. Connect and tap Refresh.',
      ),
      _ => (
        Icons.refresh_rounded,
        'Couldn’t load the scores',
        'Your progress is safe. Tap Refresh to try again.',
      ),
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 30, color: _gold),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'CormorantGaramond',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: _cream,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: _muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

String _duration(int ms) {
  if (ms < 60000) return '${(ms / 1000).toStringAsFixed(3)} s';
  final minutes = ms ~/ 60000;
  final seconds = ((ms % 60000) / 1000).toStringAsFixed(3).padLeft(6, '0');
  return '$minutes:$seconds';
}
