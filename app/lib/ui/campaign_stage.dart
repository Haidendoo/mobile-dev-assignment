import 'package:material_ui/material_ui.dart';

import '../domain/puzzle.dart';
import 'figma_board.dart';
import 'figma_scene.dart';
import 'figma_scenes.g.dart';
import 'ui_feedback.dart';

/// Largest centered square-cell map beneath a compact toolbar.
class CampaignStage extends StatelessWidget {
  const CampaignStage({
    super.key,
    required this.level,
    required this.attempt,
    required this.elapsed,
    required this.busy,
    required this.paused,
    required this.onMove,
    required this.onAction,
    this.modeLabel = 'LEVEL',
    this.pauseLabel = 'Pause',
  });
  static const toolbarHeight = 56.0;
  static const mapTop = 72.0;
  final Level level;
  final Attempt attempt;
  final String elapsed;
  final String modeLabel, pauseLabel;
  final bool busy, paused;
  final ValueChanged<Direction> onMove;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final scene = ['23-159', '23-193', '23-222'][level.chapter - 1];
    final layers = figmaScenes[scene]['children'] as List;
    final restored = attempt.board.crates.where(level.goals.contains).length;
    Widget counter(String label, String value, double width) => SizedBox(
      width: width,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 9,
              height: 1.1,
              color: Color(0xffc1cfb6),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 18, height: 1.2),
            ),
          ),
        ],
      ),
    );
    Widget button(String label, IconData icon, bool enabled) {
      final activate = UiFeedback.wrap(
        context,
        enabled ? () => onAction(label) : null,
      );
      return SizedBox(
        width: 48,
        height: 48,
        child: Semantics(
          label: label,
          button: true,
          enabled: enabled,
          excludeSemantics: true,
          onTap: activate,
          child: Tooltip(
            message: label,
            child: OutlinedButton(
              onPressed: activate,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: const Color(0xff243d31),
              ),
              child: Icon(icon, size: 22),
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: FigmaScene(
            scene: scene,
            onAction: (_) {},
            hidden: {for (final layer in layers.skip(1)) layer['id'] as String},
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              SizedBox(
                key: const ValueKey('campaign-toolbar'),
                height: toolbarHeight,
                child: Material(
                  color: const Color(0xf2172c23),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                level.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  height: 1.1,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      modeLabel.startsWith('DAILY')
                                          ? modeLabel
                                          : '$modeLabel ${level.id.substring(1)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        height: 1.1,
                                        color: Color(0xffe8c982),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Flexible(
                                    child: Text(
                                      'Swipe to move',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        height: 1.1,
                                        color: Color(0xffc1cfb6),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        counter('Steps', '${attempt.steps}', 52),
                        counter('Time', elapsed, 70),
                        counter(
                          level.chapter == 2
                              ? 'RUNES ALIGNED'
                              : 'ALTARS RESTORED',
                          '$restored / ${level.goals.length}',
                          68,
                        ),
                        const SizedBox(width: 8),
                        button(
                          pauseLabel,
                          paused && pauseLabel == 'Resume'
                              ? Icons.play_arrow
                              : Icons.pause,
                          !busy,
                        ),
                        const SizedBox(width: 6),
                        button(
                          'Undo',
                          Icons.undo,
                          !busy && !paused && attempt.history.isNotEmpty,
                        ),
                        const SizedBox(width: 6),
                        button('Restart', Icons.restart_alt, !busy),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: FigmaBoard(
                  key: ValueKey(attempt.id),
                  padding: 0,
                  handleGestures: false,
                  animate: !paused || level.solved(attempt.board),
                  level: level,
                  board: attempt.board,
                  onMove: onMove,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
