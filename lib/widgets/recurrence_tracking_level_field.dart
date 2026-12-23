import 'package:flutter/material.dart';

import '../models/recurrence.dart';

class RecurrenceTrackingLevelField extends StatelessWidget {
  const RecurrenceTrackingLevelField({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final RecurrenceTrackingLevel value;
  final ValueChanged<RecurrenceTrackingLevel> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<RecurrenceTrackingLevel>(
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'نوع پیگیری'),
      items: const [
        DropdownMenuItem(
          value: RecurrenceTrackingLevel.normal,
          child: Text('عادی'),
        ),
        DropdownMenuItem(
          value: RecurrenceTrackingLevel.tracking,
          child: Text('مهم و قابل پیگیری'),
        ),
      ],
      onChanged: enabled
          ? (next) {
              if (next != null) onChanged(next);
            }
          : null,
    );
  }
}
