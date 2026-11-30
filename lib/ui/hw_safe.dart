import 'dart:math' as math;

import 'package:flutter/material.dart';

/// System nav bar / home indicator. Some nested Scaffolds zero out
/// [MediaQuery.padding], so we take the larger of padding and viewPadding.
double hwNavBarInset(BuildContext context) {
  final mq = MediaQuery.of(context);
  return math.max(mq.padding.bottom, mq.viewPadding.bottom);
}

/// Keyboard height (0 when closed).
double hwKeyboardInset(BuildContext context) {
  return MediaQuery.viewInsetsOf(context).bottom;
}

/// Pads [child] so bottom buttons sit above the system nav bar.
class HwSafeBottom extends StatelessWidget {
  final Widget child;
  final double extra;
  final bool includeKeyboard;

  const HwSafeBottom({
    super.key,
    required this.child,
    this.extra = 0,
    this.includeKeyboard = false,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = hwNavBarInset(context) +
        (includeKeyboard ? hwKeyboardInset(context) : 0) +
        extra;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: child,
    );
  }
}

/// Modal sheet that stays above the system nav bar and the keyboard.
Future<T?> hwShowSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool isDismissible = true,
  bool enableDrag = true,
  Color? backgroundColor,
  ShapeBorder? shape,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useSafeArea: true,
    backgroundColor: backgroundColor,
    shape: shape,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: builder(ctx),
      );
    },
  );
}
