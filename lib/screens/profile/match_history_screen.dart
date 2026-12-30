import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/match_models.dart';
import '../../services/app_state.dart';

class MatchHistoryScreen extends StatelessWidget {
  final AppState appState;
  const MatchHistoryScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final history = appState.matchHistory;
    return Scaffold(
      appBar: AppBar(title: const Text('Match History')),
      body: history.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No matches played yet.\nComplete a match to view your full match history here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: history.length,
              itemBuilder: (_, i) {
                final rec = history[i];
                final isWin = rec.result == 'won';
                final isTie = rec.result == 'tied';
                final color = isWin
                    ? AppColors.brightTurf
                    : (isTie ? AppColors.trophyGold : AppColors.wicketRed);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'vs ${rec.opponentName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                rec.result.toUpperCase(),
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${GameModeX.fromKey(rec.mode).displayName}'
                          '${rec.tournamentName.isNotEmpty ? ' • ${rec.tournamentName}' : ''}',
                          style: const TextStyle(color: AppColors.trophyGold, fontSize: 12.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your Runs: ${rec.runsScored} (${rec.ballsFaced} balls)  •  '
                          'Opponent: ${rec.opponentScore}\n'
                          '4s: ${rec.fours}  •  6s: ${rec.sixes}  •  '
                          'Wickets: ${rec.wicketsTaken}  •  Overs: ${rec.oversPlayed}',
                          style: const TextStyle(color: Colors.white70, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
