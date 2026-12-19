import 'package:flutter/material.dart';

/// Bottom inset for FABs inside the home shell when [extendBody] draws
/// tab content under the mobile bottom task bar.
class ShellBottomFabInset extends InheritedWidget {
  /// Height of the app [BottomAppBar] / task bar (not the system nav inset).
  final double height;

  const ShellBottomFabInset({
    super.key,
    required this.height,
    required super.child,
  });

  static double of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<ShellBottomFabInset>()
            ?.height ??
        0;
  }

  @override
  bool updateShouldNotify(ShellBottomFabInset oldWidget) =>
      height != oldWidget.height;
}

/// Lifts [child] (typically a FAB) above:
/// 1. the shell bottom task bar (when under [ShellBottomFabInset]), and
/// 2. the device system nav / gesture inset when [MediaQuery.padding] was
///    stripped by a parent [Scaffold] with [Scaffold.extendBody] = true.
class ShellFabPadding extends StatelessWidget {
  final Widget child;

  const ShellFabPadding({super.key, required this.child});

  /// Extra bottom clearance for FABs in the mobile home shell.
  static double clearanceOf(BuildContext context) {
    final shell = ShellBottomFabInset.of(context);
    final paddingBottom = MediaQuery.paddingOf(context).bottom;
    final viewBottom = MediaQuery.viewPaddingOf(context).bottom;

    // Parent extendBody zeros [padding.bottom] for the body; system nav still
    // lives in [viewPadding.bottom]. Add it only when padding was stripped so
    // we do not double-count on normal (non-shell) routes.
    final systemNav =
        paddingBottom < viewBottom ? (viewBottom - paddingBottom) : 0.0;

    return shell + systemNav;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = clearanceOf(context);
    if (bottom <= 0) return child;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: child,
    );
  }
}
