import 'package:material_ui/material_ui.dart';

import '../viewmodels/leaderboard_view_model.dart';
import 'figma_scene.dart';

class CasualLeaderboard extends StatelessWidget {
  const CasualLeaderboard({
    super.key,
    required this.model,
    required this.level,
    required this.version,
    required this.onAction,
  });
  final LeaderboardViewModel model;
  final String level;
  final int version;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final board = model.board;
      final cached =
          model.status == 'Offline' || model.status == 'Unable to refresh';
      final updated = board?.updated
          .toLocal()
          .toIso8601String()
          .substring(0, 16)
          .replaceFirst('T', ' ');
      final detail = switch (model.status) {
        'Loading' => 'Fetching scores…',
        'No scores yet' => 'Be the first to publish a score.',
        _ when updated != null => '${cached ? 'Saved' : 'Updated'} · $updated',
        _ => 'No rankings saved for this level.',
      };
      return Center(
        child: AspectRatio(
          aspectRatio: 800 / 360,
          child: Stack(
            children: [
              FigmaScene(
                scene: '24-14544',
                onAction: onAction,
                text: {
                  '24:14546': 'Casual · Unverified · $level / v$version',
                  '24:14547': model.status,
                  '24:14548': detail,
                  '24:14559': 'Refresh',
                },
                labels: const {'24:14558': 'Refresh'},
              ),
              if (board != null && !cached)
                Align(
                  alignment: const Alignment(-0.79, 0.73),
                  child: FractionallySizedBox(
                    widthFactor: 0.41,
                    child: Text(
                      model.insightsLoading
                          ? 'Loading level activity…'
                          : [
                              if (model.activity case final stats?)
                                'Players: ${stats.players}   ·   Finishes: ${stats.finishes}'
                              else if (model.statsUnavailable)
                                'Level activity unavailable',
                              if (model.personalBest case final best?)
                                'Your online best: ${best.steps} steps · ${(best.elapsedMs / 1000).toStringAsFixed(2)} s'
                              else if (model.personalUnavailable)
                                'Personal best unavailable'
                              else
                                'Your online best: no score yet',
                            ].join('\n'),
                      style: const TextStyle(
                        fontFamily: 'DMSans',
                        color: Color(0xfffff0cd),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              if (board != null && board.entries.isNotEmpty)
                Align(
                  alignment: const Alignment(0.89, 0.45),
                  child: FractionallySizedBox(
                    widthFactor: 0.49,
                    heightFactor: 0.66,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xec172b25),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: board.entries.length,
                        separatorBuilder: (_, _) => const Divider(height: 6),
                        itemBuilder: (context, index) {
                          final score = board.entries[index];
                          return Text(
                            '#${score.rank}   ${score.name}\n${score.steps} steps · ${(score.elapsedMs / 1000).toStringAsFixed(3)} s',
                            style: const TextStyle(
                              fontFamily: 'DMSans',
                              color: Color(0xfffff0cd),
                              fontSize: 14,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
