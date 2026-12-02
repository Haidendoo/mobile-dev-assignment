import 'ui_feedback.dart';

import 'package:material_ui/material_ui.dart';

import '../domain/puzzle.dart';
import 'figma_scene.dart';

class LockedChapter extends StatelessWidget {
  const LockedChapter({
    super.key,
    required this.chapter,
    required this.missing,
    required this.requiredCount,
    required this.isPlayable,
    required this.onLevel,
    required this.onWorldMap,
  });

  final int chapter, requiredCount;
  final List<Level> missing;
  final bool Function(int) isPlayable;
  final ValueChanged<Level> onLevel;
  final VoidCallback onWorldMap;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: 800 / 360,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final scale = bounds.maxWidth / 800;
          return Stack(
            children: [
              FigmaScene(
                scene: chapter == 2 ? '13-125' : '13-131',
                onAction: (_) => onWorldMap(),
                hidden: const {'13:130', '13:136', '13:231', '13:233'},
              ),
              Positioned(
                left: 48 * scale,
                right: 48 * scale,
                top: 101 * scale,
                bottom: 16 * scale,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${requiredCount - missing.length}/$requiredCount campaign levels completed. Still missing:',
                      style: const TextStyle(color: Color(0xffc1cfb6)),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Material(
                        color: const Color(0xf2172c23),
                        borderRadius: BorderRadius.circular(8),
                        clipBehavior: Clip.antiAlias,
                        child: Scrollbar(
                          thumbVisibility: true,
                          child: ListView(
                            primary: true,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            children: [
                              for (final level in missing)
                                ListTile(
                                  dense: true,
                                  title: Text('${level.id} — ${level.name}'),
                                  trailing: Icon(
                                    isPlayable(level.chapter)
                                        ? Icons.play_arrow
                                        : Icons.lock_outline,
                                  ),
                                  enabled: isPlayable(level.chapter),
                                  onTap: UiFeedback.wrap(
                                    context,
                                    isPlayable(level.chapter)
                                        ? () => onLevel(level)
                                        : null,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: UiFeedback.wrap(context, onWorldMap),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('World Map'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(140, 48),
                          foregroundColor: const Color(0xfffff1d2),
                          backgroundColor: const Color(0xff1d382d),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class CompletedLevelStar extends StatelessWidget {
  const CompletedLevelStar({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    decoration: BoxDecoration(
      color: const Color(0xff172c23),
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xffe8c982)),
    ),
    child: const Icon(Icons.star_rounded, size: 22, color: Color(0xffe8c982)),
  );
}
