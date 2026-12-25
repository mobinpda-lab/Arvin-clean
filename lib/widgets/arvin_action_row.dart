import 'package:flutter/material.dart';

/// Canonical RTL action row with an anchored contextual preset menu.
/// The row keeps the hit target larger than the WCAG minimum as required by
/// Arvin's product-level 48dp interaction standard.
class ArvinActionRow extends StatelessWidget {
  const ArvinActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.items,
    required this.onSelected,
    this.enabled = true,
    this.valueKey,
  });

  final IconData icon;
  final String title;
  final String value;
  final List<PopupMenuEntry<String>> items;
  final ValueChanged<String> onSelected;
  final bool enabled;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopupMenuButton<String>(
      enabled: enabled,
      tooltip: '$title؛ تغییر',
      onSelected: onSelected,
      itemBuilder: (_) => items,
      // Let PopupMenuRoute choose above/below from available viewport space.
      // Shared theme tokens in ArvinApp own surface, elevation and shape.
      position: PopupMenuPosition.under,
      useRootNavigator: false,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56, minWidth: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Icon(icon, color: colors.primary, size: 21),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      key: valueKey,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.expand_more, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
