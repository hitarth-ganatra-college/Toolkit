/// theme_provider.dart
///
/// Re-exports the theme mode provider from main.dart so other files
/// can import a single canonical location.
///
/// The actual [ThemeModeNotifier] and [themeModeNotifierProvider] live in
/// main.dart to guarantee they are available before [ProviderScope] is built.
/// This file provides a convenience barrel export.
library theme_provider;

export '../main.dart' show themeModeNotifierProvider, themeModeProvider;
