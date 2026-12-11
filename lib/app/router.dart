import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/dashboard/dashboard_screen.dart';
import '../features/habits/habit_detail_screen.dart';
import '../features/habits/habit_form_screen.dart';
import '../features/habits/habits_screen.dart';
import '../features/tasks/group_detail_screen.dart';
import '../features/tasks/task_form_screen.dart';
import '../features/tasks/tasks_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/reminder_alarm/alarm_screen.dart';
import '../features/settings/settings_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    // ── Dashboard shell ─────────────────────────────────────────
    GoRoute(
      path: '/',
      builder: (context, state) => const DashboardScreen(),
    ),

    // ── Tasks ───────────────────────────────────────────────────
    GoRoute(
      path: '/tasks',
      builder: (context, state) => const TasksScreen(),
      routes: [
        GoRoute(
          path: 'group/:groupId',
          builder: (context, state) => GroupDetailScreen(
            groupId: state.pathParameters['groupId']!,
          ),
        ),
        GoRoute(
          path: 'new',
          builder: (context, state) => TaskFormScreen(
            groupId: state.uri.queryParameters['groupId'],
          ),
        ),
        GoRoute(
          path: 'edit/:taskId',
          builder: (context, state) => TaskFormScreen(
            taskId: state.pathParameters['taskId'],
          ),
        ),
      ],
    ),

    // ── Habits ──────────────────────────────────────────────────
    GoRoute(
      path: '/habits',
      builder: (context, state) => const HabitsScreen(),
      routes: [
        GoRoute(
          path: 'new',
          builder: (context, state) => const HabitFormScreen(),
        ),
        GoRoute(
          path: 'detail/:habitId',
          builder: (context, state) => HabitDetailScreen(
            habitId: state.pathParameters['habitId']!,
          ),
        ),
        GoRoute(
          path: 'edit/:habitId',
          builder: (context, state) => HabitFormScreen(
            habitId: state.pathParameters['habitId'],
          ),
        ),
      ],
    ),

    // ── Calendar ────────────────────────────────────────────────
    GoRoute(
      path: '/calendar',
      builder: (context, state) => const CalendarScreen(),
    ),

    // ── Settings ────────────────────────────────────────────────
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),

    // ── Full-screen Alarm / Reminder ───────────────────────────
    GoRoute(
      path: '/alarm',
      builder: (context, state) {
        final title = state.uri.queryParameters['title'] ?? 'Reminder';
        final subtitle = state.uri.queryParameters['subtitle'];
        final timeStr = state.uri.queryParameters['time'];
        final type = state.uri.queryParameters['type'] ?? 'Task';
        return AlarmReminderScreen(
          title: title,
          subtitle: subtitle,
          timeStr: timeStr,
          entityType: type,
        );
      },
    ),
  ],

  // Page transition: fade + slide
  observers: [],
);

/// Custom page transition for all routes.
CustomTransitionPage<T> fadeSlideTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurveTween(curve: Curves.easeInOut).animate(animation),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: child,
        ),
      );
    },
  );
}
