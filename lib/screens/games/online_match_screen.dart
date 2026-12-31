import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/app_theme.dart';
import '../../models/commentary_models.dart';
import '../../models/match_models.dart';
import '../../services/app_state.dart';
import '../../services/hand_cricket_engine.dart';
import '../../services/match_awards.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/hand_cricket_pad.dart';
import '../../widgets/live_commentator_sheet.dart';
import '../../widgets/match_chat_sheet.dart';
import 'match_scorecard_screen.dart';

class OnlineMatchScreen extends StatefulWidget {
  final AppState appState;
  final String matchId;

  const OnlineMatchScreen({
    super.key,
    required this.appState,
    required this.matchId,
  });

  @override
  State<OnlineMatchScreen> createState() => _OnlineMatchScreenState();
}

class _OnlineMatchScreenState extends State<OnlineMatchScreen> {
  OnlineMatch? _match;
  Timer? _pollTimer;
  bool _submitting = false;
  bool _statsRecorded = false;
  bool _crowdStarted = false;
  String _prevStatus = '';
  String _latestCommentary = '';
  String _latestSpeaker = '';
  int _lastSeenRound = -1;
  int _lastPlayedAudioRound = -1;
  int _mySubmittedMove = -1;
  int _lastOppMoveNotified = -1;

  String get _myUid => widget.appState.session?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _sync();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) => _sync());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    widget.appState.commentary.stop();
    widget.appState.media.stopOnlineCrowd();
    super.dispose();
  }

  Future<void> _sync() async {
    try {
      final m = await widget.appState.fetchMatch(widget.matchId);
      if (!mounted || m == null) return;
      final isHost = m.hostUid == _myUid;
      final myServerMove = isHost ? m.hostMove : m.guestMove;
      final oppServerMove = isHost ? m.guestMove : m.hostMove;

      // Unlock local button guard once server resets move back to -1 for the new ball
      if (myServerMove == -1 && m.roundNumber > _lastSeenRound) {
        _mySubmittedMove = -1;
      } else if (myServerMove >= 0) {
        _mySubmittedMove = myServerMove;
      }

      // Notify host immediately when opponent joins room ('waiting' -> 'ready')
      if (_prevStatus == 'waiting' && m.status == 'ready') {
        await widget.appState.media.playRoomJoin();
        if (mounted) {
          widget.appState.accessibility.announce(
            context,
            '${m.guestName.isEmpty ? "Opponent" : m.guestName} joined your room! Tap Start Match when ready.',
          );
        }
      }

      // Start online stadium atmosphere once match goes live
      if ((m.status == 'innings1' || m.status == 'innings2') && !_crowdStarted) {
        _crowdStarted = true;
        await widget.appState.media.startOnlineCrowd();
        if (_prevStatus == 'toss' || _prevStatus == 'ready') {
          await widget.appState.media.playMatchStart();
        }
      } else if ((m.status == 'completed' || m.status == 'abandoned') && _crowdStarted) {
        _crowdStarted = false;
        await widget.appState.media.stopOnlineCrowd();
      }

      // Vibrate batsman when opponent bowler locks in their delivery
      final iAmBatting = m.currentBattingUid == _myUid;
      if ((m.status == 'innings1' || m.status == 'innings2') &&
          iAmBatting &&
          oppServerMove >= 0 &&
          myServerMove == -1 &&
          _lastOppMoveNotified != m.roundNumber) {
        _lastOppMoveNotified = m.roundNumber;
        await widget.appState.media.vibrate('bowl');
        await widget.appState.media.playBallDelivery();
      }

      final prevRound = _lastSeenRound;
      _prevStatus = m.status;
      setState(() => _match = m);

      if (m.roundNumber > prevRound && m.lastBallEvent.isNotEmpty) {
        _lastSeenRound = m.roundNumber;
        if (prevRound >= 0 && _lastPlayedAudioRound != m.roundNumber) {
          _lastPlayedAudioRound = m.roundNumber;
          await _triggerAudioAndCommentary(m);
        }
      }

      if (m.status == 'completed' && !_statsRecorded) {
        _statsRecorded = true;
        await _persistStatsAndBadges(m);
      }
    } catch (_) {}
  }

  Future<void> _triggerAudioAndCommentary(OnlineMatch m) async {
    final evtStr = m.lastBallEvent.toUpperCase();
    final bool isWicket = evtStr.contains('OUT!');
    final bool isSix = evtStr.contains('SIX!');
    final bool isFive = evtStr.contains('FIVE!');
    final bool isFour = evtStr.contains('FOUR!');
    final bool isDot = evtStr.contains('DOT BALL!');

    if (m.status == 'completed') {
      await widget.appState.media.playMatchWin();
      await widget.appState.media.vibrate('boundary');
    } else if (isWicket) {
      await widget.appState.media.playWicket(onlineCrowd: true);
      await widget.appState.media.vibrate('wicket');
    } else if (isSix || isFive) {
      await widget.appState.media.playBoundarySix(onlineCrowd: true);
      await widget.appState.media.vibrate('boundary');
    } else if (isFour) {
      await widget.appState.media.playBoundaryFour(onlineCrowd: true);
      await widget.appState.media.vibrate('boundary');
    } else if (isDot) {
      await widget.appState.media.playDotDefense();
      await widget.appState.media.vibrate('hit');
    } else {
      await widget.appState.media.playBatHit();
      await widget.appState.media.vibrate('hit');
    }

    CommentaryEventType evt = CommentaryEventType.oneRun;
    if (m.status == 'completed') {
      evt = m.winnerUid.isEmpty
          ? CommentaryEventType.matchTied
          : (m.winnerUid == _myUid
              ? CommentaryEventType.matchWon
              : CommentaryEventType.matchLost);
    } else if (isWicket) {
      evt = CommentaryEventType.wicket;
    } else if (isSix) {
      evt = CommentaryEventType.six;
    } else if (isFive) {
      evt = CommentaryEventType.fiveRuns;
    } else if (isFour) {
      evt = CommentaryEventType.four;
    } else if (isDot) {
      evt = CommentaryEventType.dotBall;
    } else if (evtStr.contains('3 RUN')) {
      evt = CommentaryEventType.threeRuns;
    } else if (evtStr.contains('2 RUN')) {
      evt = CommentaryEventType.twoRuns;
    }

    final batsman = m.currentBattingUid == m.hostUid ? m.hostName : m.guestName;
    final line = await widget.appState.commentary.announceEvent(
      event: evt,
      batsman: batsman,
      score: m.currentRuns,
      wickets: m.currentWickets,
      target: m.targetRuns,
      winner: m.winnerName,
    );
    if (mounted) {
      setState(() {
        _latestSpeaker = line.commentator.name;
        _latestCommentary = line.text;
      });
      widget.appState.accessibility.announce(context, m.lastBallEvent);
    }
  }

  MatchScorecard _buildScorecard(OnlineMatch m) {
    final hostWon = m.winnerUid == m.hostUid;
    final guestWon = m.winnerUid == m.guestUid;
    final hostStats = PlayerMatchStats(
      uid: m.hostUid,
      name: m.hostName,
      avatarId: m.hostAvatarId,
      teamName: m.teamAName.isEmpty ? m.hostName : m.teamAName,
      runs: m.hostRuns,
      ballsFaced: m.hostBalls,
      fours: m.hostFours,
      sixes: m.hostSixes,
      wickets: m.hostWickets,
      ballsBowled: m.hostBallsBowled,
      runsConceded: m.hostRunsConceded,
      isWinner: hostWon,
      isCaptain: true,
    );
    final guestStats = PlayerMatchStats(
      uid: m.guestUid,
      name: m.guestName.isEmpty ? 'Opponent' : m.guestName,
      avatarId: m.guestAvatarId,
      teamName: m.teamBName.isEmpty ? m.guestName : m.teamBName,
      runs: m.guestRuns,
      ballsFaced: m.guestBalls,
      fours: m.guestFours,
      sixes: m.guestSixes,
      wickets: m.guestWickets,
      ballsBowled: m.guestBallsBowled,
      runsConceded: m.guestRunsConceded,
      isWinner: guestWon,
      isCaptain: true,
    );
    final players = [hostStats, guestStats];
    final potm = MatchAwardsEngine.selectPlayerOfTheMatch(players);
    final badges = MatchAwardsEngine.computeBadges(players);
    final summary = m.winnerUid.isEmpty
        ? 'Match tied (${m.innings1Runs} each).'
        : '${m.winnerName} won the match!';

    return MatchScorecard(
      matchId: m.matchId,
      modeLabel: GameModeX.fromKey(m.mode).displayName,
      title: '${m.hostName} vs ${m.guestName.isEmpty ? "Opponent" : m.guestName}',
      teamAName: m.hostName,
      teamBName: m.guestName.isEmpty ? 'Opponent' : m.guestName,
      teamARuns: m.hostRuns,
      teamAWickets: m.guestWickets,
      teamAOvers: m.formatOvers(m.hostBalls),
      teamBRuns: m.guestRuns,
      teamBWickets: m.hostWickets,
      teamBOvers: m.formatOvers(m.guestBalls),
      winnerName: m.winnerName,
      resultSummary: summary,
      playerStats: players,
      fallOfWickets: m.fallOfWickets.map(FallOfWicket.fromMap).toList(),
      playerOfTheMatch: potm,
      badgesByUid: badges,
      playedAt: DateTime.now().toUtc(),
    );
  }

  Future<void> _persistStatsAndBadges(OnlineMatch m) async {
    final isHost = m.hostUid == _myUid;
    final oppName = isHost ? m.guestName : m.hostName;
    final myResult = m.winnerUid.isEmpty
        ? 'tied'
        : (m.winnerUid == _myUid ? 'won' : 'lost');
    await widget.appState.recordCompletedMatch(
      matchId: m.matchId,
      mode: GameModeX.fromKey(m.mode),
      opponentName: oppName.isEmpty ? 'Opponent' : oppName,
      result: myResult,
      runsScored: isHost ? m.hostRuns : m.guestRuns,
      fours: isHost ? m.hostFours : m.guestFours,
      sixes: isHost ? m.hostSixes : m.guestSixes,
      wicketsTaken: isHost ? m.hostWickets : m.guestWickets,
      ballsFaced: isHost ? m.hostBalls : m.guestBalls,
      opponentScore: isHost ? m.guestRuns : m.hostRuns,
      oversPlayed: m.formatOvers(isHost ? m.hostBalls : m.guestBalls),
    );
    final sc = _buildScorecard(m);
    final myBadges = sc.badgesByUid[_myUid] ?? const [];
    if (myBadges.isNotEmpty) {
      await widget.appState.awardBadges(myBadges);
    }
    if (mounted && sc.playerOfTheMatch != null) {
      widget.appState.accessibility.announce(
        context,
        'Match complete! ${sc.resultSummary} Player of the Match is ${sc.playerOfTheMatch!.player.name}.',
      );
    }
  }

  Future<void> _startMatch() async {
    final m = _match;
    if (m == null) return;
    setState(() => _submitting = true);
    try {
      await widget.appState.startMatchByHost(m);
      await widget.appState.media.playMatchStart();
      await _sync();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start match: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _cancelRoom() async {
    final m = _match;
    if (m == null) return;
    await widget.appState.cancelOnlineMatch(m);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _chooseToss(String choice) async {
    final m = _match;
    if (m == null) return;
    final battingUid = choice == 'bat'
        ? _myUid
        : (m.hostUid == _myUid ? m.guestUid : m.hostUid);
    await widget.appState.updateMatchFields(m.matchId, {
      'tossChoice': choice,
      'currentBattingUid': battingUid,
      'status': 'innings1',
      'hostMove': -1,
      'guestMove': -1,
      'lastBallEvent': '${widget.appState.profile?.displayName ?? "Player"} won toss and chose to $choice first.',
    });
    await _sync();
  }

  Future<void> _pickNumber(int number) async {
    final m = _match;
    if (m == null || _submitting || _mySubmittedMove >= 0) return;
    if (!HandCricketRules.isValidPick(number)) return;

    setState(() {
      _submitting = true;
      _mySubmittedMove = number;
    });
    try {
      final isHost = m.hostUid == _myUid;
      final myField = isHost ? 'hostMove' : 'guestMove';
      final oppMove = isHost ? m.guestMove : m.hostMove;

      // Play delivery sound & feedback immediately on bowling/batting submission
      if (m.currentBattingUid != _myUid) {
        await widget.appState.media.playBallDelivery();
      }
      await widget.appState.media.vibrate('tap');

      // Commit own move first (cannot be changed once submitted)
      await widget.appState.updateMatchFields(m.matchId, {myField: number});

      if (oppMove == -1) {
        if (mounted) {
          widget.appState.accessibility.announce(
            context,
            'Selected $number. Locked in! Waiting for opponent.',
          );
        }
      } else {
        // Refresh latest document so delivery resolves cleanly with exact 0,1,2,3,4,6 rules
        final fresh = await widget.appState.fetchMatch(m.matchId) ?? m;
        final hostPick = isHost ? number : oppMove;
        final guestPick = isHost ? oppMove : number;
        final hostBatting = fresh.currentBattingUid == fresh.hostUid;
        final batterPick = hostBatting ? hostPick : guestPick;
        final bowlerPick = hostBatting ? guestPick : hostPick;

        final outcome = HandCricketRules.resolveBall(
          batterPick: batterPick,
          bowlerPick: bowlerPick,
        );
        final isWicket = outcome.isWicket;
        final runs = outcome.runs;

        int i1r = fresh.innings1Runs;
        int i1w = fresh.innings1Wickets;
        int i1b = fresh.innings1Balls;
        int i2r = fresh.innings2Runs;
        int i2w = fresh.innings2Wickets;
        int i2b = fresh.innings2Balls;
        int target = fresh.targetRuns;
        int curInn = fresh.currentInnings;
        String status = fresh.status;
        String curBat = fresh.currentBattingUid;
        String winnerUid = fresh.winnerUid;
        String winnerName = fresh.winnerName;

        int hRuns = fresh.hostRuns;
        int hBalls = fresh.hostBalls;
        int h4 = fresh.hostFours;
        int h6 = fresh.hostSixes;
        int hWkts = fresh.hostWickets;
        int hBB = fresh.hostBallsBowled;
        int hRC = fresh.hostRunsConceded;

        int gRuns = fresh.guestRuns;
        int gBalls = fresh.guestBalls;
        int g4 = fresh.guestFours;
        int g6 = fresh.guestSixes;
        int gWkts = fresh.guestWickets;
        int gBB = fresh.guestBallsBowled;
        int gRC = fresh.guestRunsConceded;

        final fowList = List<Map<String, dynamic>>.from(fresh.fallOfWickets);

        if (curInn == 1) {
          i1b++;
          if (isWicket) {
            i1w++;
          } else {
            i1r += runs;
          }
        } else {
          i2b++;
          if (isWicket) {
            i2w++;
          } else {
            i2r += runs;
          }
        }

        final batterName = hostBatting ? fresh.hostName : fresh.guestName;
        if (hostBatting) {
          hBalls++;
          gBB++;
          if (isWicket) {
            gWkts++;
          } else {
            hRuns += runs;
            gRC += runs;
            if (runs == 4) h4++;
            if (runs == 6) h6++;
          }
        } else {
          gBalls++;
          hBB++;
          if (isWicket) {
            hWkts++;
          } else {
            gRuns += runs;
            hRC += runs;
            if (runs == 4) g4++;
            if (runs == 6) g6++;
          }
        }

        if (isWicket) {
          fowList.add(FallOfWicket(
            innings: curInn,
            wicketNumber: curInn == 1 ? i1w : i2w,
            runsAtFall: curInn == 1 ? i1r : i2r,
            overAtFall: fresh.formatOvers(curInn == 1 ? i1b : i2b),
            batterName: batterName,
          ).toMap());
        }

        String eventText = HandCricketRules.describeBall(
          batterName: batterName,
          batterPick: batterPick,
          bowlerPick: bowlerPick,
          isWicket: isWicket,
          runs: runs,
          isSpecialFive: outcome.isSpecialFive,
        );

        if (curInn == 1 && (i1w >= fresh.totalWickets || i1b >= fresh.totalBalls)) {
          curInn = 2;
          target = i1r + 1;
          status = 'innings2';
          curBat = hostBatting ? fresh.guestUid : fresh.hostUid;
          eventText = '$eventText Innings break! Target: $target runs.';
        } else if (curInn == 2 &&
            (i2r >= target || i2w >= fresh.totalWickets || i2b >= fresh.totalBalls)) {
          status = 'completed';
          if (i2r > i1r) {
            winnerUid = curBat;
            winnerName = curBat == fresh.hostUid ? fresh.hostName : fresh.guestName;
          } else if (i2r < i1r) {
            winnerUid = curBat == fresh.hostUid ? fresh.guestUid : fresh.hostUid;
            winnerName = winnerUid == fresh.hostUid ? fresh.hostName : fresh.guestName;
          } else {
            winnerUid = '';
            winnerName = 'Tie';
          }
          eventText = winnerUid.isEmpty
              ? '$eventText Match tied!'
              : '$eventText $winnerName wins!';
        }

        await widget.appState.updateMatchFields(
          fresh.matchId,
          {
            'hostMove': -1,
            'guestMove': -1,
            'roundNumber': fresh.roundNumber + 1,
            'innings1Runs': i1r,
            'innings1Wickets': i1w,
            'innings1Balls': i1b,
            'innings2Runs': i2r,
            'innings2Wickets': i2w,
            'innings2Balls': i2b,
            'targetRuns': target,
            'currentInnings': curInn,
            'currentBattingUid': curBat,
            'status': status,
            'winnerUid': winnerUid,
            'winnerName': winnerName,
            'lastBallEvent': eventText,
            'hostRuns': hRuns,
            'hostBalls': hBalls,
            'hostFours': h4,
            'hostSixes': h6,
            'hostWickets': hWkts,
            'hostBallsBowled': hBB,
            'hostRunsConceded': hRC,
            'guestRuns': gRuns,
            'guestBalls': gBalls,
            'guestFours': g4,
            'guestSixes': g6,
            'guestWickets': gWkts,
            'guestBallsBowled': gBB,
            'guestRunsConceded': gRC,
            'fallOfWickets': fowList,
          },
          expectedUpdateTime: fresh.updateTime,
        );
      }
      await _sync();
    } catch (e) {
      _mySubmittedMove = -1;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Syncing move — please retry ($e).')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openChat() {
    final m = _match;
    if (m == null) return;
    final oppUid = m.hostUid == _myUid ? m.guestUid : m.hostUid;
    final oppName = m.hostUid == _myUid ? m.guestName : m.hostName;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.darkSurface,
      builder: (_) => MatchChatSheet(
        appState: widget.appState,
        parentPath: 'matches/${m.matchId}',
        title: oppName.isEmpty ? 'Match Chat' : 'Chat with $oppName',
        opponentUid: oppUid,
        matchId: m.matchId,
      ),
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
    final m = _match;
    if (m == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Online Match')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isHost = m.hostUid == _myUid;
    final myMove = isHost ? m.hostMove : m.guestMove;
    final effectiveMyMove = myMove >= 0 ? myMove : _mySubmittedMove;
    final oppName = isHost ? m.guestName : m.hostName;
    final iAmBatting = m.currentBattingUid == _myUid;

    return Scaffold(
      appBar: AppBar(
        title: Text(oppName.isEmpty ? 'Match Room' : 'vs $oppName'),
        actions: [
          IconButton(
            tooltip: 'Change Commentary Voice',
            icon: const Icon(Icons.mic),
            onPressed: _openLiveCommentatorChange,
          ),
          IconButton(
            tooltip: 'Open match chat',
            icon: const Icon(Icons.chat),
            onPressed: _openChat,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (m.status == 'waiting') ...[
              StadiumHeaderCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    AvatarBadge(avatarId: m.hostAvatarId, size: 64),
                    const SizedBox(height: 12),
                    Text(
                      'Host: ${m.hostName}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      'Match: ${m.totalOvers} Overs  •  Wickets: ${m.totalWickets}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    const CircularProgressIndicator(color: AppColors.trophyGold),
                    const SizedBox(height: 12),
                    const Text(
                      'Waiting for Opponent to Join...',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      m.inviteCode,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                        color: AppColors.trophyGold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: m.inviteCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Room ID copied!')),
                        );
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy Room Code'),
                    ),
                    if (isHost) ...[
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _cancelRoom,
                        icon: const Icon(Icons.cancel_outlined, color: AppColors.wicketRed),
                        label: const Text('Cancel Room', style: TextStyle(color: AppColors.wicketRed)),
                      ),
                    ],
                  ],
                ),
              ),
            ] else if (m.status == 'ready') ...[
              StadiumHeaderCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    const Text('🤝', style: TextStyle(fontSize: 44)),
                    const SizedBox(height: 8),
                    const Text(
                      'Both Players Joined!',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Column(
                          children: [
                            AvatarBadge(avatarId: m.hostAvatarId, size: 52),
                            const SizedBox(height: 4),
                            Text(m.hostName, style: const TextStyle(fontWeight: FontWeight.w700)),
                            const Text('Host', style: TextStyle(fontSize: 11, color: AppColors.trophyGold)),
                          ],
                        ),
                        const Text('VS', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.trophyGold)),
                        Column(
                          children: [
                            AvatarBadge(avatarId: m.guestAvatarId, size: 52),
                            const SizedBox(height: 4),
                            Text(m.guestName, style: const TextStyle(fontWeight: FontWeight.w700)),
                            const Text('Joined', style: TextStyle(fontSize: 11, color: AppColors.brightTurf)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${m.totalOvers} Overs  •  ${m.totalWickets} Wickets',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (isHost)
                ElevatedButton.icon(
                  onPressed: _submitting ? null : _startMatch,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start Match'),
                )
              else
                const InfoBanner(
                  message: 'Waiting for the host to tap Start Match...',
                  icon: Icons.hourglass_top,
                  color: AppColors.trophyGold,
                ),
            ] else if (m.status == 'toss') ...[
              StadiumHeaderCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text('🪙', style: TextStyle(fontSize: 44)),
                    const SizedBox(height: 8),
                    Text(
                      m.tossWinnerUid == _myUid
                          ? 'You Won the Toss!'
                          : '$oppName won the toss — waiting for their choice...',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
              if (m.tossWinnerUid == _myUid) ...[
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => _chooseToss('bat'),
                  child: const Text('Bat First'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _chooseToss('bowl'),
                  child: const Text('Bowl First'),
                ),
              ],
            ] else if (m.status == 'abandoned') ...[
              const InfoBanner(
                message: 'This room was cancelled or closed.',
                icon: Icons.info_outline,
                color: AppColors.wicketRed,
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back'),
              ),
            ] else if (m.status == 'completed') ...[
              Builder(builder: (ctx) {
                final sc = _buildScorecard(m);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StadiumHeaderCard(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Text(
                            m.winnerUid == _myUid ? '🏆' : (m.winnerUid.isEmpty ? '🤝' : '🏏'),
                            style: const TextStyle(fontSize: 52),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            m.winnerUid.isEmpty
                                ? 'MATCH TIED!'
                                : (m.winnerUid == _myUid ? 'YOU WON!' : '${m.winnerName} WON!'),
                            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${m.hostName}: ${m.hostRuns}/${m.guestWickets}  •  ${m.guestName}: ${m.guestRuns}/${m.hostWickets}',
                            style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w700),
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
                    const SizedBox(height: 14),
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
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Done'),
                    ),
                  ],
                );
              }),
            ] else ...[
              StadiumHeaderCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'INNINGS ${m.currentInnings} • ${iAmBatting ? "BATTING" : "BOWLING"}',
                          style: const TextStyle(
                            color: AppColors.trophyGold,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${m.formatOvers(m.currentBalls)} / ${m.totalOvers}.0 ov',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${m.currentRuns} / ${m.currentWickets}',
                      style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w900),
                    ),
                    if (m.currentInnings == 2)
                      Text(
                        'Target: ${m.targetRuns}',
                        style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (m.lastBallEvent.isNotEmpty)
                InfoBanner(
                  message: m.lastBallEvent,
                  icon: Icons.sports_cricket,
                  color: m.lastBallEvent.contains('OUT!')
                      ? AppColors.wicketRed
                      : AppColors.brightTurf,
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
              if (effectiveMyMove >= 0)
                InfoBanner(
                  message: 'You picked $effectiveMyMove (locked)! Waiting for $oppName...',
                  icon: Icons.lock,
                  color: AppColors.trophyGold,
                )
              else
                HandCricketPad(
                  isBatting: iAmBatting,
                  enabled: !_submitting,
                  onPick: _pickNumber,
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openLiveCommentatorChange,
                      icon: const Icon(Icons.mic),
                      label: const Text('Change Voice'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openChat,
                      icon: const Icon(Icons.chat),
                      label: const Text('Match Chat'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
