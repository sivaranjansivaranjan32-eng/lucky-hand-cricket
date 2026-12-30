import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/app_theme.dart';
import '../../models/commentary_models.dart';
import '../../models/match_models.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/hand_cricket_pad.dart';
import '../../widgets/live_commentator_sheet.dart';
import '../../widgets/match_chat_sheet.dart';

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
  String _latestCommentary = '';
  String _latestSpeaker = '';
  int _lastSeenRound = -1;
  int _myRuns = 0;
  int _myFours = 0;
  int _mySixes = 0;
  int _myWickets = 0;
  int _myBallsFaced = 0;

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
    super.dispose();
  }

  Future<void> _sync() async {
    try {
      final m = await widget.appState.fetchMatch(widget.matchId);
      if (!mounted || m == null) return;
      final prevRound = _lastSeenRound;
      setState(() => _match = m);

      if (m.roundNumber > prevRound && m.lastBallEvent.isNotEmpty) {
        _lastSeenRound = m.roundNumber;
        if (prevRound >= 0) {
          _triggerCommentaryForEvent(m);
        }
      }

      if (m.status == 'completed' && !_statsRecorded) {
        _statsRecorded = true;
        final isHost = m.hostUid == _myUid;
        final oppName = isHost ? m.guestName : m.hostName;
        final myResult = m.winnerUid.isEmpty
            ? 'tied'
            : (m.winnerUid == _myUid ? 'won' : 'lost');
        final oppScore = m.currentInnings == 2
            ? (m.currentBattingUid == _myUid ? m.innings1Runs : m.innings2Runs)
            : 0;
        await widget.appState.recordCompletedMatch(
          matchId: m.matchId,
          mode: GameModeX.fromKey(m.mode),
          opponentName: oppName.isEmpty ? 'Opponent' : oppName,
          result: myResult,
          runsScored: _myRuns,
          fours: _myFours,
          sixes: _mySixes,
          wicketsTaken: _myWickets,
          ballsFaced: _myBallsFaced,
          opponentScore: oppScore,
          oversPlayed: m.formatOvers(m.currentBalls),
        );
      }
    } catch (_) {}
  }

  Future<void> _triggerCommentaryForEvent(OnlineMatch m) async {
    final evtStr = m.lastBallEvent.toUpperCase();
    CommentaryEventType evt = CommentaryEventType.oneRun;
    if (m.status == 'completed') {
      evt = m.winnerUid.isEmpty
          ? CommentaryEventType.matchTied
          : (m.winnerUid == _myUid
              ? CommentaryEventType.matchWon
              : CommentaryEventType.matchLost);
    } else if (evtStr.contains('OUT')) {
      evt = CommentaryEventType.wicket;
    } else if (evtStr.contains('SIX')) {
      evt = CommentaryEventType.six;
    } else if (evtStr.contains('FOUR')) {
      evt = CommentaryEventType.four;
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
    }
    widget.appState.accessibility.announce(context, m.lastBallEvent);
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
      'lastBallEvent': '${widget.appState.profile?.displayName ?? "Player"} won toss and chose to $choice first.',
    });
    await _sync();
  }

  Future<void> _pickNumber(int number) async {
    final m = _match;
    if (m == null || _submitting) return;
    setState(() => _submitting = true);
    try {
      final isHost = m.hostUid == _myUid;
      final myField = isHost ? 'hostMove' : 'guestMove';
      final oppMove = isHost ? m.guestMove : m.hostMove;

      // Always commit own move first so both hostMove > 0 && guestMove > 0
      // holds strictly inside Firestore Security Rules before resolving.
      await widget.appState.updateMatchFields(m.matchId, {myField: number});

      if (oppMove == 0) {
        widget.appState.accessibility.announce(context, 'Selected $number. Waiting for opponent.');
      } else {
        // Refresh latest document token so resolution uses up-to-date state
        final fresh = await widget.appState.fetchMatch(m.matchId) ?? m;
        final hostPick = isHost ? number : oppMove;
        final guestPick = isHost ? oppMove : number;
        final hostBatting = fresh.currentBattingUid == fresh.hostUid;
        final batterPick = hostBatting ? hostPick : guestPick;
        final bowlerPick = hostBatting ? guestPick : hostPick;
        final isWicket = batterPick == bowlerPick;
        final runs = isWicket ? 0 : batterPick;

        final iAmBatting = fresh.currentBattingUid == _myUid;
        if (iAmBatting) {
          _myBallsFaced++;
          if (!isWicket) {
            _myRuns += runs;
            if (runs == 4) _myFours++;
            if (runs == 6) _mySixes++;
          }
        } else if (isWicket) {
          _myWickets++;
        }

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
        String eventText = isWicket
            ? 'OUT! Both picked $batterPick — $batterName loses a wicket!'
            : (runs == 6
                ? 'SIX! $batterName smashed 6 runs!'
                : (runs == 4
                    ? 'FOUR! $batterName hit 4 runs!'
                    : '$batterName scored $runs run${runs == 1 ? '' : 's'}!'));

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
            'hostMove': 0,
            'guestMove': 0,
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
          },
          expectedUpdateTime: fresh.updateTime,
        );
      }
      await _sync();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Syncing move... please try again if needed.')),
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
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const CircularProgressIndicator(color: AppColors.trophyGold),
                    const SizedBox(height: 16),
                    const Text(
                      'Waiting for Opponent to Join...',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 10),
                    const Text('Share this invite code with your friend:'),
                    const SizedBox(height: 8),
                    SelectableText(
                      m.inviteCode,
                      style: const TextStyle(
                        fontSize: 34,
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
                          const SnackBar(content: Text('Invite code copied!')),
                        );
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy Invite Code'),
                    ),
                  ],
                ),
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
            ] else if (m.status == 'completed') ...[
              StadiumHeaderCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      m.winnerUid == _myUid ? '🏆' : (m.winnerUid.isEmpty ? '🤝' : '🏏'),
                      style: const TextStyle(fontSize: 52),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      m.winnerUid.isEmpty
                          ? 'MATCH TIED!'
                          : (m.winnerUid == _myUid ? 'YOU WON!' : '${m.winnerName} WON!'),
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Innings 1: ${m.innings1Runs}/${m.innings1Wickets}  •  '
                      'Innings 2: ${m.innings2Runs}/${m.innings2Wickets}',
                      style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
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
                  color: m.lastBallEvent.contains('OUT')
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
              if (myMove > 0)
                InfoBanner(
                  message: 'You picked $myMove! Waiting for $oppName to pick...',
                  icon: Icons.hourglass_top,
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
