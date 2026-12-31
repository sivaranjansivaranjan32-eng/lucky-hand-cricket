import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../../services/match_awards.dart';
import '../../widgets/common_widgets.dart';
import 'match_history_screen.dart';
import 'profile_management_screen.dart';
import 'statistics_screen.dart';

class ProfileTab extends StatelessWidget {
  final AppState appState;
  const ProfileTab({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final p = appState.profile;
    final email = appState.privateSettings?.email ?? appState.session?.email ?? '';

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        StadiumHeaderCard(
          child: Column(
            children: [
              AvatarBadge(avatarId: p?.avatarId ?? 'bat_gold', size: 84),
              const SizedBox(height: 12),
              Text(
                p?.displayName ?? 'Cricket Player',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                email,
                style: const TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(180, 42),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfileManagementScreen(appState: appState),
                  ),
                ),
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Edit Profile'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'CAREER STATISTICS',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.trophyGold,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => StatisticsScreen(appState: appState)),
              ),
              child: const Text('Detailed Stats'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: [
            StatTile(label: 'Matches Played', value: '${p?.matchesPlayed ?? 0}', icon: Icons.sports_cricket),
            StatTile(label: 'Matches Won', value: '${p?.matchesWon ?? 0}', icon: Icons.emoji_events, accentColor: AppColors.brightTurf),
            StatTile(label: 'Matches Lost', value: '${p?.matchesLost ?? 0}', icon: Icons.trending_down, accentColor: AppColors.wicketRed),
            StatTile(label: 'Runs Scored', value: '${p?.runsScored ?? 0}', icon: Icons.scoreboard),
            StatTile(label: 'Fours (4s)', value: '${p?.fours ?? 0}', icon: Icons.looks_4, accentColor: AppColors.boundaryBlue),
            StatTile(label: 'Sixes (6s)', value: '${p?.sixes ?? 0}', icon: Icons.looks_6, accentColor: AppColors.trophyGold),
            StatTile(label: 'Fifties (50s)', value: '${p?.fifties ?? 0}', icon: Icons.military_tech),
            StatTile(label: 'Hundreds (100s)', value: '${p?.hundreds ?? 0}', icon: Icons.workspace_premium, accentColor: AppColors.trophyGold),
            StatTile(label: 'Wickets', value: '${p?.wickets ?? 0}', icon: Icons.bolt, accentColor: AppColors.warmAmber),
            StatTile(label: 'Highest Score', value: '${p?.highestScore ?? 0}', icon: Icons.star, accentColor: AppColors.brightTurf),
          ],
        ),
        if ((p?.earnedBadges ?? const {}).isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'ACHIEVEMENTS & REWARD BADGES',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.trophyGold,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: (p!.earnedBadges.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value)))
                .map((e) => Chip(
                      label: Text('${RewardBadge.emojiMap[e.key] ?? '🏅'} ${e.key} ×${e.value}'),
                      backgroundColor: AppColors.cardSurface,
                    ))
                .toList(),
          ),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'RECENT MATCH HISTORY',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.trophyGold,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MatchHistoryScreen(appState: appState)),
              ),
              child: const Text('See All'),
            ),
          ],
        ),
        if (appState.matchHistory.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No completed matches yet. Play a match to automatically track your real career statistics!',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          )
        else
          ...appState.matchHistory.take(5).map((rec) {
            final isWin = rec.result == 'won';
            final isTie = rec.result == 'tied';
            final color = isWin
                ? AppColors.brightTurf
                : (isTie ? AppColors.trophyGold : AppColors.wicketRed);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.2),
                  child: Text(
                    isWin ? 'W' : (isTie ? 'T' : 'L'),
                    style: TextStyle(color: color, fontWeight: FontWeight.w900),
                  ),
                ),
                title: Text('vs ${rec.opponentName}'),
                subtitle: Text(
                  '${rec.runsScored} runs • ${rec.wicketsTaken} wkts • ${rec.oversPlayed} ov',
                ),
                trailing: Text(
                  rec.result.toUpperCase(),
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
              ),
            );
          }),
      ],
    );
  }
}
