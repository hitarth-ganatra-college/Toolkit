import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../calendar/calendar_screen.dart';
import '../habits/habits_screen.dart';
import '../tasks/tasks_screen.dart';
import '../../core/utils/app_date_utils.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/task_provider.dart';
import 'widgets/calendar_strip.dart';
import 'widgets/habit_summary_card.dart';
import 'widgets/past_tasks_card.dart';
import 'widgets/todays_tasks_card.dart';
import 'widgets/upcoming_card.dart';

// ──────────────────────────────────────────────────────────────────────────────
// Shell — NavigationBar + IndexedStack
// ──────────────────────────────────────────────────────────────────────────────

/// Root shell widget that owns the bottom NavigationBar and keeps all four
/// tab screens alive via an [IndexedStack].
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _currentIndex = 0;

  static final _screens = <Widget>[
    const _DashboardTab(),
    const TasksScreen(),
    const HabitsScreen(),
    const CalendarScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist_rounded),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.bolt_outlined),
            selectedIcon: Icon(Icons.bolt_rounded),
            label: 'Habits',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today_rounded),
            label: 'Calendar',
          ),
        ],
      ),
      // FAB only on dashboard tab
      floatingActionButton:
          _currentIndex == 0 ? const _SpeedDial() : null,
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Dashboard tab body
// ──────────────────────────────────────────────────────────────────────────────

class _DashboardTab extends ConsumerStatefulWidget {
  const _DashboardTab();

  @override
  ConsumerState<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends ConsumerState<_DashboardTab> {
  // Collect dates that have tasks or habits so the strip can show dots.
  Set<DateTime> _eventDays = {};

  @override
  void initState() {
    super.initState();
    _loadEventDays();
  }

  Future<void> _loadEventDays() async {
    // Gather upcoming task due dates from the next 30 days
    final tasks = await ref.read(upcomingTasksProvider.future);
    final days = tasks
        .where((t) => t.dueDate != null)
        .map((t) =>
            DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day))
        .toSet();
    if (mounted) setState(() => _eventDays = days);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final selectedDay = ref.watch(selectedDayProvider);
    final summaryMap = ref.watch(calendarEventsSummaryProvider).maybeWhen(
          data: (map) => map,
          orElse: () => const <DateTime, List<Color>>{},
        );

    return CustomScrollView(
      slivers: [
        // ── App bar ────────────────────────────────────────────────────────
        SliverAppBar(
          floating: true,
          snap: true,
          pinned: false,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppDateUtils.greeting(),
                style: theme.textTheme.titleLarge,
              ),
              Text(
                DateFormat('EEEE, d MMMM').format(DateTime.now()),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
              onPressed: () => context.push('/settings'),
            ),
          ],
        ),

        // ── Calendar strip ─────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: HorizontalCalendarStrip(
            selectedDay: selectedDay,
            eventColors: summaryMap,
            onDaySelected: (day) {
              ref.read(selectedDayProvider.notifier).state = day;
              ref.read(calendarFocusProvider.notifier).state = day;
            },
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 4)),

        // ── Today's Tasks ──────────────────────────────────────────────────
        const SliverToBoxAdapter(child: TodaysTasksCard()),

        // ── Today's Habits ─────────────────────────────────────────────────
        const SliverToBoxAdapter(child: HabitSummaryCard()),

        // ── Past & Missed Tasks ───────────────────────────────────────────
        const SliverToBoxAdapter(child: PastTasksCard()),

        // ── Upcoming ───────────────────────────────────────────────────────
        const SliverToBoxAdapter(child: UpcomingCard()),

        // Bottom padding so FAB doesn't overlap last card
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Speed Dial FAB
// ──────────────────────────────────────────────────────────────────────────────

class _SpeedDial extends StatefulWidget {
  const _SpeedDial();

  @override
  State<_SpeedDial> createState() => _SpeedDialState();
}

class _SpeedDialState extends State<_SpeedDial>
    with SingleTickerProviderStateMixin {
  bool _open = false;
  late final AnimationController _ctrl;
  late final Animation<double> _fadeScale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _fadeScale = CurvedAnimation(
      parent: _ctrl,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _open = !_open);
    _open ? _ctrl.forward() : _ctrl.reverse();
  }

  void _close() {
    setState(() => _open = false);
    _ctrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Sub-FAB: Add Habit
        ScaleTransition(
          scale: _fadeScale,
          child: FadeTransition(
            opacity: _fadeScale,
            child: _SubFab(
              label: 'Add Habit',
              icon: Icons.bolt_rounded,
              color: cs.secondaryContainer,
              onColor: cs.onSecondaryContainer,
              onPressed: () {
                _close();
                context.push('/habits/new');
              },
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Sub-FAB: Add Task
        ScaleTransition(
          scale: _fadeScale,
          child: FadeTransition(
            opacity: _fadeScale,
            child: _SubFab(
              label: 'Add Task',
              icon: Icons.add_task_rounded,
              color: cs.primaryContainer,
              onColor: cs.onPrimaryContainer,
              onPressed: () {
                _close();
                context.push('/tasks/new');
              },
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Main FAB
        FloatingActionButton(
          onPressed: _toggle,
          tooltip: _open ? 'Close' : 'Add',
          child: AnimatedRotation(
            turns: _open ? 0.125 : 0.0, // 45° rotation
            duration: const Duration(milliseconds: 220),
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}

class _SubFab extends StatelessWidget {
  const _SubFab({
    required this.label,
    required this.icon,
    required this.color,
    required this.onColor,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color onColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Label bubble
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
        const SizedBox(width: 8),

        // Mini FAB
        FloatingActionButton.small(
          heroTag: label,
          backgroundColor: color,
          foregroundColor: onColor,
          onPressed: onPressed,
          child: Icon(icon),
        ),
      ],
    );
  }
}
