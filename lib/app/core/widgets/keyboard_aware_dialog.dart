import 'package:flutter/material.dart';

class KeyboardAwareDialog extends StatelessWidget {
  final Widget child;
  final EdgeInsets insetPadding;
  const KeyboardAwareDialog({
    super.key,
    required this.child,
    this.insetPadding = const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final horizontal = insetPadding.left;
    final vertical = insetPadding.top;
    final maxHeight = (media.size.height -
            media.padding.top -
            media.padding.bottom -
            keyboard -
            vertical * 2)
        .clamp(160.0, double.infinity);

    return SafeArea(
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: child,
        ),
      ),
    );
  }
}
