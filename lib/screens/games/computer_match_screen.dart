import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/commentary_models.dart';
import '../../models/match_models.dart';
import '../../services/app_state.dart';
import '../../services/commentary_service.dart';
import '../../services/hand_cricket_engine.dart';
import '../../services/match_awards.dart';
import '../../widgets/coin_toss_widget.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/hand_cricket_pad.dart';
import '../../widgets/live_commentator_sheet.dart';
import 'match_scorecard_screen.dart';

class ComputerMatchScreen extends StatefulWidget {
  final AppState appState;
  final String? matchTitle;
  final String? playerTeamLabel;
  final String? opponentLabel;
  final int defaultOvers;
  final int defaultWickets;
  final ComputerDifficulty defaultDifficulty;
  final bool autoStart;
  final String? tournamentName;
  final void Function(HandCricketEngine engine)? onMatchCompleted;

  const ComputerMatchScreen({
    super.key,
    required this.appState,
    this.matchTitle,
    this.playerTeamLabel,
    this.opponentLabel,
    this.defaultOvers = 2,
    this.defaultWickets = 3,
    this.defaultDifficulty = ComputerDifficulty.medium,
    this.autoStart = false,
    this.tournamentName,
    this.onMatchCompleted,
  });

  @override
  State<ComputerMatchScreen> createState() => _ComputerMatchScreenState();
}

class _ComputerMatchScreenState extends State<ComputerMatchScreen> {
  late ComputerDifficulty _difficulty;
  late int _overs;
  late int _wickets;
  HandCricketEngine? _engine;
  BallDeliveryResult? _lastBall;
  CoinSide? _tossCalled;
  CoinSide? _tossLanded;
  bool? _tossWon;
  bool _tossBannerShown = false;
  bool _statsSaved = false;
  bool _callbackFired = false;
  String _latestSpeaker = '';
  String _latestCommentary = '';
  String _latestSourceBadge = '';
  late String _matchId;

  @override
  void initState() {
    super.initState();
    _difficulty = widget.defaultDifficulty;
    _overs = widget.defaultOvers;
    _wickets = widget.defaultWickets;
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startSetup();
      });
    }
  }

  @override
  void dispose() {
    widget.appState.commentary.stop();
    widget.appState.media.stopStadiumCrowd();
    super.dispose();
  }

  void _startSetup() {
    _matchId = 'comp_${DateTime.now().millisecondsSinceEpoch}';
    _statsSaved = false;
    _callbackFired = false;
    _lastBall = null;
    _tossCalled = null;
    _tossLanded = null;
    _tossWon = null;
    _tossBannerShown = false;
    _latestCommentary = '';
    _latestSourceBadge = '';
    setState(() {
      _engine = HandCricketEngine(
        totalOvers: _overs,
        totalWickets: _wickets,
        difficulty: _difficulty,
        playerName: widget.playerTeamLabel ?? widget.appState.profile?.displayName ?? 'Player',
        opponentName: widget.opponentLabel ?? 'Computer (${_difficulty.label})',
      );
    });
    widget.appState.media.playMatchStart();
    widget.appState.accessibility.announce(
      context,
      'Match started. Choose Heads or Tails for the coin toss.',
    );
  }

  Future<void> _onCoinCall(CoinSide called) async {
    final eng = _engine!;
    final outcome = eng.performCoinToss(called);
    setState(() {
      _tossCalled = called;
      _tossLanded = outcome.actualSide;
      _tossWon = outcome.playerWon;
      _tossBannerShown = !outcome.playerWon;
    });
    await widget.appState.media.vibrate('tap');

    final msg = outcome.playerWon
        ? 'Coin landed on ${outcome.actualSide.label}! You won the toss! Choose Bat or Bowl first.'
        : 'Coin landed on ${outcome.actualSide.label}! You lost the toss! ${eng.isPlayerBatting ? "You are batting first." : "You are bowling first."}';
    if (mounted) {
      widget.appState.accessibility.announce(context, msg);
    }
    if (!outcome.playerWon) {
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
      setState(() => _tossBannerShown = false);
      await widget.appState.media.startStadiumCrowd();
      _announceMatchStart();
    }
  }

  Future<void> _chooseRole(bool bat) async {
    _engine!.chooseBatOrBowl(playerBats: bat);
    setState(() {});
    await widget.appState.media.playMatchStart();
    await widget.appState.media.startStadiumCrowd();
    _announceMatchStart();
  }

  Future<void> _announceMatchStart() async {
    final eng = _engine!;
    final ctx = MatchCommentaryContext(
      eventKey: '${_matchId}_start',
      event: CommentaryEventType.matchStart,
      batsman: eng.isPlayerBatting ? eng.playerName : eng.opponentName,
      bowler: eng.isPlayerBatting ? eng.opponentName : eng.playerName,
      score: 0,
      wickets: 0,
      totalWickets: eng.totalWickets,
      oversFormatted: '0.0',
      totalOvers: eng.totalOvers,
      innings: 1,
    );
    final line = await widget.appState.commentary.announceContext(ctx);
    if (mounted) {
      setState(() {
        _latestSpeaker = line.commentator.name;
        _latestCommentary = line.text;
        _latestSourceBadge = line.sourceBadge;
      });
    }
  }

  Future<void> _playBall(int number) async {
    final eng = _engine!;
    final wasPlayerBatting = eng.isPlayerBatting;
    final res = eng.playBall(number);
    setState(() => _lastBall = res);

    final eventKey =
        '${_matchId}_${res.matchEnded ? 2 : (res.inningsEnded ? 1 : eng.currentInnings)}_${res.inningsEnded ? eng.innings1Balls : eng.currentBalls}';

    // Context-aware bat-and-ball SFX + non-verbal escalating stadium audience crowd
    if (res.matchEnded) {
      await widget.appState.media.stopStadiumCrowd();
      await widget.appState.media.playMatchWin();
      await widget.appState.media.vibrate('boundary');
    } else {
      await widget.appState.media.playDeliverySequence(
        eventKey: eventKey,
        batterPick: res.batterPick,
        bowlerPick: res.bowlerPick,
        runs: res.runsScored,
        isWicket: res.isWicket,
        isSpecialFive: res.isSpecialFive,
        consecutiveBoundaries: eng.lastDeliveryConsecutiveBoundaries,
        isPressure: eng.isPressureSituation,
        wicketSeed: eng.wicketCounter,
      );
      if (res.isWicket) {
        await widget.appState.media.vibrate('wicket');
      } else if (res.runsScored >= 4 || res.isSpecialFive) {
        await widget.appState.media.vibrate('boundary');
      } else if (res.runsScored == 0) {
        await widget.appState.media.vibrate('hit');
      } else {
        await widget.appState.media.vibrate(wasPlayerBatting ? 'bowl' : 'hit');
      }
    }

    // Situation-aware Gemini AI commentary (with clearly-labelled Fallback TTS if key unset)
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
    final ctx = eng.buildCommentaryContext(
      matchId: _matchId,
      delivery: res,
      event: evt,
      wasPlayerBatting: wasPlayerBatting,
    );
    final line = await widget.appState.commentary.announceContext(ctx);
    if (mounted) {
      setState(() {
        _latestSpeaker = line.commentator.name;
        _latestCommentary = line.text;
        _latestSourceBadge = line.sourceBadge;
      });
    }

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
        mode: widget.tournamentName != null ? GameMode.bccTournament : GameMode.computer,
        opponentName: eng.opponentName,
        result: eng.result,
        runsScored: eng.playerRuns,
        fours: eng.playerFours,
        sixes: eng.playerSixes,
        wicketsTaken: eng.playerWicketsTaken,
        ballsFaced: eng.playerBallsFaced,
        opponentScore: eng.opponentRuns,
        oversPlayed: HandCricketEngine.formatOvers(eng.currentBalls),
        tournamentName: widget.tournamentName ?? '',
      );
      final sc = _buildScorecard(eng);
      final myUid = widget.appState.session?.uid ?? '';
      final myBadges = sc.badgesByUid[myUid] ?? const [];
      if (myBadges.isNotEmpty) {
        await widget.appState.awardBadges(myBadges);
      }
      if (!_callbackFired && widget.onMatchCompleted != null) {
        _callbackFired = true;
        widget.onMatchCompleted!(eng);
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
      modeLabel: widget.matchTitle ?? 'One vs One — Computer (${_difficulty.label})',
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
              _latestSourceBadge = widget.appState.commentary.hasGeminiKey
                  ? 'GEMINI AI'
                  : 'Fallback TTS';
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
        title: Text(widget.matchTitle ?? 'One vs One — Computer'),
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
            : (_tossBannerShown
                ? _buildLostTossNotice(eng)
                : switch (eng.phase) {
                    InningsPhase.toss => _buildTossView(eng),
                    InningsPhase.tossChoice => _buildTossChoiceView(eng),
                    InningsPhase.completed => _buildResultView(eng),
                    _ => _buildGameplayView(eng),
                  }),
      ),
    );
  }

  Widget _buildLostTossNotice(HandCricketEngine eng) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        CoinTossWidget(
          onCall: (_) {},
          resultSide: _tossLanded,
          calledSide: _tossCalled,
          didWin: false,
        ),
        const SizedBox(height: 16),
        InfoBanner(
          message:
              '${eng.opponentName} won the toss and chose to ${eng.isPlayerBatting ? "bowl" : "bat"} first!',
          icon: Icons.sports_cricket,
          color: AppColors.trophyGold,
        ),
      ],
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
                'One vs One vs Computer AI',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              SizedBox(height: 4),
              Text(
                'Numbers 0, 1, 2, 3, 4, 6 • Bowler 6 vs Batter 0 = 5 runs • Heads & Tails Toss • Realistic Stadium Crowd & Bat SFX!',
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
          label: const Text('Start Match'),
        ),
      ],
    );
  }

  Widget _buildTossView(HandCricketEngine eng) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        CoinTossWidget(
          subtitle: 'Call HEADS or TAILS against ${eng.opponentName}. Fair random toss!',
          onFlipStart: () async {
            await widget.appState.media.playCoinFlip();
            await widget.appState.media.vibrate('toss');
          },
          onCall: _onCoinCall,
          resultSide: _tossLanded,
          calledSide: _tossCalled,
          didWin: _tossWon,
        ),
      ],
    );
  }

  Widget _buildTossChoiceView(HandCricketEngine eng) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        CoinTossWidget(
          onCall: (_) {},
          resultSide: _tossLanded,
          calledSide: _tossCalled,
          didWin: true,
        ),
        const SizedBox(height: 22),
        const Text(
          'What would you like to do first?',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: () => _chooseRole(true),
          icon: const Icon(Icons.sports_cricket),
          label: const Text('Bat First'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _chooseRole(false),
          icon: const Icon(Icons.sports_baseball),
          label: const Text('Bowl First'),
        ),
      ],
    );
  }

  Widget _buildGameplayView(HandCricketEngine eng) {
    final battingLabel = eng.isPlayerBatting ? 'YOU ARE BATTING' : 'YOU ARE BOWLING';
    final oversStr = HandCricketEngine.formatOvers(eng.currentBalls);
    final need = eng.runsNeeded;
    final rem = eng.ballsRemaining;
    final rrr = (eng.currentInnings == 2 && rem > 0 && need > 0)
        ? ((need / rem) * 6.0).toStringAsFixed(1)
        : '';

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
                  'Target: ${eng.targetRuns}  •  Need $need off $rem balls${rrr.isNotEmpty ? " (RRR $rrr)" : ""}',
                  style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w700),
                ),
              ],
              if (eng.recentOutcomes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: eng.recentOutcomes.map((o) {
                    final col = o == 'W'
                        ? AppColors.wicketRed
                        : (o == '6' || o == '4' || o == '5*'
                            ? AppColors.trophyGold
                            : AppColors.brightTurf);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: col.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: col.withValues(alpha: 0.8)),
                      ),
                      child: Text(
                        o,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: col),
                      ),
                    );
                  }).toList(),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.mic, color: AppColors.trophyGold, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _latestSpeaker,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: AppColors.trophyGold,
                          ),
                        ),
                      ),
                      if (_latestSourceBadge.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: _latestSourceBadge.startsWith('GEMINI')
                                ? AppColors.brightTurf.withValues(alpha: 0.25)
                                : Colors.white12,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _latestSourceBadge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: _latestSourceBadge.startsWith('GEMINI')
                                  ? AppColors.brightTurf
                                  : Colors.white70,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _latestCommentary,
                    style: const TextStyle(fontSize: 13.5, height: 1.35),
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
            StatTile(label: eng.opponentName, value: '${eng.opponentRuns}', icon: Icons.smart_toy),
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
        if (widget.onMatchCompleted == null) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => setState(() => _engine = null),
            icon: const Icon(Icons.replay),
            label: const Text('Play Again'),
          ),
        ],
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.onMatchCompleted != null ? 'Return to Standings' : 'Back'),
        ),
      ],
    );
  }
}
