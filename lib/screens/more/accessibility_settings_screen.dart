import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

class AccessibilitySettingsScreen extends StatelessWidget {
  final AppState appState;
  const AccessibilitySettingsScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final ps = appState.privateSettings;
    final vi = appState.isVisuallyImpaired;
    final scale = appState.textScaleFactor;

    return Scaffold(
      appBar: AppBar(title: const Text('Accessibility Settings')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          InfoBanner(
            message: vi
                ? 'Visually Impaired Mode is ON. High contrast, larger touch targets, and spoken game announcements are active.'
                : 'Standard mode is active. Turn on Visually Impaired Mode for full TalkBack-optimized high-contrast gameplay.',
            icon: Icons.accessibility_new,
            color: vi ? AppColors.trophyGold : AppColors.boundaryBlue,
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              title: const Text(
                'Visually Impaired Mode',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text(
                'High-contrast theme, extra-large targets, spoken scores, wickets & tournament info',
              ),
              value: vi,
              onChanged: ps == null
                  ? null
                  : (v) async {
                      await appState.savePrivateSettings(
                        ps.copyWith(isVisuallyImpaired: v),
                      );
                      if (!context.mounted) return;
                      await appState.accessibility.announce(
                        context,
                        v
                            ? 'Visually Impaired Mode Enabled.'
                            : 'Visually Impaired Mode Disabled.',
                        forceSpeak: v,
                      );
                    },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Text Size: ${(scale * 100).round()}%',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    value: scale.clamp(0.85, 1.5),
                    min: 0.85,
                    max: 1.5,
                    divisions: 13,
                    onChanged: ps == null
                        ? null
                        : (v) {
                            appState.savePrivateSettings(
                              ps.copyWith(textScaleFactor: v),
                            );
                          },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              title: const Text('Spoken & Haptic Game Cues'),
              subtitle: const Text('Announces number picks, runs, boundaries, wickets & results'),
              value: ps?.audioFeedbackEnabled ?? true,
              onChanged: ps == null
                  ? null
                  : (v) => appState.savePrivateSettings(
                        ps.copyWith(audioFeedbackEnabled: v),
                      ),
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () {
              appState.accessibility.announce(
                context,
                'Four runs. Your current score is 24. TalkBack announcement test successful.',
                forceSpeak: true,
              );
            },
            icon: const Icon(Icons.record_voice_over),
            label: const Text('Test Spoken Score Announcement'),
          ),
        ],
      ),
    );
  }
}
