import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/database/database_helper.dart';
import 'core/notifications/notification_service.dart';

// ──────────────────────────── Main ────────────────────────────

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite database (creates tables on first run)
  await DatabaseHelper.instance.db;

  // Initialize notification service
  await NotificationService.instance.init();

  // Request notification permissions (POST_NOTIFICATIONS on Android 13+ & exact alarms)
  await NotificationService.instance.requestPermission();

  runApp(
    const ProviderScope(
      child: ToolkitApp(),
    ),
  );
}

// ──────────────────────────── App ────────────────────────────

class ToolkitApp extends ConsumerWidget {
  const ToolkitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Toolkit',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}

// ──────────────────────────── Theme Mode Provider ────────────────────────────
// Inline here so it's available app-wide from the start.

final _prefsProvider = FutureProvider<SharedPreferences>((ref) async {
  return SharedPreferences.getInstance();
});

class ThemeModeNotifier extends AsyncNotifier<ThemeMode> {
  static const _key = 'theme_mode';

  @override
  Future<ThemeMode> build() async {
    final prefs = await ref.watch(_prefsProvider.future);
    final saved = prefs.getString(_key);
    switch (saved) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    final prefs = await ref.read(_prefsProvider.future);
    await prefs.setString(_key, mode.name);
    state = AsyncData(mode);
  }
}

final themeModeNotifierProvider =
    AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(
        ThemeModeNotifier.new);

/// Convenience synchronous provider — defaults to system until async resolves.
final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref
      .watch(themeModeNotifierProvider)
      .valueOrNull ?? ThemeMode.system;
});