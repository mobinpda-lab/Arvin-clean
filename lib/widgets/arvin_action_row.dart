import 'package:flutter/material.dart';

import 'arvin_floating_menu.dart';

/// Canonical RTL action row with an anchored contextual preset menu.
///
/// The content slot morphs in place: an empty row invites an action, while a
/// configured row displays its value and optional supporting date. Clearing
/// the value is a separate leading action and never opens the preset menu.
class ArvinActionRow<T> extends StatelessWidget {
  const ArvinActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.items,
    required this.onSelected,
    this.enabled = true,
    this.valueKey,
    this.emptyLabel,
    this.subtitle,
    this.onClear,
    this.clearKey,
  });

  final IconData icon;
  /// Accessible/semantic field name; it is not rendered beside the value.
  final String title;
  /// Empty string means that the row has no configured value.
  final String value;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;
  final bool enabled;
  final Key? valueKey;
  final String? emptyLabel;
  final String? subtitle;
  final VoidCallback? onClear;
  final Key? clearKey;

  bool get _hasValue => value.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasValue = _hasValue;
    final actionLabel = hasValue ? 'تغییر' : 'افزودن';
    return ArvinFloatingMenu<T>(
      enabled: enabled,
      tooltip: '$title؛ $actionLabel',
      onSelected: onSelected,
      items: items,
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
                  child: Icon(
                    icon,
                    color: hasValue ? colors.primary : colors.onSurfaceVariant,
                    size: 21,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasValue
                          ? value.trim()
                          : (emptyLabel ?? 'افزودن $title'),
                      key: valueKey,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: hasValue
                            ? colors.primary
                            : colors.onSurfaceVariant,
                        fontSize: 13,
                        fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    if (hasValue && subtitle?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              if (hasValue && onClear != null)
                IconButton(
                  key: clearKey,
                  tooltip: 'پاک کردن $title',
                  onPressed: onClear,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.close_rounded,
                    color: colors.onSurfaceVariant,
                    size: 19,
                  ),
                )
              else
                SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Icon(
                      Icons.expand_more,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
