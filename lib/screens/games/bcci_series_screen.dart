import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../data/players_catalog.dart';
import '../../models/match_models.dart';
import '../../models/series_models.dart';
import '../../services/app_state.dart';
import '../../services/hand_cricket_engine.dart';
import '../../widgets/common_widgets.dart';
import 'computer_match_screen.dart';

/// BCCI Series — Computer mode allowing users to create 3, 5, or 7-match cricket
/// series against computer-controlled international/BCCI teams, play every match
/// live, and track cumulative series stats, Player of the Series & Trophy Winner.
class BcciSeriesScreen extends StatefulWidget {
  final AppState appState;
  const BcciSeriesScreen({super.key, required this.appState});

  @override
  State<BcciSeriesScreen> createState() => _BcciSeriesScreenState();
}

class _BcciSeriesScreenState extends State<BcciSeriesScreen> {
  Future<void> _createSeries() async {
    final nameCtrl = TextEditingController(text: 'BCCI Champions Series');
    String format = 'T20 Series';
    String oppCode = 'AU';
    int totalMatches = 3;
    int overs = 2;
    int wickets = 3;
    ComputerDifficulty diff = ComputerDifficulty.medium;
    String squadId = widget.appState.savedSquads.isNotEmpty
        ? widget.appState.savedSquads.first.id
        : '';

    final created = await showModalBottomSheet<CricketSeries>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.darkSurface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              top: 18,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Create BCCI Series (vs Computer)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Series Name'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: format,
                    decoration: const InputDecoration(labelText: 'Series Format'),
                    items: const [
                      DropdownMenuItem(value: 'T20 Series', child: Text('T20 Series')),
                      DropdownMenuItem(value: 'ODI Series', child: Text('ODI Series')),
                      DropdownMenuItem(value: 'Test-Style Series', child: Text('Test-Style Series')),
                    ],
                    onChanged: (v) => setS(() => format = v ?? 'T20 Series'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: oppCode,
                    decoration: const InputDecoration(labelText: 'Opponent Team (Computer AI)'),
                    items: PlayersCatalog.countries
                        .map((c) => DropdownMenuItem(
                              value: c.code,
                              child: Text('${c.flagEmoji}  ${c.name} XI'),
                            ))
                        .toList(),
                    onChanged: (v) => setS(() => oppCode = v ?? 'AU'),
                  ),
                  if (widget.appState.savedSquads.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: squadId,
                      decoration: const InputDecoration(labelText: 'Your Saved Squad'),
                      items: widget.appState.savedSquads
                          .map((s) => DropdownMenuItem(
                                value: s.id,
                                child: Text('${s.name} (${s.playerIds.length} players)'),
                              ))
                          .toList(),
                      onChanged: (v) => setS(() => squadId = v ?? ''),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text('Matches in Series: $totalMatches'),
                  Wrap(
                    spacing: 8,
                    children: [3, 5, 7].map((n) {
                      return ChoiceChip(
                        selected: totalMatches == n,
                        label: Text('$n Matches'),
                        onSelected: (_) => setS(() => totalMatches = n),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Text('Overs per Match: $overs  •  Wickets: $wickets'),
                  Slider(
                    value: overs.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    onChanged: (v) => setS(() => overs = v.round()),
                  ),
                  Slider(
                    value: wickets.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    onChanged: (v) => setS(() => wickets = v.round()),
                  ),
                  DropdownButtonFormField<ComputerDifficulty>(
                    value: diff,
                    decoration: const InputDecoration(labelText: 'AI Difficulty'),
                    items: ComputerDifficulty.values
                        .map((d) => DropdownMenuItem(value: d, child: Text(d.label)))
                        .toList(),
                    onChanged: (v) => setS(() => diff = v ?? ComputerDifficulty.medium),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () {
                      final opp = PlayersCatalog.countryByCode(oppCode);
                      final userSquad = widget.appState.savedSquads
                          .where((s) => s.id == squadId)
                          .toList();
                      final userTeamName = userSquad.isNotEmpty
                          ? userSquad.first.name
                          : '${widget.appState.profile?.displayName ?? "Player"} XI';
                      final series = CricketSeries(
                        id: 'ser_${DateTime.now().millisecondsSinceEpoch}',
                        name: nameCtrl.text.trim().isEmpty
                            ? 'BCCI Series'
                            : nameCtrl.text.trim(),
                        format: format,
                        userTeamName: userTeamName,
                        opponentTeamName: '${opp.name} XI',
                        opponentFlag: opp.flagEmoji,
                        totalMatches: totalMatches,
                        oversPerMatch: overs,
                        wicketsPerMatch: wickets,
                        difficulty: diff,
                        squadId: squadId,
                        matches: List.generate(
                          totalMatches,
                          (i) => SeriesMatch(matchNumber: i + 1),
                        ),
                        createdAt: DateTime.now().toUtc(),
                      );
                      Navigator.pop(ctx, series);
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Launch BCCI Series'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();

    if (created != null && mounted) {
      await widget.appState.saveSeries(created);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final seriesList = widget.appState.mySeries;
    return Scaffold(
      appBar: AppBar(title: const Text('BCCI Series (vs Computer)')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const StadiumHeaderCard(
            child: Column(
              children: [
                Text('🏏', style: TextStyle(fontSize: 44)),
                SizedBox(height: 8),
                Text(
                  'BCCI Bilateral Series',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 4),
                Text(
                  'Play 3, 5, or 7 live matches vs AI teams. Tracks series standings, '
                  'cumulative runs & wickets, Player of the Series & overall winner!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _createSeries,
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Create New BCCI Series'),
          ),
          const SizedBox(height: 20),
          if (seriesList.isEmpty)
            const InfoBanner(
              message: 'No series created yet. Tap "Create New BCCI Series" to battle an AI rival across 3, 5, or 7 live matches!',
              icon: Icons.emoji_events_outlined,
              color: AppColors.trophyGold,
            )
          else
            ...seriesList.map((ser) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Text(ser.opponentFlag, style: const TextStyle(fontSize: 30)),
                  title: Text(ser.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                    '${ser.format} • ${ser.userTeamName} vs ${ser.opponentTeamName}\n'
                    'Scoreline: ${ser.userWins} - ${ser.opponentWins} (${ser.completedCount}/${ser.totalMatches} played)'
                    '${ser.isCompleted ? "\nWinner: ${ser.seriesWinner}" : ""}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _SeriesDetailScreen(
                          appState: widget.appState,
                          series: ser,
                        ),
                      ),
                    );
                    if (mounted) setState(() {});
                  },
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _SeriesDetailScreen extends StatefulWidget {
  final AppState appState;
  final CricketSeries series;
  const _SeriesDetailScreen({required this.appState, required this.series});

  @override
  State<_SeriesDetailScreen> createState() => _SeriesDetailScreenState();
}

class _SeriesDetailScreenState extends State<_SeriesDetailScreen> {
  late CricketSeries _series;

  @override
  void initState() {
    super.initState();
    _series = widget.series;
  }

  void _playMatch(SeriesMatch match) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ComputerMatchScreen(
          appState: widget.appState,
          matchTitle: '${_series.name} • Match ${match.matchNumber}',
          playerTeamLabel: _series.userTeamName,
          opponentLabel: _series.opponentTeamName,
          defaultOvers: _series.oversPerMatch,
          defaultWickets: _series.wicketsPerMatch,
          defaultDifficulty: _series.difficulty,
          autoStart: true,
          tournamentName: _series.name,
          onMatchCompleted: (eng) async {
            final winner = eng.result == 'won'
                ? 'user'
                : (eng.result == 'lost' ? 'opponent' : 'tied');
            final updatedMatches = _series.matches.map((m) {
              if (m.matchNumber != match.matchNumber) return m;
              return m.copyWith(
                userRuns: eng.playerRuns,
                userWicketsLost: eng.opponentWicketsTaken,
                userOvers: HandCricketEngine.formatOvers(eng.playerBallsFaced),
                opponentRuns: eng.opponentRuns,
                opponentWicketsLost: eng.playerWicketsTaken,
                opponentOvers: HandCricketEngine.formatOvers(eng.opponentBallsFaced),
                userFours: eng.playerFours,
                userSixes: eng.playerSixes,
                userWicketsTaken: eng.playerWicketsTaken,
                opponentFours: eng.opponentFours,
                opponentSixes: eng.opponentSixes,
                opponentWicketsTaken: eng.opponentWicketsTaken,
                winner: winner,
                summary: eng.resultSummary,
                status: 'completed',
              );
            }).toList();
            final updated = _series.copyWith(matches: updatedMatches);
            await widget.appState.saveSeries(updated);
            if (mounted) {
              setState(() => _series = updated);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_series.name)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          StadiumHeaderCard(
            child: Column(
              children: [
                Text(
                  _series.isCompleted ? '🏆 SERIES COMPLETE' : _series.format.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.trophyGold,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_series.userTeamName}  ${_series.userWins} - ${_series.opponentWins}  ${_series.opponentTeamName}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your Total: ${_series.userTotalRuns} runs (${_series.userTotalFours}×4, ${_series.userTotalSixes}×6) • ${_series.userTotalWickets} wkts',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                if (_series.isCompleted) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Winner: ${_series.seriesWinner}',
                    style: const TextStyle(
                      color: AppColors.brightTurf,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'Player of the Series: ${_series.playerOfTheSeries}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.trophyGold, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'SERIES SCHEDULE',
            style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, letterSpacing: 1.1),
          ),
          const SizedBox(height: 10),
          ..._series.matches.map((m) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text('Match ${m.matchNumber} of ${_series.totalMatches}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: m.isCompleted
                    ? Text(
                        '${_series.userTeamName}: ${m.userRuns}/${m.userWicketsLost} (${m.userOvers})\n'
                        '${_series.opponentTeamName}: ${m.opponentRuns}/${m.opponentWicketsLost} (${m.opponentOvers})\n'
                        '${m.summary}',
                      )
                    : Text('${_series.oversPerMatch} overs • ${_series.wicketsPerMatch} wickets • ${_series.difficulty.label} AI'),
                isThreeLine: m.isCompleted,
                trailing: m.isCompleted
                    ? const Icon(Icons.check_circle, color: AppColors.brightTurf)
                    : ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(minimumSize: const Size(110, 40)),
                        onPressed: () => _playMatch(m),
                        icon: const Icon(Icons.play_arrow, size: 18),
                        label: const Text('Play'),
                      ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
