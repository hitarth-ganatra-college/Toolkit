import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_utils.dart';

/// A horizontally scrollable 7-day calendar strip with left/right navigation.
///
/// - Each cell shows abbreviated weekday + day number.
/// - Selected day uses a filled teal circle.
/// - Today gets a subtle underline accent when not selected.
/// - Dot below a day number when [eventDays] contains that date.
/// - Arrow buttons jump ±7 days.
class HorizontalCalendarStrip extends StatefulWidget {
  const HorizontalCalendarStrip({
    super.key,
    required this.selectedDay,
    required this.onDaySelected,
    this.eventDays = const {},
    this.eventColors = const {},
  });

  final DateTime selectedDay;
  final void Function(DateTime) onDaySelected;
  final Set<DateTime> eventDays;
  final Map<DateTime, List<Color>> eventColors;

  @override
  State<HorizontalCalendarStrip> createState() =>
      _HorizontalCalendarStripState();
}

class _HorizontalCalendarStripState extends State<HorizontalCalendarStrip> {
  /// The first day of the currently visible 7-day window.
  late DateTime _windowStart;

  @override
  void initState() {
    super.initState();
    _windowStart = _startFor(widget.selectedDay);
  }

  @override
  void didUpdateWidget(HorizontalCalendarStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If the selected day moved outside the current window, re-center.
    if (!_isInWindow(widget.selectedDay)) {
      _windowStart = _startFor(widget.selectedDay);
    }
  }

  // ── helpers ────────────────────────────────────────────────────────────────

  /// Start of the 7-day window that contains [day], aligned to Monday of that week.
  DateTime _startFor(DateTime day) {
    // Align to the Monday of the week containing [day]
    final monday = day.subtract(Duration(days: day.weekday - 1));
    return DateTime(monday.year, monday.month, monday.day);
  }

  bool _isInWindow(DateTime day) {
    final norm = DateTime(day.year, day.month, day.day);
    final end = _windowStart.add(const Duration(days: 6));
    return !norm.isBefore(_windowStart) && !norm.isAfter(end);
  }

  List<DateTime> get _days =>
      List.generate(7, (i) => _windowStart.add(Duration(days: i)));

  void _shift(int days) {
    setState(() {
      _windowStart = _windowStart.add(Duration(days: days));
    });
  }

  bool _hasEvent(DateTime d) {
    final norm = DateTime(d.year, d.month, d.day);
    return widget.eventDays.any(
      (e) => e.year == norm.year && e.month == norm.month && e.day == norm.day,
    );
  }

  List<Color> _getColorsForDay(DateTime d) {
    final norm = DateTime(d.year, d.month, d.day);
    if (widget.eventColors.containsKey(norm)) {
      return widget.eventColors[norm] ?? [];
    }
    // Fallback if only eventDays was passed
    if (_hasEvent(d)) {
      return [AppTheme.seedColor];
    }
    return [];
  }

  // ── build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      color: cs.surface,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          // ← previous week
          _ArrowButton(
            icon: Icons.chevron_left,
            onPressed: () => _shift(-7),
          ),

          // Day cells
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: _days.map((day) => _DayCell(
                    day: day,
                    isSelected: AppDateUtils.isSameDay(day, widget.selectedDay),
                    isToday: AppDateUtils.isToday(day),
                    eventColors: _getColorsForDay(day),
                    onTap: () => widget.onDaySelected(day),
                  )).toList(),
            ),
          ),

          // → next week
          _ArrowButton(
            icon: Icons.chevron_right,
            onPressed: () => _shift(7),
          ),
        ],
      ),
    );
  }
}

// ── Day cell ──────────────────────────────────────────────────────────────────

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isSelected,
    required this.isToday,
    required this.eventColors,
    required this.onTap,
  });

  final DateTime day;
  final bool isSelected;
  final bool isToday;
  final List<Color> eventColors;
  final VoidCallback onTap;

  static const _weekLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final weekLabel = _weekLabels[day.weekday - 1];
    final displayColors = eventColors.take(4).toList();

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 40,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Weekday label
            Text(
              weekLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isSelected
                    ? cs.primary
                    : isToday
                        ? cs.primary.withOpacity(0.7)
                        : cs.onSurfaceVariant,
                fontWeight: isToday || isSelected
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),

            // Day number circle
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.seedColor : Colors.transparent,
                shape: BoxShape.circle,
                border: isToday && !isSelected
                    ? Border.all(
                        color: cs.primary.withOpacity(0.6),
                        width: 1.5,
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: Text(
                '${day.day}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? Colors.white
                      : isToday
                          ? cs.primary
                          : cs.onSurface,
                ),
              ),
            ),

            const SizedBox(height: 4),

            // Event dots row
            SizedBox(
              height: 6,
              child: displayColors.isEmpty
                  ? const SizedBox.shrink()
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: displayColors.map((c) {
                        return Container(
                          width: 4.5,
                          height: 4.5,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Arrow button ──────────────────────────────────────────────────────────────

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return IconButton(
      icon: Icon(icon, size: 20),
      color: cs.onSurfaceVariant,
      onPressed: onPressed,
      splashRadius: 20,
      tooltip: icon == Icons.chevron_left ? 'Previous week' : 'Next week',
    );
  }
}
