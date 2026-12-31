import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/commentary_models.dart';
import '../../models/match_models.dart';
import '../../services/app_state.dart';
import '../../services/commentary_service.dart';
import '../../services/hand_cricket_engine.dart';
import '../../services/match_awards.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/hand_cricket_pad.dart';
import '../../widgets/live_commentator_sheet.dart';
import 'match_scorecard_screen.dart';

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
  String _latestSpeaker = '';
  String _latestCommentary = '';
  late String _matchId;

  @override
  void dispose() {
    widget.appState.commentary.stop();
    super.dispose();
  }

  void _startSetup() {
    _matchId = 'comp_${DateTime.now().millisecondsSinceEpoch}';
    _statsSaved = false;
    _lastBall = null;
    _latestCommentary = '';
    setState(() {
      _engine = HandCricketEngine(
        totalOvers: _overs,
        totalWickets: _wickets,
        difficulty: _difficulty,
        playerName: widget.appState.profile?.displayName ?? 'Player',
        opponentName: 'Computer (${_difficulty.label})',
      );
    });
    widget.appState.media.playMatchStart();
    widget.appState.accessibility.announce(
      context,
      'Match against Computer started. Choose Odd or Even and pick a toss number.',
    );
  }

  void _doToss(int number) {
    final eng = _engine!;
    final outcome = eng.performToss(playerCalledOdd: _calledOdd, playerNumber: number);
    setState(() {});
    widget.appState.media.vibrate('tap');
    final msg = outcome == TossOutcome.playerWon
        ? 'You won the toss! Choose to bat or bowl first.'
        : 'Computer won the toss. ${eng.isPlayerBatting ? "You are batting first." : "You are bowling first."}';
    widget.appState.accessibility.announce(context, msg);
    if (outcome != TossOutcome.playerWon) {
      _announceMatchStart();
    }
  }

  void _chooseRole(bool bat) {
    _engine!.chooseBatOrBowl(playerBats: bat);
    setState(() {});
    widget.appState.media.playMatchStart();
    _announceMatchStart();
  }

  Future<void> _announceMatchStart() async {
    final eng = _engine!;
    final line = await widget.appState.commentary.announceEvent(
      event: CommentaryEventType.matchStart,
      batsman: eng.isPlayerBatting ? eng.playerName : eng.opponentName,
      score: 0,
      wickets: 0,
    );
    if (mounted) {
      setState(() {
        _latestSpeaker = line.commentator.name;
        _latestCommentary = line.text;
      });
    }
  }

  Future<void> _playBall(int number) async {
    final eng = _engine!;
    final wasPlayerBatting = eng.isPlayerBatting;
    final res = eng.playBall(number);
    setState(() => _lastBall = res);

    // Synchronized cricket sound effects + haptic/vibration feedback
    if (res.matchEnded) {
      await widget.appState.media.playMatchWin();
      await widget.appState.media.vibrate('boundary');
    } else if (res.isWicket) {
      await widget.appState.media.playWicket();
      await widget.appState.media.vibrate('wicket');
    } else if (res.runsScored == 6 || res.isSpecialFive) {
      await widget.appState.media.playBoundarySix();
      await widget.appState.media.vibrate('boundary');
    } else if (res.runsScored == 4) {
      await widget.appState.media.playBoundaryFour();
      await widget.appState.media.vibrate('boundary');
    } else if (res.runsScored == 0) {
      await widget.appState.media.playDotDefense();
      await widget.appState.media.vibrate('hit');
    } else {
      await widget.appState.media.playBatHit();
      await widget.appState.media.vibrate(wasPlayerBatting ? 'bowl' : 'hit');
    }

    // Real multilingual commentary on EVERY ball in Computer Practice mode!
    final evt = CommentaryService.eventForDelivery(
      isWicket: res.isWicket,
      runs: res.runsScored,
      isSpecialFive: res.isSpecialFive,
      hitFifty: res.hitFifty,
      hitHundred: res.hitHundred,
      inningsEnded: res.inningsEnded,
      matchEnded: res.matchEnded,
      result: eng.result,
    );
    final winnerName = eng.result == 'won'
        ? eng.playerName
        : (eng.result == 'lost' ? eng.opponentName : '');
    final line = await widget.appState.commentary.announceEvent(
      event: evt,
      batsman: wasPlayerBatting ? eng.playerName : eng.opponentName,
      score: res.matchEnded
          ? (eng.result == 'won' ? eng.playerRuns : eng.opponentRuns)
          : (res.inningsEnded ? eng.innings1Runs : eng.currentRuns),
      wickets: eng.currentWickets,
      target: eng.targetRuns,
      winner: winnerName,
    );
    if (mounted) {
      setState(() {
        _latestSpeaker = line.commentator.name;
        _latestCommentary = line.text;
      });
    }

    // TalkBack live-region announcement (will NOT cut off active commentary)
    if (mounted) {
      widget.appState.accessibility.announce(
        context,
        res.matchEnded
            ? '${res.description} ${eng.resultSummary}'
            : res.description,
      );
    }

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
      final sc = _buildScorecard(eng);
      final myUid = widget.appState.session?.uid ?? '';
      final myBadges = sc.badgesByUid[myUid] ?? const [];
      if (myBadges.isNotEmpty) {
        await widget.appState.awardBadges(myBadges);
      }
    }
  }

  MatchScorecard _buildScorecard(HandCricketEngine eng) {
    final myUid = widget.appState.session?.uid ?? 'me';
    final pStats = PlayerMatchStats(
      uid: myUid,
      name: eng.playerName,
      avatarId: widget.appState.profile?.avatarId ?? 'bat_gold',
      teamName: eng.playerName,
      runs: eng.playerRuns,
      ballsFaced: eng.playerBallsFaced,
      fours: eng.playerFours,
      sixes: eng.playerSixes,
      wickets: eng.playerWicketsTaken,
      ballsBowled: eng.playerBallsBowled,
      runsConceded: eng.playerRunsConceded,
      isWinner: eng.result == 'won',
      isCaptain: true,
    );
    final cStats = PlayerMatchStats(
      uid: 'computer_ai',
      name: eng.opponentName,
      avatarId: 'star',
      teamName: eng.opponentName,
      runs: eng.opponentRuns,
      ballsFaced: eng.opponentBallsFaced,
      fours: eng.opponentFours,
      sixes: eng.opponentSixes,
      wickets: eng.opponentWicketsTaken,
      ballsBowled: eng.opponentBallsBowled,
      runsConceded: eng.opponentRunsConceded,
      isWinner: eng.result == 'lost',
      isCaptain: true,
    );
    final players = [pStats, cStats];
    final potm = MatchAwardsEngine.selectPlayerOfTheMatch(players);
    final badges = MatchAwardsEngine.computeBadges(players);
    return MatchScorecard(
      matchId: _matchId,
      modeLabel: 'Play with Computer (${_difficulty.label})',
      title: '${eng.playerName} vs ${eng.opponentName}',
      teamAName: eng.playerName,
      teamBName: eng.opponentName,
      teamARuns: eng.playerRuns,
      teamAWickets: eng.opponentWicketsTaken,
      teamAOvers: HandCricketEngine.formatOvers(eng.playerBallsFaced),
      teamBRuns: eng.opponentRuns,
      teamBWickets: eng.playerWicketsTaken,
      teamBOvers: HandCricketEngine.formatOvers(eng.opponentBallsFaced),
      winnerName: eng.result == 'won'
          ? eng.playerName
          : (eng.result == 'lost' ? eng.opponentName : 'Tie'),
      resultSummary: eng.resultSummary,
      playerStats: players,
      fallOfWickets: eng.fallOfWickets,
      playerOfTheMatch: potm,
      badgesByUid: badges,
      playedAt: DateTime.now().toUtc(),
    );
  }

  void _openLiveCommentatorChange() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.darkSurface,
      builder: (_) => LiveCommentatorSheet(
        appState: widget.appState,
        onSwitched: (announcement) {
          if (mounted) {
            setState(() {
              _latestSpeaker = 'Commentary Update';
              _latestCommentary = announcement;
            });
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eng = _engine;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Play with Computer'),
        actions: [
          IconButton(
            tooltip: 'Change Commentary Voice',
            icon: const Icon(Icons.mic),
            onPressed: _openLiveCommentatorChange,
          ),
        ],
      ),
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
                'Numbers 0, 1, 2, 3, 4, 6 • Bowler 6 vs Batter 0 = 5 runs • Live Commentary, Sound & Vibration!',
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
                'Call Odd or Even, then pick your toss number (0, 1, 2, 3, 4, 6).',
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
          showRuleHint: false,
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
        const SizedBox(height: 10),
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
        if (_latestCommentary.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            color: AppColors.darkSurface,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.mic, color: AppColors.trophyGold, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$_latestSpeaker: $_latestCommentary',
                      style: const TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        HandCricketPad(
          isBatting: eng.isPlayerBatting,
          enabled: true,
          onPick: _playBall,
        ),
        const SizedBox(height: 12),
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
    final sc = _buildScorecard(eng);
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
              if (sc.playerOfTheMatch != null) ...[
                const SizedBox(height: 10),
                Text(
                  '🏅 Player of the Match: ${sc.playerOfTheMatch!.player.name}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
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
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MatchScorecardScreen(
                appState: widget.appState,
                scorecard: sc,
              ),
            ),
          ),
          icon: const Icon(Icons.assignment),
          label: const Text('View Full Scorecard & Download/Share'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => setState(() => _engine = null),
          icon: const Icon(Icons.replay),
          label: const Text('Play Again'),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to Dashboard'),
        ),
      ],
    );
  }
}
