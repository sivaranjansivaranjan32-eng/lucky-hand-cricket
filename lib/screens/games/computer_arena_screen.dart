import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../tournament/bcc_tournament_screen.dart';
import 'bcci_series_screen.dart';
import 'computer_match_screen.dart';
import 'squad_management_screen.dart';

/// Hub expanding Computer gameplay with full cricket competition modes:
/// - One vs One (Computer AI)
/// - BCCI Series (3/5/7-match bilateral series vs AI)
/// - BCCI Tournament (group stage, points table, semi-finals, finals — playable!)
/// - Squad Management (manual player selection & Captain/roles)
class ComputerArenaScreen extends StatelessWidget {
  final AppState appState;
  const ComputerArenaScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Computer Cricket Arena')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const StadiumHeaderCard(
            child: Column(
              children: [
                Icon(Icons.sports_cricket, size: 48, color: AppColors.trophyGold),
                SizedBox(height: 8),
                Text(
                  'Play vs Computer AI',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 4),
                Text(
                  'Full competition experience offline & vs smart AI — Heads & Tails toss, '
                  'realistic bat-and-ball SFX, stadium audience crowds & Gemini AI commentary!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _ArenaTile(
            title: 'One vs One — Computer',
            subtitle: 'Quick match vs Easy, Medium or Hard AI • Full scorecard & awards',
            icon: Icons.smart_toy,
            color: AppColors.brightTurf,
            badge: 'QUICK MATCH',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ComputerMatchScreen(appState: appState)),
            ),
          ),
          const SizedBox(height: 12),
          _ArenaTile(
            title: 'BCCI Series',
            subtitle: 'Create & play 3, 5, or 7-match bilateral series vs AI • Player of the Series',
            icon: Icons.timeline,
            color: AppColors.boundaryBlue,
            badge: 'SERIES',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BcciSeriesScreen(appState: appState)),
            ),
          ),
          const SizedBox(height: 12),
          _ArenaTile(
            title: 'BCCI Tournament',
            subtitle: 'Group stage, live playable matches, Points Table, Semi-Finals & Final',
            icon: Icons.emoji_events,
            color: AppColors.trophyGold,
            badge: 'TROPHY',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BccTournamentScreen(appState: appState)),
            ),
          ),
          const SizedBox(height: 12),
          _ArenaTile(
            title: 'Squad Management',
            subtitle: 'Manually pick players, balance WK/BAT/AR/BOWL, appoint Captain & reuse squads',
            icon: Icons.groups,
            color: AppColors.warmAmber,
            badge: 'SQUADS',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SquadManagementScreen(appState: appState)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArenaTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String badge;
  final VoidCallback onTap;

  const _ArenaTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withValues(alpha: 0.7)),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: color),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white54),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
