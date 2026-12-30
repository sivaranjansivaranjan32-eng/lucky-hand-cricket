import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/match_models.dart';
import '../../services/app_state.dart';
import '../../services/hand_cricket_engine.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/hand_cricket_pad.dart';

class ComputerMatchScreen extends StatefulWidget {
  final AppState appState;
  const ComputerMatchScreen({super.key, required this.appState});

  @override
  State<ComputerMatchScreen> createState() => _ComputerMatchScreenState();
}

class _ComputerMatchScreenState extends State<ComputerMatchScreen> {
  ComputerDifficulty _difficulty = ComputerDifficulty.medium;
  int _overs = 2;
  int _wickets = 3;
  HandCricketEngine? _engine;
  BallDeliveryResult? _lastBall;
  bool _calledOdd = true;
  bool _statsSaved = false;
  late String _matchId;

  void _startSetup() {
    _matchId = 'comp_${DateTime.now().millisecondsSinceEpoch}';
    _statsSaved = false;
    _lastBall = null;
    setState(() {
      _engine = HandCricketEngine(
        totalOvers: _overs,
        totalWickets: _wickets,
        difficulty: _difficulty,
        playerName: widget.appState.profile?.displayName ?? 'Player',
        opponentName: 'Computer (${_difficulty.label})',
      );
    });
    widget.appState.accessibility.announce(
      context,
      'Match against Computer started. Choose Odd or Even and pick a toss number from 1 to 6.',
    );
  }

  void _doToss(int number) {
    final eng = _engine!;
    final outcome = eng.performToss(playerCalledOdd: _calledOdd, playerNumber: number);
    setState(() {});
    final msg = outcome == TossOutcome.playerWon
        ? 'You won the toss! Choose to bat or bowl first.'
        : 'Computer won the toss. ${eng.isPlayerBatting ? "You are batting first." : "You are bowling first."}';
    widget.appState.accessibility.announce(context, msg);
  }

  void _chooseRole(bool bat) {
    _engine!.chooseBatOrBowl(playerBats: bat);
    setState(() {});
    widget.appState.accessibility.announce(
      context,
      bat ? 'You chose to bat first.' : 'You chose to bowl first.',
    );
  }

  Future<void> _playBall(int number) async {
    final eng = _engine!;
    final res = eng.playBall(number);
    setState(() => _lastBall = res);

    if (res.isWicket) {
      widget.appState.accessibility.hapticWicket();
    } else if (res.runsScored == 4 || res.runsScored == 6) {
      widget.appState.accessibility.hapticBoundary();
    } else {
      widget.appState.accessibility.hapticTap();
    }

    String spoken;
    if (res.matchEnded) {
      spoken = '${res.description} ${eng.resultSummary}';
    } else if (res.inningsEnded) {
      spoken =
          '${res.description} First innings ended. Target is ${eng.targetRuns} runs. '
          'Now you are ${eng.isPlayerBatting ? "batting" : "bowling"}.';
    } else if (res.isWicket) {
      spoken = 'Wicket! Both picked ${res.batterPick}. Score is ${eng.currentRuns} for ${eng.currentWickets}.';
    } else {
      spoken = '${res.runsScored} run${res.runsScored == 1 ? "" : "s"}. Current score is ${eng.currentRuns} for ${eng.currentWickets}.';
    }
    widget.appState.accessibility.announce(context, spoken);

    if (res.matchEnded && !_statsSaved) {
      _statsSaved = true;
      await widget.appState.recordCompletedMatch(
        matchId: _matchId,
        mode: GameMode.computer,
        opponentName: eng.opponentName,
        result: eng.result,
        runsScored: eng.playerRuns,
        fours: eng.playerFours,
        sixes: eng.playerSixes,
        wicketsTaken: eng.playerWicketsTaken,
        ballsFaced: eng.playerBallsFaced,
        opponentScore: eng.opponentRuns,
        oversPlayed: HandCricketEngine.formatOvers(eng.currentBalls),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final eng = _engine;
    return Scaffold(
      appBar: AppBar(title: const Text('Play with Computer')),
      body: SafeArea(
        child: eng == null
            ? _buildConfigView()
            : switch (eng.phase) {
                InningsPhase.toss => _buildTossView(eng),
                InningsPhase.tossChoice => _buildTossChoiceView(eng),
                InningsPhase.completed => _buildResultView(eng),
                _ => _buildGameplayView(eng),
              },
      ),
    );
  }

  Widget _buildConfigView() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const StadiumHeaderCard(
          child: Column(
            children: [
              Icon(Icons.smart_toy, size: 46, color: AppColors.trophyGold),
              SizedBox(height: 8),
              Text(
                'Practice vs AI Computer',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              SizedBox(height: 4),
              Text(
                'Sharpen your hand cricket skills anytime — stats save automatically after completed matches.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Select Difficulty',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...ComputerDifficulty.values.map((d) {
          final sel = _difficulty == d;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: RadioListTile<ComputerDifficulty>(
              value: d,
              groupValue: _difficulty,
              onChanged: (v) => setState(() => _difficulty = v!),
              title: Text(d.label, style: TextStyle(fontWeight: sel ? FontWeight.w900 : FontWeight.w700)),
              subtitle: Text(d.description),
            ),
          );
        }),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Overs: $_overs  (${_overs * 6} balls per innings)',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(
                  value: _overs.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  onChanged: (v) => setState(() => _overs = v.round()),
                ),
                const SizedBox(height: 8),
                Text('Wickets per innings: $_wickets',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(
                  value: _wickets.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  onChanged: (v) => setState(() => _wickets = v.round()),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        ElevatedButton.icon(
          onPressed: _startSetup,
          icon: const Icon(Icons.play_arrow),
          label: const Text('Start Practice Match'),
        ),
      ],
    );
  }

  Widget _buildTossView(HandCricketEngine eng) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        StadiumHeaderCard(
          child: Column(
            children: [
              const Text('🪙', style: TextStyle(fontSize: 44)),
              const SizedBox(height: 8),
              const Text(
                'Toss Time!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'Call Odd or Even, then pick your toss number (1–6).',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      selected: _calledOdd,
                      label: const Center(child: Text('ODD')),
                      onSelected: (_) => setState(() => _calledOdd = true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ChoiceChip(
                      selected: !_calledOdd,
                      label: const Center(child: Text('EVEN')),
                      onSelected: (_) => setState(() => _calledOdd = false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        HandCricketPad(
          isBatting: true,
          enabled: true,
          onPick: _doToss,
        ),
      ],
    );
  }

  Widget _buildTossChoiceView(HandCricketEngine eng) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const StadiumHeaderCard(
            child: Column(
              children: [
                Text('🎉', style: TextStyle(fontSize: 48)),
                SizedBox(height: 10),
                Text(
                  'You Won the Toss!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 6),
                Text('What would you like to do first?', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _chooseRole(true),
            icon: const Icon(Icons.sports_cricket),
            label: const Text('Bat First'),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _chooseRole(false),
            icon: const Icon(Icons.sports_baseball),
            label: const Text('Bowl First'),
          ),
        ],
      ),
    );
  }

  Widget _buildGameplayView(HandCricketEngine eng) {
    final battingLabel = eng.isPlayerBatting ? 'YOU ARE BATTING' : 'YOU ARE BOWLING';
    final oversStr = HandCricketEngine.formatOvers(eng.currentBalls);
    final need = eng.currentInnings == 2 ? (eng.targetRuns - eng.currentRuns).clamp(0, 9999) : 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StadiumHeaderCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'INNINGS ${eng.currentInnings} • $battingLabel',
                    style: const TextStyle(
                      color: AppColors.trophyGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '$oversStr / ${eng.totalOvers}.0 ov',
                    style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                label: 'Score ${eng.currentRuns} for ${eng.currentWickets} wickets in $oversStr overs.',
                child: Text(
                  '${eng.currentRuns} / ${eng.currentWickets}',
                  style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900),
                ),
              ),
              if (eng.currentInnings == 2) ...[
                const SizedBox(height: 4),
                Text(
                  'Target: ${eng.targetRuns}  •  Need $need from ${eng.totalBalls - eng.currentBalls} balls',
                  style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_lastBall != null)
          InfoBanner(
            message: _lastBall!.description,
            icon: _lastBall!.isWicket
                ? Icons.dangerous
                : (_lastBall!.runsScored >= 4 ? Icons.celebration : Icons.sports_cricket),
            color: _lastBall!.isWicket
                ? AppColors.wicketRed
                : (_lastBall!.runsScored >= 4 ? AppColors.trophyGold : AppColors.brightTurf),
          ),
        const SizedBox(height: 14),
        HandCricketPad(
          isBatting: eng.isPlayerBatting,
          enabled: true,
          onPick: _playBall,
        ),
        const SizedBox(height: 14),
        if (eng.ballLog.isNotEmpty) ...[
          const Text(
            'Recent Balls',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.trophyGold),
          ),
          const SizedBox(height: 6),
          ...eng.ballLog.take(6).map(
                (entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(entry, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ),
              ),
        ],
      ],
    );
  }

  Widget _buildResultView(HandCricketEngine eng) {
    final won = eng.result == 'won';
    final tied = eng.result == 'tied';
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        StadiumHeaderCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(won ? '🏆' : (tied ? '🤝' : '💪'), style: const TextStyle(fontSize: 54)),
              const SizedBox(height: 10),
              Text(
                won ? 'VICTORY!' : (tied ? 'MATCH TIED' : 'GOOD FIGHT!'),
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                eng.resultSummary,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.trophyGold, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.5,
          children: [
            StatTile(label: 'Your Runs', value: '${eng.playerRuns}', icon: Icons.scoreboard),
            StatTile(label: 'Computer Runs', value: '${eng.opponentRuns}', icon: Icons.smart_toy),
            StatTile(label: 'Fours / Sixes', value: '${eng.playerFours} / ${eng.playerSixes}', icon: Icons.looks_6),
            StatTile(label: 'Wickets Taken', value: '${eng.playerWicketsTaken}', icon: Icons.bolt),
          ],
        ),
        const SizedBox(height: 14),
        const InfoBanner(
          message: 'Match saved! Your career statistics and match history have been updated.',
          icon: Icons.cloud_done,
          color: AppColors.brightTurf,
        ),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: () => setState(() => _engine = null),
          icon: const Icon(Icons.replay),
          label: const Text('Play Again'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to Dashboard'),
        ),
      ],
    );
  }
}
