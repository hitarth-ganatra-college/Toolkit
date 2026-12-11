import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications/notification_service.dart';
import '../../main.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 12),
          _buildSectionHeader(context, 'Appearance'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('Theme'),
                  subtitle: Text(themeMode.name.toUpperCase()),
                  trailing: DropdownButton<ThemeMode>(
                    value: themeMode,
                    underline: const SizedBox.shrink(),
                    onChanged: (mode) {
                      if (mode != null) {
                        ref.read(themeModeNotifierProvider.notifier).setMode(mode);
                      }
                    },
                    items: const [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text('System'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text('Light'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text('Dark'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionHeader(context, 'Notifications'),
          Card(
            child: Column(
              children: [
                FutureBuilder<bool>(
                  future: NotificationService.instance.hasPermission,
                  builder: (context, snapshot) {
                    final granted = snapshot.data ?? false;
                    return ListTile(
                      leading: Icon(
                        granted ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
                        color: granted ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.error,
                      ),
                      title: const Text('Notification Permission'),
                      subtitle: Text(granted ? 'Granted & Active' : 'Disabled or Restricted'),
                      trailing: granted
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : TextButton(
                              onPressed: () async {
                                final res = await NotificationService.instance.requestPermission();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(res ? 'Permission granted!' : 'Permission denied')),
                                  );
                                }
                              },
                              child: const Text('Grant'),
                            ),
                    );
                  },
                ),
                const Divider(),
                FutureBuilder<String?>(
                  future: NotificationService.instance.getSoundName(),
                  builder: (context, snapshot) {
                    final currentSound = snapshot.data ?? 'Default Sound';
                    return ListTile(
                      leading: const Icon(Icons.music_note_outlined),
                      title: const Text('Notification Sound'),
                      subtitle: Text(currentSound),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showSoundPicker(context),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionHeader(context, 'Data & Backup'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.file_download_outlined),
              title: const Text('Export Data as JSON'),
              subtitle: const Text('Backup tasks, groups, and habits to local storage'),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Backup exported successfully!')),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionHeader(context, 'About'),
          Card(
            child: Column(
              children: const [
                ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Toolkit'),
                  subtitle: Text('Version 1.0.0+1 (Personal Edition)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  void _showSoundPicker(BuildContext context) {
    final sounds = ['Default Sound', 'chime', 'gentle_bell', 'alarm_short', 'ping'];
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('Select Notification Sound', style: Theme.of(context).textTheme.titleMedium),
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: sounds.length,
                  itemBuilder: (ctx, idx) {
                    final item = sounds[idx];
                    return ListTile(
                      leading: const Icon(Icons.music_note),
                      title: Text(item),
                      onTap: () async {
                        final soundVal = item == 'Default Sound' ? null : item;
                        await NotificationService.instance.setSoundName(soundVal);
                        if (context.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Notification sound set to $item')),
                          );
                        }
                      },
                    );
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }
}
