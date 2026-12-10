import 'package:material_ui/material_ui.dart';

class Breakpoints {
  static const double compact = 600;
  static const double medium = 1024;
}

class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.child, this.maxWidth = 1100});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

bool isCompact(BuildContext context) =>
    MediaQuery.sizeOf(context).width < Breakpoints.compact;

bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= Breakpoints.medium;
