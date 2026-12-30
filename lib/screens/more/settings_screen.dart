import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import 'accessibility_settings_screen.dart';
import 'commentary_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  final AppState appState;
  const SettingsScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final ps = appState.privateSettings;
    final notifEnabled = ps?.notificationsEnabled ?? true;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.mic),
              title: const Text('Commentary Settings'),
              subtitle: const Text('Language, commentators, voices, volume & speed'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CommentarySettingsScreen(appState: appState),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.accessibility_new),
              title: const Text('Accessibility Settings'),
              subtitle: const Text('Visually Impaired Mode, text size & audio cues'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AccessibilitySettingsScreen(appState: appState),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: SwitchListTile(
              title: const Text('Match & Invite Notifications'),
              subtitle: const Text(
                'Friend invites, team invites, tournaments & match completion alerts',
              ),
              value: notifEnabled,
              onChanged: ps == null
                  ? null
                  : (v) async {
                      await appState.savePrivateSettings(
                        ps.copyWith(notificationsEnabled: v),
                      );
                    },
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: SwitchListTile(
              title: const Text('Haptic & Audio Event Feedback'),
              subtitle: const Text('Vibration and audio cues for boundaries and wickets'),
              value: ps?.audioFeedbackEnabled ?? true,
              onChanged: ps == null
                  ? null
                  : (v) async {
                      await appState.savePrivateSettings(
                        ps.copyWith(audioFeedbackEnabled: v),
                      );
                    },
            ),
          ),
        ],
      ),
    );
  }
}
