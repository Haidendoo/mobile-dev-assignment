import 'package:material_ui/material_ui.dart';

import '../domain/puzzle.dart';
import 'ui_feedback.dart';

/// Reveals the result above the completed board instead of replacing the scene.
class CampaignResult extends StatelessWidget {
  const CampaignResult({
    super.key,
    required this.level,
    required this.attempt,
    required this.elapsed,
    required this.personalBest,
    required this.status,
    required this.retryable,
    required this.nextAction,
    required this.onAction,
    required this.onRetry,
  });
  final Level level;
  final Attempt attempt;
  final String elapsed, status, nextAction;
  final bool personalBest, retryable;
  final ValueChanged<String> onAction;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) => IgnorePointer(
      ignoring: value < 1,
      child: Opacity(
        opacity: value,
        child: Stack(
          children: [
            const Positioned.fill(
              child: ModalBarrier(dismissible: false, color: Color(0x99091711)),
            ),
            Center(
              child: Transform.scale(scale: .96 + .04 * value, child: child),
            ),
          ],
        ),
      ),
    ),
    child: Semantics(
      scopesRoute: true,
      namesRoute: true,
      label: 'Level clear',
      explicitChildNodes: true,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Material(
            key: const ValueKey('campaign-result-card'),
            color: const Color(0xff172c23),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xff8b9b6c)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ExcludeSemantics(
                    child: Text(
                      'Level clear',
                      style: TextStyle(
                        fontFamily: 'CormorantGaramond',
                        fontSize: 36,
                        height: 1.1,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${level.id} · ${level.name}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${attempt.steps} steps · $elapsed',
                    style: const TextStyle(fontSize: 20),
                  ),
                  if (personalBest)
                    const Text(
                      '★ Personal best',
                      style: TextStyle(color: Color(0xffe8c982)),
                    ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 52,
                    child: Center(
                      child: retryable
                          ? TextButton(
                              onPressed: UiFeedback.wrap(context, onRetry),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                              ),
                              child: Text(
                                status,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.15,
                                ),
                              ),
                            )
                          : Text(
                              status,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.15,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton(
                            onPressed: UiFeedback.wrap(
                              context,
                              () => onAction(nextAction),
                            ),
                            child: Text(nextAction),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: UiFeedback.wrap(
                              context,
                              () => onAction('Replay'),
                            ),
                            child: const Text('Replay'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: UiFeedback.wrap(
                              context,
                              () => onAction('Levels'),
                            ),
                            child: const Text('Levels'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
