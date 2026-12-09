import 'package:material_ui/material_ui.dart';

import 'ui_feedback.dart';

class GameMenuAction {
  const GameMenuAction(
    this.label,
    this.icon,
    this.onPressed, {
    this.primary = false,
    this.destructive = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary, destructive;
}

/// A readable, scrollable game overlay shared by all three play modes.
class GameMenuPanel extends StatelessWidget {
  const GameMenuPanel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.steps,
    required this.elapsed,
    required this.actions,
    this.message,
    this.contextLabel,
    this.busy = false,
    this.complete = false,
  });
  final String title, subtitle, elapsed;
  final int steps;
  final String? message, contextLabel;
  final List<GameMenuAction> actions;
  final bool busy, complete;

  Widget action(BuildContext context, GameMenuAction item) {
    final foreground = item.primary
        ? const Color(0xff14251c)
        : item.destructive
        ? const Color(0xffffceab)
        : const Color(0xfffff1d2);
    final style = OutlinedButton.styleFrom(
      foregroundColor: foreground,
      backgroundColor: item.primary
          ? const Color(0xffeacb80)
          : const Color(0xff243d31),
      side: BorderSide(
        color: item.primary ? const Color(0xfffde6ab) : const Color(0xff52715b),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
    final activate = UiFeedback.wrap(context, busy ? null : item.onPressed);
    final icon = Icon(item.icon, size: 22);
    final label = Text(item.label, textAlign: TextAlign.center);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: item.primary
          ? FilledButton.icon(
              onPressed: activate,
              icon: icon,
              label: label,
              style: style,
            )
          : OutlinedButton.icon(
              onPressed: activate,
              icon: icon,
              label: label,
              style: style,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = actions.where((a) => a.primary).toList();
    final secondary = actions.where((a) => !a.primary).toList();
    return Stack(
      fit: StackFit.expand,
      children: [
        const ModalBarrier(dismissible: false, color: Color(0xbf081810)),
        SafeArea(
          minimum: const EdgeInsets.all(12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Material(
                color: const Color(0xff172c23),
                elevation: 12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xff8b9b6c)),
                ),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (contextLabel != null) ...[
                        Text(
                          contextLabel!,
                          style: const TextStyle(
                            fontSize: 11,
                            letterSpacing: 1,
                            color: Color(0xffbecdb8),
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      Row(
                        children: [
                          Icon(
                            complete
                                ? Icons.check_circle_outline
                                : Icons.pause_circle_outline,
                            color: const Color(0xffeacb80),
                            size: 30,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontFamily: 'CormorantGaramond',
                                fontSize: 32,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                color: Color(0xfffff1d2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xffc5d0b2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 20,
                        runSpacing: 6,
                        children: [
                          Text(
                            '$steps steps',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xffeacb80),
                            ),
                          ),
                          Text(
                            elapsed,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xffeacb80),
                            ),
                          ),
                        ],
                      ),
                      if (message != null && message!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          message!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xffc5d0b2),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (busy) ...[
                        const LinearProgressIndicator(),
                        const SizedBox(height: 10),
                      ],
                      for (final item in primary) ...[
                        action(context, item),
                        const SizedBox(height: 10),
                      ],
                      LayoutBuilder(
                        builder: (context, bounds) {
                          final columns = bounds.maxWidth < 340 ? 1 : 2;
                          final width =
                              (bounds.maxWidth - (columns - 1) * 10) / columns;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (var i = 0; i < secondary.length; i++)
                                SizedBox(
                                  width:
                                      columns == 2 &&
                                          secondary.length.isOdd &&
                                          i == secondary.length - 1
                                      ? bounds.maxWidth
                                      : width,
                                  child: action(context, secondary[i]),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
