import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../profile/match_history_screen.dart';
import '../profile/profile_management_screen.dart';
import '../profile/statistics_screen.dart';
import 'accessibility_settings_screen.dart';
import 'commentary_settings_screen.dart';
import 'info_screens.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';

class MoreTab extends StatelessWidget {
  final AppState appState;
  const MoreTab({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final items = <_MoreItem>[
      _MoreItem('Settings', 'Notifications & general app preferences', Icons.settings, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(appState: appState)));
      }),
      _MoreItem('Commentary Settings', 'Language, voices, commentators, volume & speed', Icons.mic, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => CommentarySettingsScreen(appState: appState)));
      }),
      _MoreItem('Accessibility Settings', 'Visually Impaired Mode, text size & audio cues', Icons.accessibility_new, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => AccessibilitySettingsScreen(appState: appState)));
      }),
      _MoreItem('Profile Management', 'Edit display name (24h rule) & avatar', Icons.manage_accounts, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileManagementScreen(appState: appState)));
      }),
      _MoreItem('Notifications', 'Invitations, match alerts & updates', Icons.notifications, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => NotificationsScreen(appState: appState)));
      }),
      _MoreItem('Match History', 'View completed matches and scores', Icons.history, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => MatchHistoryScreen(appState: appState)));
      }),
      _MoreItem('Statistics', 'Detailed batting & bowling career numbers', Icons.bar_chart, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => StatisticsScreen(appState: appState)));
      }),
      _MoreItem('Help and Support', 'How to play, accessibility guide & FAQ', Icons.help_outline, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen()));
      }),
      _MoreItem('About Lucky Hand Cricket', 'App version, features & backend info', Icons.info_outline, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
      }),
      _MoreItem('Privacy Policy', 'Data protection, security & player safety', Icons.privacy_tip_outlined, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()));
      }),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ...items.map(
          (item) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(item.icon, color: AppColors.trophyGold),
              title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(item.subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12.5)),
              trailing: const Icon(Icons.chevron_right, color: Colors.white54),
              onTap: item.onTap,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: AppColors.wicketRed.withValues(alpha: 0.16),
          child: ListTile(
            leading: const Icon(Icons.logout, color: AppColors.wicketRed),
            title: const Text(
              'Logout',
              style: TextStyle(color: AppColors.wicketRed, fontWeight: FontWeight.w800),
            ),
            subtitle: const Text('Sign out of your account on this device'),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Logout?'),
                  content: const Text('Are you sure you want to log out of Lucky Hand Cricket?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Logout')),
                  ],
                ),
              );
              if (ok == true) await appState.logout();
            },
          ),
        ),
      ],
    );
  }
}

class _MoreItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  const _MoreItem(this.title, this.subtitle, this.icon, this.onTap);
}
