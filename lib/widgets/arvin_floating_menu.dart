import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The single popup-menu interaction contract for Task Details.
///
/// Positions the menu below its invoking control when there is enough room,
/// otherwise above it. The framework route then clamps the menu to the active
/// display sub-screen and safe area, handles outside/back dismissal, focus,
/// elevation and animation. Only one modal menu route can be active at a time.
class ArvinFloatingMenu<T> extends StatefulWidget {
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
  State<ArvinFloatingMenu<T>> createState() => _ArvinFloatingMenuState<T>();
}

class _ArvinFloatingMenuState<T> extends State<ArvinFloatingMenu<T>> {
  final GlobalKey _anchorKey = GlobalKey();
  bool _menuOpen = false;

  double get _estimatedMenuHeight =>
      widget.items.fold<double>(12, (height, item) => height + item.height);

  RelativeRect _positionForMenu(BuildContext routeContext, BoxConstraints constraints) {
    final navigator = Navigator.of(context, rootNavigator: false);
    final overlayObject = navigator.overlay?.context.findRenderObject();
    final anchorObject = _anchorKey.currentContext?.findRenderObject();
    if (overlayObject is! RenderBox || anchorObject is! RenderBox) {
      return RelativeRect.fromLTRB(8, 8, 8, 8);
    }

    final overlaySize = constraints.biggest;
    final anchorTopLeft = anchorObject.localToGlobal(
      Offset.zero,
      ancestor: overlayObject,
    );
    final anchorRect = anchorTopLeft & anchorObject.size;
    final media = MediaQuery.of(context);
    const edgeGap = 8.0;
    final safeTop = media.padding.top + edgeGap;
    final safeBottom = math.max(
      safeTop,
      overlaySize.height - media.padding.bottom - media.viewInsets.bottom - edgeGap,
    );
    final availableHeight = math.max(0.0, safeBottom - safeTop);
    final estimatedHeight = math.min(_estimatedMenuHeight, availableHeight);
    final spaceBelow = math.max(0.0, safeBottom - anchorRect.bottom);
    final spaceAbove = math.max(0.0, anchorRect.top - safeTop);

    // Prefer the natural downward opening; flip upward when it will fit there
    // or when the upper side has more usable space.
    final openBelow =
        spaceBelow >= estimatedHeight || spaceBelow >= spaceAbove;
    final desiredTop = openBelow
        ? anchorRect.bottom
        : anchorRect.top - estimatedHeight;
    final menuTop = desiredTop.clamp(safeTop, safeBottom).toDouble();

    return RelativeRect.fromLTRB(
      anchorRect.left,
      menuTop,
      overlaySize.width - anchorRect.right,
      overlaySize.height - anchorRect.bottom,
    );
  }

  Future<void> _openMenu() async {
    if (!widget.enabled || _menuOpen || widget.items.isEmpty) return;
    _menuOpen = true;
    final selected = await showMenu<T>(
      context: context,
      positionBuilder: _positionForMenu,
      items: widget.items,
      useRootNavigator: false,
      constraints: const BoxConstraints(minWidth: 184, maxWidth: 288),
      clipBehavior: Clip.antiAlias,
    );
    if (!mounted) return;
    _menuOpen = false;
    if (selected != null) widget.onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: widget.buttonKey,
      button: true,
      enabled: widget.enabled,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip ?? '',
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: _anchorKey,
            onTap: widget.enabled ? _openMenu : null,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
