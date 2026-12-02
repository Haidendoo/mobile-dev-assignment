import 'package:material_ui/material_ui.dart';

import '../domain/puzzle.dart';

/// Accepts swipes on the scenery as well as the board. Child controls retain taps.
class GameSwipeSurface extends StatefulWidget {
  const GameSwipeSurface({
    super.key,
    required this.child,
    required this.onMove,
    required this.enabled,
    this.playWidth = 1.0,
    this.playTop = 0,
  });
  final Widget child;
  final ValueChanged<Direction> onMove;
  final bool enabled;
  final double playWidth, playTop;
  @override
  State<GameSwipeSurface> createState() => _GameSwipeSurfaceState();
}

class _GameSwipeSurfaceState extends State<GameSwipeSurface> {
  Offset _start = Offset.zero, _delta = Offset.zero;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      return GestureDetector(
        key: const ValueKey('game-swipe-surface'),
        behavior: HitTestBehavior.translucent,
        onPanDown: widget.enabled
            ? (d) {
                _start = d.localPosition;
                _delta = Offset.zero;
              }
            : null,
        onPanStart: widget.enabled
            ? (d) => _delta = d.localPosition - _start
            : null,
        onPanUpdate: widget.enabled
            ? (d) => _delta = d.localPosition - _start
            : null,
        onPanEnd: widget.enabled
            ? (_) {
                if (_delta.distance < 20 ||
                    _start.dx < 0 ||
                    _start.dx >= size.maxWidth * widget.playWidth ||
                    _start.dy < widget.playTop ||
                    _start.dy > size.maxHeight) {
                  return;
                }
                widget.onMove(
                  _delta.dx.abs() > _delta.dy.abs()
                      ? (_delta.dx > 0 ? Direction.right : Direction.left)
                      : (_delta.dy > 0 ? Direction.down : Direction.up),
                );
              }
            : null,
        child: widget.child,
      );
    },
  );
}
