import 'ui_feedback.dart';

import 'package:material_ui/material_ui.dart';

import '../viewmodels/story_view_model.dart';
import 'figma_dialog.dart';
import 'figma_scene.dart';
import 'figma_scenes.g.dart';

class StoryScreen extends StatelessWidget {
  const StoryScreen({
    super.key,
    required this.model,
    required this.onNext,
    required this.onSkip,
  });
  final StoryViewModel model;
  final VoidCallback onNext, onSkip;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final scene = model.current!;
      final cursor = model.cursor!;
      final line = scene.lines[cursor.line];
      final backgroundScene = ['23-159', '23-193', '23-222'][scene.chapter - 1];
      final layers = figmaScenes[backgroundScene]['children'] as List;
      return Stack(
        children: [
          FigmaScene(
            scene: backgroundScene,
            onAction: (_) {},
            hidden: {
              for (final layer in layers)
                if (layer['id'] != scene.background) layer['id'] as String,
            },
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FigmaDialog(
                maxWidth: 560,
                title: scene.title,
                body:
                    '${line.speaker} · ${cursor.line + 1}/${scene.lines.length}\n\n${line.text}${model.error == null ? '' : '\n\n${model.error}'}',
                action: cursor.line + 1 == scene.lines.length
                    ? 'Finish'
                    : 'Next',
                cancelLabel: 'Skip',
                enabled: !model.busy,
                onConfirm: onNext,
                onCancel: onSkip,
              ),
            ),
          ),
        ],
      );
    },
  );
}

class StoryArchive extends StatelessWidget {
  const StoryArchive({
    super.key,
    required this.model,
    required this.onAction,
    required this.onReplay,
  });
  final StoryViewModel model;
  final ValueChanged<String> onAction, onReplay;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      if (!model.ready) {
        return FigmaDialog(
          title: 'Story unavailable',
          body: model.error ?? 'Retry to load story progress.',
          action: 'Retry',
          enabled: !model.busy,
          onConfirm: model.initialize,
          onCancel: () => onAction('World Map'),
        );
      }
      final ending = model.scenes.firstWhere((s) => s.id == 'ST-END');
      final scenes = model.scenes
          .where((s) => s.id != 'ST-END' && s.id != 'ST-01I')
          .toList();
      return Stack(
        children: [
          FigmaScene(
            scene: '13-137',
            onAction: onAction,
            hidden: const {'23:318'},
            labels: {
              '13:237': model.available(ending)
                  ? 'Evergreen Restored'
                  : 'Ending · Locked',
            },
            text: {
              '13:142': 'Replay scenes unlocked by your campaign progress.',
              '13:238': model.available(ending)
                  ? 'Evergreen Restored'
                  : 'Ending · Locked',
            },
            enabled: {'Ending · Locked': model.available(ending)},
          ),
          Align(
            alignment: const Alignment(.82, 0),
            child: FractionallySizedBox(
              widthFactor: .43,
              heightFactor: .88,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xf2172c23),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListView.separated(
                  padding: const EdgeInsets.all(10),
                  itemCount: scenes.length,
                  separatorBuilder: (_, _) => const Divider(height: 8),
                  itemBuilder: (context, i) {
                    final scene = scenes[i];
                    final available = model.available(scene);
                    return ListTile(
                      title: Text(scene.title),
                      subtitle: Text(
                        available
                            ? model.handled.contains(scene.id)
                                  ? 'Seen · Replay'
                                  : 'Available · Replay'
                            : 'Complete the preceding campaign levels',
                      ),
                      enabled: available && !model.busy,
                      trailing: Icon(
                        available ? Icons.play_arrow : Icons.lock_outline,
                      ),
                      onTap: UiFeedback.wrap(
                        context,
                        available ? () => onReplay(scene.id) : null,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
