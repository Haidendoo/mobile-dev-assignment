import 'package:material_ui/material_ui.dart';

/// Supplies the user's saved SFX preference to controls, including route dialogs.
class UiFeedback extends InheritedWidget {
  const UiFeedback({super.key, required this.onActivate, required super.child});
  final VoidCallback onActivate;

  static VoidCallback? wrap(BuildContext context, VoidCallback? action) {
    if (action == null) return null;
    return () {
      context.getInheritedWidgetOfExactType<UiFeedback>()?.onActivate();
      action();
    };
  }

  @override
  bool updateShouldNotify(UiFeedback oldWidget) =>
      onActivate != oldWidget.onActivate;
}
