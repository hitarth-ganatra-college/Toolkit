import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/utils/app_date_utils.dart';
import '../../core/utils/habit_schedule_utils.dart';
import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import 'widgets/day_selector.dart';

// ──────────────────── Preset icons ───────────────────────────────────────────

const List<IconData> _presetIcons = [
  Icons.bolt_rounded,
  Icons.water_drop_rounded,
  Icons.fitness_center_rounded,
  Icons.self_improvement_rounded,
  Icons.menu_book_rounded,
  Icons.restaurant_rounded,
  Icons.bedtime_rounded,
  Icons.directions_run_rounded,
  Icons.favorite_rounded,
  Icons.star_rounded,
  Icons.local_fire_department_rounded,
  Icons.sports_soccer_rounded,
  Icons.music_note_rounded,
  Icons.brush_rounded,
  Icons.code_rounded,
  Icons.language_rounded,
  Icons.psychology_rounded,
  Icons.spa_rounded,
  Icons.medical_services_rounded,
  Icons.eco_rounded,
];

// ──────────────────── Screen ──────────────────────────────────────────────────

class HabitFormScreen extends ConsumerStatefulWidget {
  const HabitFormScreen({super.key, this.habitId});

  /// null → create mode; non-null → edit mode
  final String? habitId;

  @override
  ConsumerState<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends ConsumerState<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _initialized = false;

  // ── Fields ──────────────────────────────────────────────────────────────────
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _goalTargetController = TextEditingController();

  Color _selectedColor = AppTheme.presetColors.first;
  IconData _selectedIcon = _presetIcons.first;

  HabitFrequency _frequency = HabitFrequency.daily;

  // Weekly
  int _targetDaysPerWeek = 3;
  bool _weekAutoAssign = true;
  List<int> _customWeekDays = [];

  // Monthly
  int _targetDaysPerMonth = 5;
  bool _monthAutoAssign = true;
  List<int> _customMonthDays = [];

  // Goal
  HabitGoalType _goalType = HabitGoalType.none;
  bool _goalExpanded = false;
  DateTime? _endDate;

  // Reminder
  String? _reminderTime; // "HH:MM"

  // ── Lifecycle ────────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _goalTargetController.dispose();
    super.dispose();
  }

  void _populateFromHabit(Habit h) {
    if (_initialized) return;
    _initialized = true;

    _nameController.text = h.name;
    _descController.text = h.description ?? '';
    _selectedColor = h.color;
    _selectedIcon = h.icon;
    _frequency = h.frequencyType;
    _targetDaysPerWeek = h.targetDaysPerWeek ?? 3;
    _targetDaysPerMonth = h.targetDaysPerMonth ?? 5;
    _weekAutoAssign = h.autoAssignDays;
    _monthAutoAssign = h.autoAssignDays;
    _customWeekDays = List<int>.from(h.scheduledDays);
    _customMonthDays = List<int>.from(h.scheduledDays);
    _goalType = h.goalType;
    _goalExpanded = h.goalType != HabitGoalType.none;
    if (h.goalTarget != null) {
      _goalTargetController.text = '${h.goalTarget}';
    }
    _endDate = h.endDate;
    _reminderTime = h.reminderTime;
  }

  // ── Computed helpers ─────────────────────────────────────────────────────────

  List<int> get _effectiveWeekDays => _weekAutoAssign
      ? HabitScheduleUtils.autoAssignWeekDays(_targetDaysPerWeek)
      : _customWeekDays;

  List<int> get _effectiveMonthDays => _monthAutoAssign
      ? HabitScheduleUtils.autoAssignMonthDays(_targetDaysPerMonth)
      : _customMonthDays;

  List<int> get _scheduledDays {
    switch (_frequency) {
      case HabitFrequency.daily:
        return [];
      case HabitFrequency.weekly:
        return _effectiveWeekDays;
      case HabitFrequency.monthly:
        return _effectiveMonthDays;
    }
  }

  // ── Save ─────────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final notifier = ref.read(habitProvider.notifier);

      if (widget.habitId == null) {
        // Create
        final habit = Habit.create(
          name: _nameController.text.trim(),
          description: _descController.text.trim().isEmpty
              ? null
              : _descController.text.trim(),
          color: _selectedColor,
          icon: _selectedIcon,
          frequencyType: _frequency,
          targetDaysPerWeek:
              _frequency == HabitFrequency.weekly ? _targetDaysPerWeek : null,
          targetDaysPerMonth: _frequency == HabitFrequency.monthly
              ? _targetDaysPerMonth
              : null,
          scheduledDays: _scheduledDays,
          autoAssignDays: _frequency == HabitFrequency.weekly
              ? _weekAutoAssign
              : _monthAutoAssign,
          goalType: _goalType,
          goalTarget: _goalType != HabitGoalType.none &&
                  _goalTargetController.text.trim().isNotEmpty
              ? int.tryParse(_goalTargetController.text.trim())
              : null,
          endDate: _endDate,
          reminderTime: _reminderTime,
        );
        await notifier.add(habit);
      } else {
        // Edit — find existing and copyWith
        final habits = await ref.read(habitProvider.future);
        final existing =
            habits.where((h) => h.id == widget.habitId).firstOrNull;
        if (existing == null) throw Exception('Habit not found');

        final updated = existing.copyWith(
          name: _nameController.text.trim(),
          description: _descController.text.trim().isEmpty
              ? null
              : _descController.text.trim(),
          colorValue: _selectedColor.value,
          iconCodePoint: _selectedIcon.codePoint,
          frequencyType: _frequency,
          targetDaysPerWeek:
              _frequency == HabitFrequency.weekly ? _targetDaysPerWeek : null,
          targetDaysPerMonth: _frequency == HabitFrequency.monthly
              ? _targetDaysPerMonth
              : null,
          scheduledDays: _scheduledDays,
          autoAssignDays: _frequency == HabitFrequency.weekly
              ? _weekAutoAssign
              : _monthAutoAssign,
          goalType: _goalType,
          goalTarget: _goalType != HabitGoalType.none &&
                  _goalTargetController.text.trim().isNotEmpty
              ? int.tryParse(_goalTargetController.text.trim())
              : null,
          endDate: _endDate,
          reminderTime: _reminderTime,
        );
        await notifier.updateHabit(updated);
      }

      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving habit: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.habitId != null;

    // In edit mode, pre-populate once the habit is loaded
    if (isEdit) {
      final habitsAsync = ref.watch(habitProvider);
      habitsAsync.whenData((habits) {
        final h = habits.where((h) => h.id == widget.habitId).firstOrNull;
        if (h != null) _populateFromHabit(h);
      });
    } else {
      _initialized = true; // create mode: no population needed
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Habit' : 'New Habit'),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _save,
              child: const Text('Save'),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            // ── 1. Name ───────────────────────────────────────────────────────
            _SectionLabel('Name'),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(hintText: 'e.g. Morning Run'),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),

            const SizedBox(height: 20),

            // ── 2. Description ────────────────────────────────────────────────
            _SectionLabel('Description (optional)'),
            TextFormField(
              controller: _descController,
              decoration: const InputDecoration(
                  hintText: 'Add a short description…'),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),

            const SizedBox(height: 20),

            // ── 3. Color picker ───────────────────────────────────────────────
            _SectionLabel('Color'),
            _ColorPickerRow(
              selected: _selectedColor,
              onChanged: (c) => setState(() => _selectedColor = c),
            ),

            const SizedBox(height: 20),

            // ── 4. Icon picker ────────────────────────────────────────────────
            _SectionLabel('Icon'),
            _IconPickerRow(
              selectedIcon: _selectedIcon,
              selectedColor: _selectedColor,
              onChanged: (icon) => setState(() => _selectedIcon = icon),
            ),

            const SizedBox(height: 24),

            // ── 5. Frequency ──────────────────────────────────────────────────
            _SectionLabel('Frequency'),
            _FrequencySection(
              frequency: _frequency,
              targetDaysPerWeek: _targetDaysPerWeek,
              weekAutoAssign: _weekAutoAssign,
              customWeekDays: _customWeekDays,
              targetDaysPerMonth: _targetDaysPerMonth,
              monthAutoAssign: _monthAutoAssign,
              customMonthDays: _customMonthDays,
              selectedColor: _selectedColor,
              onFrequencyChanged: (f) => setState(() => _frequency = f),
              onWeekTargetChanged: (v) =>
                  setState(() => _targetDaysPerWeek = v),
              onWeekAutoChanged: (v) => setState(() => _weekAutoAssign = v),
              onCustomWeekDaysChanged: (d) =>
                  setState(() => _customWeekDays = d),
              onMonthTargetChanged: (v) =>
                  setState(() => _targetDaysPerMonth = v),
              onMonthAutoChanged: (v) => setState(() => _monthAutoAssign = v),
              onCustomMonthDaysChanged: (d) =>
                  setState(() => _customMonthDays = d),
            ),

            const SizedBox(height: 24),

            // ── 6. Goal ───────────────────────────────────────────────────────
            _GoalSection(
              expanded: _goalExpanded,
              goalType: _goalType,
              goalTargetController: _goalTargetController,
              endDate: _endDate,
              onExpandChanged: (v) => setState(() => _goalExpanded = v),
              onGoalTypeChanged: (t) => setState(() => _goalType = t),
              onEndDateChanged: (d) => setState(() => _endDate = d),
            ),

            const SizedBox(height: 24),

            // ── 7. Reminder ───────────────────────────────────────────────────
            _SectionLabel('Reminder'),
            _ReminderRow(
              reminderTime: _reminderTime,
              onChanged: (t) => setState(() => _reminderTime = t),
            ),

            const SizedBox(height: 32),

            // ── Save button ───────────────────────────────────────────────────
            FilledButton(
              onPressed: _isLoading ? null : _save,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(isEdit ? 'Save Changes' : 'Create Habit'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────── Section label ──────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: cs.onSurface.withOpacity(0.6),
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

// ──────────────────── Color picker ───────────────────────────────────────────

class _ColorPickerRow extends StatelessWidget {
  const _ColorPickerRow({
    required this.selected,
    required this.onChanged,
  });

  final Color selected;
  final void Function(Color) onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: AppTheme.presetColors.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final color = AppTheme.presetColors[index];
          final isSelected = selected.value == color.value;
          return GestureDetector(
            onTap: () => onChanged(color),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: isSelected
                    ? Border.all(
                        color: Theme.of(context).colorScheme.onSurface,
                        width: 2.5)
                    : null,
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: color.withOpacity(0.4),
                          blurRadius: 6,
                          spreadRadius: 1,
                        )
                      ]
                    : null,
              ),
              child: isSelected
                  ? Icon(
                      Icons.check_rounded,
                      color: color.computeLuminance() > 0.4
                          ? Colors.black87
                          : Colors.white,
                      size: 18,
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

// ──────────────────── Icon picker ─────────────────────────────────────────────

class _IconPickerRow extends StatelessWidget {
  const _IconPickerRow({
    required this.selectedIcon,
    required this.selectedColor,
    required this.onChanged,
  });

  final IconData selectedIcon;
  final Color selectedColor;
  final void Function(IconData) onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _presetIcons.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final icon = _presetIcons[index];
          final isSelected = selectedIcon.codePoint == icon.codePoint;
          return GestureDetector(
            onTap: () => onChanged(icon),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected
                    ? selectedColor.withOpacity(0.15)
                    : cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
                border: isSelected
                    ? Border.all(color: selectedColor, width: 1.5)
                    : Border.all(
                        color: cs.outlineVariant.withOpacity(0.4), width: 1),
              ),
              child: Icon(
                icon,
                size: 22,
                color: isSelected
                    ? selectedColor
                    : cs.onSurface.withOpacity(0.6),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ──────────────────── Frequency section ───────────────────────────────────────

class _FrequencySection extends StatelessWidget {
  const _FrequencySection({
    required this.frequency,
    required this.targetDaysPerWeek,
    required this.weekAutoAssign,
    required this.customWeekDays,
    required this.targetDaysPerMonth,
    required this.monthAutoAssign,
    required this.customMonthDays,
    required this.selectedColor,
    required this.onFrequencyChanged,
    required this.onWeekTargetChanged,
    required this.onWeekAutoChanged,
    required this.onCustomWeekDaysChanged,
    required this.onMonthTargetChanged,
    required this.onMonthAutoChanged,
    required this.onCustomMonthDaysChanged,
  });

  final HabitFrequency frequency;
  final int targetDaysPerWeek;
  final bool weekAutoAssign;
  final List<int> customWeekDays;
  final int targetDaysPerMonth;
  final bool monthAutoAssign;
  final List<int> customMonthDays;
  final Color selectedColor;
  final void Function(HabitFrequency) onFrequencyChanged;
  final void Function(int) onWeekTargetChanged;
  final void Function(bool) onWeekAutoChanged;
  final void Function(List<int>) onCustomWeekDaysChanged;
  final void Function(int) onMonthTargetChanged;
  final void Function(bool) onMonthAutoChanged;
  final void Function(List<int>) onCustomMonthDaysChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Segmented button
        SegmentedButton<HabitFrequency>(
          segments: const [
            ButtonSegment(
              value: HabitFrequency.daily,
              label: Text('Daily'),
              icon: Icon(Icons.sunny, size: 16),
            ),
            ButtonSegment(
              value: HabitFrequency.weekly,
              label: Text('Weekly'),
              icon: Icon(Icons.view_week_rounded, size: 16),
            ),
            ButtonSegment(
              value: HabitFrequency.monthly,
              label: Text('Monthly'),
              icon: Icon(Icons.calendar_month_rounded, size: 16),
            ),
          ],
          selected: {frequency},
          onSelectionChanged: (s) => onFrequencyChanged(s.first),
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: selectedColor.withOpacity(0.15),
            selectedForegroundColor: selectedColor,
          ),
        ),

        const SizedBox(height: 16),

        // Weekly config
        if (frequency == HabitFrequency.weekly)
          _WeeklyConfig(
            targetDays: targetDaysPerWeek,
            autoAssign: weekAutoAssign,
            customDays: customWeekDays,
            selectedColor: selectedColor,
            onTargetChanged: onWeekTargetChanged,
            onAutoChanged: onWeekAutoChanged,
            onCustomDaysChanged: onCustomWeekDaysChanged,
          ),

        // Monthly config
        if (frequency == HabitFrequency.monthly)
          _MonthlyConfig(
            targetDays: targetDaysPerMonth,
            autoAssign: monthAutoAssign,
            customDays: customMonthDays,
            selectedColor: selectedColor,
            onTargetChanged: onMonthTargetChanged,
            onAutoChanged: onMonthAutoChanged,
            onCustomDaysChanged: onCustomMonthDaysChanged,
          ),
      ],
    );
  }
}

// ──────────────────── Weekly config ──────────────────────────────────────────

class _WeeklyConfig extends StatelessWidget {
  const _WeeklyConfig({
    required this.targetDays,
    required this.autoAssign,
    required this.customDays,
    required this.selectedColor,
    required this.onTargetChanged,
    required this.onAutoChanged,
    required this.onCustomDaysChanged,
  });

  final int targetDays;
  final bool autoAssign;
  final List<int> customDays;
  final Color selectedColor;
  final void Function(int) onTargetChanged;
  final void Function(bool) onAutoChanged;
  final void Function(List<int>) onCustomDaysChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final autoDays = HabitScheduleUtils.autoAssignWeekDays(targetDays);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Slider for target count
        Row(
          children: [
            Text(
              '$targetDays day${targetDays != 1 ? 's' : ''} per week',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface),
            ),
          ],
        ),
        Slider(
          value: targetDays.toDouble(),
          min: 1,
          max: 7,
          divisions: 6,
          activeColor: selectedColor,
          label: '$targetDays',
          onChanged: (v) => onTargetChanged(v.round()),
        ),

        // Auto / Custom toggle
        Row(
          children: [
            const Text('Auto-assign days',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            const Spacer(),
            Switch(
              value: autoAssign,
              activeColor: selectedColor,
              onChanged: onAutoChanged,
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Day selector
        DaySelectorWidget(
          selectedDays: autoAssign ? autoDays : customDays,
          onChanged: autoAssign ? (_) {} : onCustomDaysChanged,
          color: selectedColor,
          enabled: !autoAssign,
        ),
      ],
    );
  }
}

// ──────────────────── Monthly config ─────────────────────────────────────────

class _MonthlyConfig extends StatelessWidget {
  const _MonthlyConfig({
    required this.targetDays,
    required this.autoAssign,
    required this.customDays,
    required this.selectedColor,
    required this.onTargetChanged,
    required this.onAutoChanged,
    required this.onCustomDaysChanged,
  });

  final int targetDays;
  final bool autoAssign;
  final List<int> customDays;
  final Color selectedColor;
  final void Function(int) onTargetChanged;
  final void Function(bool) onAutoChanged;
  final void Function(List<int>) onCustomDaysChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final autoDays = HabitScheduleUtils.autoAssignMonthDays(targetDays);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Slider
        Text(
          '$targetDays day${targetDays != 1 ? 's' : ''} per month',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: cs.onSurface),
        ),
        Slider(
          value: targetDays.toDouble(),
          min: 1,
          max: 28,
          divisions: 27,
          activeColor: selectedColor,
          label: '$targetDays',
          onChanged: (v) => onTargetChanged(v.round()),
        ),

        // Auto / Custom toggle
        Row(
          children: [
            const Text('Auto-assign days',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            const Spacer(),
            Switch(
              value: autoAssign,
              activeColor: selectedColor,
              onChanged: onAutoChanged,
            ),
          ],
        ),

        const SizedBox(height: 8),

        if (autoAssign) ...[
          // Show auto-assigned day numbers as chips
          Text(
            'Days: ${autoDays.join(', ')}',
            style: TextStyle(
              fontSize: 13,
              color: cs.onSurface.withOpacity(0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
        ] else ...[
          // Day-of-month grid (1–31)
          _MonthDayGrid(
            selectedDays: customDays,
            color: selectedColor,
            onChanged: onCustomDaysChanged,
          ),
        ],
      ],
    );
  }
}

// ──────────────────── Month-day grid ─────────────────────────────────────────

class _MonthDayGrid extends StatelessWidget {
  const _MonthDayGrid({
    required this.selectedDays,
    required this.color,
    required this.onChanged,
  });

  final List<int> selectedDays;
  final Color color;
  final void Function(List<int>) onChanged;

  void _toggle(int day) {
    final updated = List<int>.from(selectedDays);
    if (updated.contains(day)) {
      updated.remove(day);
    } else {
      updated.add(day);
      updated.sort();
    }
    onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: List.generate(31, (index) {
        final day = index + 1;
        final isSelected = selectedDays.contains(day);
        return GestureDetector(
          onTap: () => _toggle(day),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isSelected ? color : cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
              border: isSelected
                  ? null
                  : Border.all(
                      color: cs.outlineVariant.withOpacity(0.5), width: 1),
            ),
            alignment: Alignment.center,
            child: Text(
              '$day',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? (color.computeLuminance() > 0.4
                        ? Colors.black87
                        : Colors.white)
                    : cs.onSurface.withOpacity(0.7),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ──────────────────── Goal section ───────────────────────────────────────────

class _GoalSection extends StatelessWidget {
  const _GoalSection({
    required this.expanded,
    required this.goalType,
    required this.goalTargetController,
    required this.endDate,
    required this.onExpandChanged,
    required this.onGoalTypeChanged,
    required this.onEndDateChanged,
  });

  final bool expanded;
  final HabitGoalType goalType;
  final TextEditingController goalTargetController;
  final DateTime? endDate;
  final void Function(bool) onExpandChanged;
  final void Function(HabitGoalType) onGoalTypeChanged;
  final void Function(DateTime?) onEndDateChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row: label + expand toggle
        InkWell(
          onTap: () => onExpandChanged(!expanded),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Text(
                  'Goal (optional)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface.withOpacity(0.6),
                    letterSpacing: 0.3,
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child:
                      Icon(Icons.expand_more_rounded, color: cs.onSurface.withOpacity(0.5)),
                ),
              ],
            ),
          ),
        ),

        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: _GoalContent(
            goalType: goalType,
            goalTargetController: goalTargetController,
            endDate: endDate,
            onGoalTypeChanged: onGoalTypeChanged,
            onEndDateChanged: onEndDateChanged,
          ),
          crossFadeState:
              expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 250),
        ),
      ],
    );
  }
}

class _GoalContent extends StatelessWidget {
  const _GoalContent({
    required this.goalType,
    required this.goalTargetController,
    required this.endDate,
    required this.onGoalTypeChanged,
    required this.onEndDateChanged,
  });

  final HabitGoalType goalType;
  final TextEditingController goalTargetController;
  final DateTime? endDate;
  final void Function(HabitGoalType) onGoalTypeChanged;
  final void Function(DateTime?) onEndDateChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        // Segmented: None / Streak / Total Days
        SegmentedButton<HabitGoalType>(
          segments: const [
            ButtonSegment(
                value: HabitGoalType.none, label: Text('None')),
            ButtonSegment(
                value: HabitGoalType.streak,
                label: Text('Streak'),
                icon: Icon(Icons.local_fire_department_rounded, size: 16)),
            ButtonSegment(
                value: HabitGoalType.totalDays,
                label: Text('Total Days'),
                icon: Icon(Icons.check_circle_outline_rounded, size: 16)),
          ],
          selected: {goalType},
          onSelectionChanged: (s) => onGoalTypeChanged(s.first),
        ),

        if (goalType != HabitGoalType.none) ...[
          const SizedBox(height: 14),
          TextFormField(
            controller: goalTargetController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: goalType == HabitGoalType.streak
                  ? 'Target streak (days)'
                  : 'Target total days',
              prefixIcon: const Icon(Icons.flag_rounded),
            ),
            validator: (v) {
              if (goalType == HabitGoalType.none) return null;
              if (v == null || v.trim().isEmpty) return 'Enter a target';
              final n = int.tryParse(v.trim());
              if (n == null || n <= 0) return 'Enter a positive number';
              return null;
            },
          ),
          const SizedBox(height: 14),

          // End date (optional)
          ListTile(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            tileColor: cs.surfaceContainerHighest.withOpacity(0.5),
            leading: const Icon(Icons.event_rounded),
            title: Text(
              endDate == null
                  ? 'End date (optional)'
                  : AppDateUtils.formatDate(endDate!),
              style: TextStyle(
                color: endDate == null
                    ? cs.onSurface.withOpacity(0.55)
                    : cs.onSurface,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
            trailing: endDate != null
                ? IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => onEndDateChanged(null),
                  )
                : const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: endDate ?? DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 3650)),
              );
              if (picked != null) onEndDateChanged(picked);
            },
          ),
        ],

        const SizedBox(height: 4),
      ],
    );
  }
}

// ──────────────────── Reminder row ───────────────────────────────────────────

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.reminderTime,
    required this.onChanged,
  });

  final String? reminderTime;
  final void Function(String?) onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ListTile(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: cs.surfaceContainerHighest.withOpacity(0.5),
      leading: const Icon(Icons.notifications_rounded),
      title: Text(
        reminderTime == null
            ? 'No reminder'
            : AppDateUtils.formatTimeString(reminderTime!),
        style: TextStyle(
          color: reminderTime == null
              ? cs.onSurface.withOpacity(0.55)
              : cs.onSurface,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
      ),
      trailing: reminderTime != null
          ? IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => onChanged(null),
            )
          : const Icon(Icons.chevron_right_rounded),
      onTap: () async {
        final TimeOfDay? picked = await showTimePicker(
          context: context,
          initialTime: reminderTime != null
              ? _parseTimeOfDay(reminderTime!)
              : const TimeOfDay(hour: 8, minute: 0),
        );
        if (picked != null) {
          final hh = picked.hour.toString().padLeft(2, '0');
          final mm = picked.minute.toString().padLeft(2, '0');
          onChanged('$hh:$mm');
        }
      },
    );
  }

  TimeOfDay _parseTimeOfDay(String hhmm) {
    final parts = hhmm.split(':');
    return TimeOfDay(
        hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }
}
