import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shared anchored popup route used by every floating interaction surface.
/// It enforces one active menu, safe-area-aware placement, viewport clamping,
/// outside/back dismissal, and the same popup theme across the application.
bool _arvinFloatingMenuRouteOpen = false;

Future<T?> showArvinFloatingMenuAt<T>({
  required BuildContext context,
  required BuildContext anchorContext,
  required List<PopupMenuEntry<T>> items,
}) async {
  if (!context.mounted ||
      !anchorContext.mounted ||
      items.isEmpty ||
      _arvinFloatingMenuRouteOpen) {
    return null;
  }

  _arvinFloatingMenuRouteOpen = true;
  try {
    final navigator = Navigator.of(context, rootNavigator: false);
    final overlayObject = navigator.overlay?.context.findRenderObject();
    final estimatedMenuHeight =
        items.fold<double>(12, (height, item) => height + item.height);

    return await showMenu<T>(
      context: context,
      positionBuilder: (routeContext, constraints) {
        final overlaySize = constraints.biggest;
        if (overlayObject is! RenderBox) {
          return RelativeRect.fromLTRB(8, 8, 8, 8);
        }

        final anchorObject = anchorContext.findRenderObject();
        Rect anchorRect;
        if (anchorObject is! RenderBox) {
          anchorRect = Rect.fromCenter(
            center: Offset(overlaySize.width / 2, overlaySize.height / 2),
            width: 48,
            height: 48,
          );
        } else {
          final anchorTopLeft = anchorObject.localToGlobal(
            Offset.zero,
            ancestor: overlayObject,
          );
          anchorRect = anchorTopLeft & anchorObject.size;
          // A page-level context is not a useful visual anchor. In that case,
          // use a compact viewport-centre anchor rather than pinning the menu
          // to the bottom edge of the whole page.
          if (anchorRect.height >= overlaySize.height * .8 ||
              anchorRect.width >= overlaySize.width * .9) {
            anchorRect = Rect.fromCenter(
              center: Offset(overlaySize.width / 2, overlaySize.height / 2),
              width: 48,
              height: 48,
            );
          }
        }

        final media = MediaQuery.of(routeContext);
        const edgeGap = 8.0;
        final safeTop = media.padding.top + edgeGap;
        final safeBottom = math.max(
          safeTop,
          overlaySize.height -
              media.padding.bottom -
              media.viewInsets.bottom -
              edgeGap,
        );
        final availableHeight = math.max(0.0, safeBottom - safeTop);
        final menuHeight = math.min(estimatedMenuHeight, availableHeight);
        final spaceBelow = math.max(0.0, safeBottom - anchorRect.bottom);
        final spaceAbove = math.max(0.0, anchorRect.top - safeTop);
        final openBelow =
            spaceBelow >= menuHeight || spaceBelow >= spaceAbove;
        final desiredTop =
            openBelow ? anchorRect.bottom : anchorRect.top - menuHeight;
        final menuTop = desiredTop.clamp(safeTop, safeBottom).toDouble();

        return RelativeRect.fromLTRB(
          anchorRect.left,
          menuTop,
          overlaySize.width - anchorRect.right,
          overlaySize.height - anchorRect.bottom,
        );
      },
      items: items,
      useRootNavigator: false,
      constraints: const BoxConstraints(minWidth: 184, maxWidth: 288),
      clipBehavior: Clip.antiAlias,
    );
  } finally {
    _arvinFloatingMenuRouteOpen = false;
  }
}

/// Canonical RTL action row with an anchored contextual preset menu.
/// The row keeps the hit target larger than the WCAG minimum as required by
/// Arvin's product-level 48dp interaction standard.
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

  Future<void> _openMenu() async {
    if (!widget.enabled || _menuOpen || widget.items.isEmpty) return;
    _menuOpen = true;
    final selected = await showArvinFloatingMenuAt<T>(
      context: context,
      anchorContext: _anchorKey.currentContext ?? context,
      items: widget.items,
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
