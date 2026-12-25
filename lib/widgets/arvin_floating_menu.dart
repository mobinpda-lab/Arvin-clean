import 'package:flutter/material.dart';

/// The single popup-menu interaction contract for Task Details.
/// PopupMenuRoute owns viewport clamping, safe-area padding, outside-tap and
/// back dismissal, focus traversal, and one-route-at-a-time presentation.
class ArvinFloatingMenu<T> extends StatelessWidget {
  const ArvinFloatingMenu({
    super.key,
    required this.items,
    required this.onSelected,
    required this.child,
    this.buttonKey,
    this.tooltip,
    this.enabled = true,
  });

  final Key? buttonKey;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;
  final Widget child;
  final String? tooltip;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      key: buttonKey,
      enabled: enabled,
      tooltip: tooltip,
      onSelected: onSelected,
      itemBuilder: (_) => items,
      position: PopupMenuPosition.under,
      useRootNavigator: false,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
