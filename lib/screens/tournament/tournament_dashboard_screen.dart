import 'dart:math';
import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/match_models.dart';
import '../../models/tournament_models.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../games/computer_match_screen.dart';

class TournamentDashboardScreen extends StatefulWidget {
  final AppState appState;
  final BccTournament tournament;

  const TournamentDashboardScreen({
    super.key,
    required this.appState,
    required this.tournament,
  });

  @override
  State<TournamentDashboardScreen> createState() => _TournamentDashboardScreenState();
}

class _TournamentDashboardScreenState extends State<TournamentDashboardScreen> {
  late BccTournament _t;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _t = widget.tournament;
  }

  String get _userTeamName {
    final ut = _t.teams.where((t) => t.isUserTeam).toList();
    return ut.isNotEmpty ? ut.first.name : '';
  }

  bool _involvesUserTeam(TournamentFixture fx) =>
      _userTeamName.isNotEmpty && (fx.teamA == _userTeamName || fx.teamB == _userTeamName);

  void _playFixtureLive(TournamentFixture fx) {
    final userIsA = fx.teamA == _userTeamName;
    final playerTeam = userIsA ? fx.teamA : fx.teamB;
    final oppTeam = userIsA ? fx.teamB : fx.teamA;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ComputerMatchScreen(
          appState: widget.appState,
          matchTitle: '${_t.name} • ${fx.stage}',
          playerTeamLabel: playerTeam,
          opponentLabel: oppTeam,
          defaultOvers: 2,
          defaultWickets: 3,
          defaultDifficulty: ComputerDifficulty.medium,
          autoStart: true,
          tournamentName: _t.name,
          onMatchCompleted: (eng) async {
            final scoreA = userIsA ? eng.playerRuns : eng.opponentRuns;
            final wktsA = userIsA ? eng.opponentWicketsTaken : eng.playerWicketsTaken;
            final scoreB = userIsA ? eng.opponentRuns : eng.playerRuns;
            final wktsB = userIsA ? eng.playerWicketsTaken : eng.opponentWicketsTaken;
            final winner = eng.result == 'won'
                ? playerTeam
                : (eng.result == 'lost' ? oppTeam : fx.teamA);
            await _applyFixtureResult(
              fx: fx,
              scoreA: scoreA,
              wktsA: wktsA,
              scoreB: scoreB,
              wktsB: wktsB,
              winner: winner,
            );
          },
        ),
      ),
    );
  }

  Future<void> _simulateFixture(TournamentFixture fx) async {
    final scoreA = 18 + _rng.nextInt(42);
    final wktsA = 1 + _rng.nextInt(5);
    int scoreB = 18 + _rng.nextInt(42);
    if (scoreB == scoreA) scoreB += 1;
    final wktsB = 1 + _rng.nextInt(5);
    final winner = scoreA > scoreB ? fx.teamA : fx.teamB;
    await _applyFixtureResult(
      fx: fx,
      scoreA: scoreA,
      wktsA: wktsA,
      scoreB: scoreB,
      wktsB: wktsB,
      winner: winner,
    );
  }

  Future<void> _applyFixtureResult({
    required TournamentFixture fx,
    required int scoreA,
    required int wktsA,
    required int scoreB,
    required int wktsB,
    required String winner,
  }) async {
    final updatedFixtures = _t.fixtures.map((f) {
      if (f.id == fx.id) {
        return f.copyWith(
          teamAScore: scoreA,
          teamAWickets: wktsA,
          teamBScore: scoreB,
          teamBWickets: wktsB,
          status: 'completed',
          winner: winner,
        );
      }
      return f;
    }).toList();

    final standings = _recomputeStandings(_t.teams, updatedFixtures);
    String status = _t.status;
    String champion = _t.winnerTeamName;

    // Auto-generate Semi-Finals when all Group fixtures finish
    final groupDone = updatedFixtures
        .where((f) => f.stage == 'Group')
        .every((f) => f.status == 'completed');
    final hasSemis = updatedFixtures.any((f) => f.stage.startsWith('Semi-Final'));
    if (groupDone && !hasSemis && standings.length >= 4) {
      updatedFixtures.addAll([
        TournamentFixture(
          id: 'sf_1',
          stage: 'Semi-Final 1',
          teamA: standings[0].teamName,
          teamB: standings[3].teamName,
        ),
        TournamentFixture(
          id: 'sf_2',
          stage: 'Semi-Final 2',
          teamA: standings[1].teamName,
          teamB: standings[2].teamName,
        ),
      ]);
      status = 'semifinal';
    }

    // Auto-generate Final when both Semi-Finals finish
    final semis = updatedFixtures.where((f) => f.stage.startsWith('Semi-Final')).toList();
    final hasFinal = updatedFixtures.any((f) => f.stage == 'Final');
    if (semis.length == 2 && semis.every((s) => s.status == 'completed') && !hasFinal) {
      updatedFixtures.add(TournamentFixture(
        id: 'final_1',
        stage: 'Final',
        teamA: semis[0].winner,
        teamB: semis[1].winner,
      ));
      status = 'final';
    }

    // Crown Winner after Final completes
    final finalMatch = updatedFixtures.where((f) => f.stage == 'Final').toList();
    if (finalMatch.isNotEmpty && finalMatch.first.status == 'completed') {
      champion = finalMatch.first.winner;
      status = 'completed';
    }

    final updated = BccTournament(
      tournamentId: _t.tournamentId,
      ownerUid: _t.ownerUid,
      type: _t.type,
      name: _t.name,
      format: _t.format,
      countryCode: _t.countryCode,
      countryName: _t.countryName,
      squadPlayerIds: _t.squadPlayerIds,
      captainPlayerId: _t.captainPlayerId,
      rulesSummary: _t.rulesSummary,
      status: status,
      teams: _t.teams,
      fixtures: updatedFixtures,
      standings: standings,
      winnerTeamName: champion,
      participantUids: _t.participantUids,
      createdAt: _t.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );

    if (mounted) {
      setState(() => _t = updated);
    }
    await widget.appState.saveTournament(updated);
    if (mounted) {
      widget.appState.accessibility.announce(
        context,
        '$winner won ${fx.stage}: ${fx.teamA} $scoreA versus ${fx.teamB} $scoreB.',
      );
    }
  }

  List<TournamentStanding> _recomputeStandings(
    List<TournamentTeamEntry> teams,
    List<TournamentFixture> fixtures,
  ) {
    final map = <String, TournamentStanding>{
      for (final t in teams) t.name: TournamentStanding(teamName: t.name),
    };
    for (final f in fixtures.where((f) => f.stage == 'Group' && f.status == 'completed')) {
      final a = map[f.teamA];
      final b = map[f.teamB];
      if (a == null || b == null) continue;
      final aWon = f.winner == f.teamA;
      final diff = (f.teamAScore - f.teamBScore) / 20.0;
      map[f.teamA] = TournamentStanding(
        teamName: a.teamName,
        played: a.played + 1,
        won: a.won + (aWon ? 1 : 0),
        lost: a.lost + (aWon ? 0 : 1),
        points: a.points + (aWon ? 2 : 0),
        nrr: a.nrr + diff,
      );
      map[f.teamB] = TournamentStanding(
        teamName: b.teamName,
        played: b.played + 1,
        won: b.won + (aWon ? 0 : 1),
        lost: b.lost + (aWon ? 1 : 0),
        points: b.points + (aWon ? 0 : 2),
        nrr: b.nrr - diff,
      );
    }
    return map.values.toList()
      ..sort((x, y) {
        final pCmp = y.points.compareTo(x.points);
        return pCmp != 0 ? pCmp : y.nrr.compareTo(x.nrr);
      });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_t.name),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Fixtures'),
              Tab(text: 'Points Table'),
              Tab(text: 'Teams'),
            ],
          ),
        ),
        body: Column(
          children: [
            if (_t.winnerTeamName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: StadiumHeaderCard(
                  child: Row(
                    children: [
                      const Text('🏆', style: TextStyle(fontSize: 40)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TOURNAMENT CHAMPION',
                              style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 12),
                            ),
                            Text(
                              _t.winnerTeamName,
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildFixturesTab(),
                  _buildStandingsTab(),
                  _buildTeamsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFixturesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _t.fixtures.length,
      itemBuilder: (_, i) {
        final fx = _t.fixtures[i];
        final done = fx.status == 'completed';
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fx.stage.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.trophyGold,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${fx.teamA}  vs  ${fx.teamB}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 6),
                if (done)
                  Text(
                    'Score: ${fx.teamAScore}/${fx.teamAWickets} — ${fx.teamBScore}/${fx.teamBWickets}\n'
                    'Winner: ${fx.winner}',
                    style: const TextStyle(color: AppColors.brightTurf, fontWeight: FontWeight.w700),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (_involvesUserTeam(fx)) ...[
                        TextButton(
                          onPressed: () => _simulateFixture(fx),
                          child: const Text('Quick Sim'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(minimumSize: const Size(135, 40)),
                          onPressed: () => _playFixtureLive(fx),
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: const Text('Play Live'),
                        ),
                      ] else
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(minimumSize: const Size(140, 40)),
                          onPressed: () => _simulateFixture(fx),
                          icon: const Icon(Icons.fast_forward, size: 18),
                          label: const Text('Simulate'),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStandingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Team')),
            DataColumn(label: Text('P')),
            DataColumn(label: Text('W')),
            DataColumn(label: Text('L')),
            DataColumn(label: Text('Pts')),
            DataColumn(label: Text('NRR')),
          ],
          rows: _t.standings
              .map(
                (s) => DataRow(
                  cells: [
                    DataCell(Text(s.teamName, style: const TextStyle(fontWeight: FontWeight.w700))),
                    DataCell(Text('${s.played}')),
                    DataCell(Text('${s.won}')),
                    DataCell(Text('${s.lost}')),
                    DataCell(Text('${s.points}', style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900))),
                    DataCell(Text(s.nrr.toStringAsFixed(2))),
                  ],
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildTeamsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _t.teams.length,
      itemBuilder: (_, i) {
        final team = _t.teams[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: Text(team.flagEmoji, style: const TextStyle(fontSize: 28)),
            title: Text(team.name, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('Captain: ${team.captainName}'),
            trailing: team.isUserTeam
                ? const Chip(label: Text('YOUR TEAM'))
                : null,
          ),
        );
      },
    );
  }
}
