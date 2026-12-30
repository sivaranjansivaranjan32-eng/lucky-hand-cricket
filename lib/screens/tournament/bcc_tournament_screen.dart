import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import 'bcc_wizard_screen.dart';
import 'tournament_dashboard_screen.dart';

class BccTournamentScreen extends StatelessWidget {
  final AppState appState;
  const BccTournamentScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final tournaments = appState.myTournaments;

    return Scaffold(
      appBar: AppBar(title: const Text('BCC Tournament')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const StadiumHeaderCard(
            child: Column(
              children: [
                Text('🏆', style: TextStyle(fontSize: 48)),
                SizedBox(height: 8),
                Text(
                  'BCC Tournament Arena',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 6),
                Text(
                  'Choose format (90 Overs, 2000s, 2010s, 2020s), pick your country, '
                  'build a validated 14-player squad, appoint a captain, and chase the trophy!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () async {
              final created = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => BccWizardScreen(appState: appState)),
              );
              if (created == true && context.mounted) {
                await appState.loadMyTournaments();
              }
            },
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Create New BCC Tournament'),
          ),
          const SizedBox(height: 22),
          Text(
            'MY TOURNAMENTS',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.trophyGold,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
          ),
          const SizedBox(height: 10),
          if (tournaments.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'No tournaments created yet. Tap "Create New BCC Tournament" above to launch your first championship!',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          else
            ...tournaments.map((t) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.trophyGold.withValues(alpha: 0.2),
                      child: const Icon(Icons.emoji_events, color: AppColors.trophyGold),
                    ),
                    title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(
                      '${t.type.toUpperCase()} • ${t.format}'
                      '${t.countryName.isNotEmpty ? ' • ${t.countryName}' : ''}\n'
                      'Status: ${t.status.toUpperCase()}'
                      '${t.winnerTeamName.isNotEmpty ? ' • Winner: ${t.winnerTeamName}' : ''}',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TournamentDashboardScreen(
                          appState: appState,
                          tournament: t,
                        ),
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
