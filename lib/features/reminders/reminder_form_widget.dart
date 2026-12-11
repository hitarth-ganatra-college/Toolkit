import 'package:flutter/material.dart';

import '../../../models/reminder.dart';

/// Reusable widget that lets users add/remove reminder offsets (minutesBefore)
/// for a task or habit. Emits the updated list via [onChanged].
class ReminderFormWidget extends StatelessWidget {
  const ReminderFormWidget({
    super.key,
    required this.selectedMinutes,
    required this.onChanged,
  });

  /// Currently selected minutesBefore values.
  final List<int> selectedMinutes;

  /// Called whenever the selection changes.
  final ValueChanged<List<int>> onChanged;

  void _toggle(int minutes) {
    final updated = List<int>.from(selectedMinutes);
    if (updated.contains(minutes)) {
      updated.remove(minutes);
    } else {
      updated.add(minutes);
    }
    onChanged(updated);
  }

  String _label(int minutes) {
    if (minutes == 0) return 'At time';
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.notifications_outlined, size: 20, color: cs.primary),
            const SizedBox(width: 8),
            Text(
              'Reminders',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: cs.onSurface,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: Reminder.presets.map((minutes) {
            final selected = selectedMinutes.contains(minutes);
            return FilterChip(
              label: Text(_label(minutes)),
              selected: selected,
              onSelected: (_) => _toggle(minutes),
              selectedColor: cs.primaryContainer,
              checkmarkColor: cs.primary,
              labelStyle: TextStyle(
                color: selected ? cs.onPrimaryContainer : cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              side: BorderSide(
                color: selected ? cs.primary : cs.outlineVariant,
                width: selected ? 1.5 : 1.0,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            );
          }).toList(),
        ),
        if (selectedMinutes.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            '${selectedMinutes.length} reminder${selectedMinutes.length == 1 ? '' : 's'} set',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ],
    );
  }
}
