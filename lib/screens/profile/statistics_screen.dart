import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

class StatisticsScreen extends StatelessWidget {
  final AppState appState;
  const StatisticsScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final p = appState.profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Career Statistics')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          StadiumHeaderCard(
            child: Column(
              children: [
                Text(
                  p?.displayName ?? 'Player',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Win Rate: ${(p?.winPercentage ?? 0).toStringAsFixed(1)}%  •  '
                  'Avg: ${(p?.battingAverage ?? 0).toStringAsFixed(1)}',
                  style: const TextStyle(
                    color: AppColors.trophyGold,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              StatTile(label: 'Matches Played', value: '${p?.matchesPlayed ?? 0}', icon: Icons.sports_cricket),
              StatTile(label: 'Matches Won', value: '${p?.matchesWon ?? 0}', icon: Icons.emoji_events, accentColor: AppColors.brightTurf),
              StatTile(label: 'Matches Lost', value: '${p?.matchesLost ?? 0}', icon: Icons.trending_down, accentColor: AppColors.wicketRed),
              StatTile(label: 'Total Runs', value: '${p?.runsScored ?? 0}', icon: Icons.scoreboard),
              StatTile(label: 'Highest Score', value: '${p?.highestScore ?? 0}', icon: Icons.star, accentColor: AppColors.trophyGold),
              StatTile(label: 'Total Wickets', value: '${p?.wickets ?? 0}', icon: Icons.bolt, accentColor: AppColors.warmAmber),
              StatTile(label: 'Fours (4s)', value: '${p?.fours ?? 0}', icon: Icons.looks_4, accentColor: AppColors.boundaryBlue),
              StatTile(label: 'Sixes (6s)', value: '${p?.sixes ?? 0}', icon: Icons.looks_6, accentColor: AppColors.trophyGold),
              StatTile(label: 'Fifties (50s)', value: '${p?.fifties ?? 0}', icon: Icons.military_tech),
              StatTile(label: 'Hundreds (100s)', value: '${p?.hundreds ?? 0}', icon: Icons.workspace_premium, accentColor: AppColors.trophyGold),
            ],
          ),
        ],
      ),
    );
  }
}
