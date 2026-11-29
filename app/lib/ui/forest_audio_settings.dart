import 'package:material_ui/material_ui.dart';

import '../viewmodels/audio_view_model.dart';
import 'figma_scene.dart';

class ForestAudioSettings extends StatelessWidget {
  const ForestAudioSettings({
    super.key,
    required this.model,
    required this.onAction,
  });
  final AudioViewModel model;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final s = model.settings;
      return Center(
        child: AspectRatio(
          aspectRatio: 800 / 360,
          child: LayoutBuilder(
            builder: (context, bounds) {
              final unit = bounds.maxWidth / 800;
              Widget volume(
                double top,
                String label,
                double value,
                Future<void> Function(double) commit,
              ) => Positioned(
                left: 433 * unit,
                top: top * unit,
                width: 305 * unit,
                height: 52 * unit,
                child: _Volume(label: label, value: value, commit: commit),
              );
              return Stack(
                children: [
                  FigmaScene(
                    scene: '13-1219',
                    onAction: onAction,
                    labels: {
                      '13:1260': 'Music, ${s.music ? 'on' : 'off'}',
                      '13:1265': 'Sound effects, ${s.effects ? 'on' : 'off'}',
                    },
                    hidden: const {'13:1263', '13:1264', '13:1268', '13:1269'},
                    replacements: {
                      '13:1262': _AudioSwitch(enabled: s.music),
                      '13:1267': _AudioSwitch(enabled: s.effects),
                    },
                  ),
                  volume(
                    121,
                    'Music volume',
                    s.musicVolume,
                    (v) => model.update(musicVolume: v),
                  ),
                  volume(186, 'Effects volume', s.effectsVolume, (v) async {
                    await model.update(effectsVolume: v);
                    model.effect('tap');
                  }),
                  if (model.error != null)
                    Positioned(
                      left: 218 * unit,
                      bottom: 36 * unit,
                      child: Text(model.error!),
                    ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}

class _AudioSwitch extends StatelessWidget {
  const _AudioSwitch({required this.enabled});
  final bool enabled;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: enabled ? const Color(0xff3c6b4a) : const Color(0xff314c3e),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0xff63816a)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: enabled ? Alignment.centerRight : Alignment.centerLeft,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 140),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xfffff2d3),
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(dimension: 20),
            ),
          ),
          Align(
            alignment: enabled ? Alignment.centerLeft : Alignment.centerRight,
            child: Text(
              enabled ? 'On' : 'Off',
              style: const TextStyle(
                fontFamily: 'DMSans',
                fontSize: 12,
                color: Color(0xfffff2d3),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Volume extends StatefulWidget {
  const _Volume({
    required this.label,
    required this.value,
    required this.commit,
  });
  final String label;
  final double value;
  final Future<void> Function(double) commit;
  @override
  State<_Volume> createState() => _VolumeState();
}

class _VolumeState extends State<_Volume> {
  double? dragging;
  @override
  Widget build(BuildContext context) {
    final value = dragging ?? widget.value;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xff213b30),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Text(
            '${(value * 100).round()}%',
            style: const TextStyle(color: Color(0xfffff2d3)),
          ),
          Expanded(
            child: Semantics(
              label: widget.label,
              child: Slider(
                value: value,
                divisions: 20,
                activeColor: const Color(0xffe8c982),
                onChanged: (v) => setState(() => dragging = v),
                onChangeEnd: (v) async {
                  await widget.commit(v);
                  if (mounted && dragging == v) setState(() => dragging = null);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
