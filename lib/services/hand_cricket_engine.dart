import 'dart:math';
import '../models/match_models.dart';

enum TossOutcome { playerWon, computerWon }
enum InningsPhase { setup, toss, tossChoice, innings1, innings2, completed }

class BallDeliveryResult {
  final int batterPick;
  final int bowlerPick;
  final bool isWicket;
  final int runsScored;
  final bool hitFifty;
  final bool hitHundred;
  final bool inningsEnded;
  final bool matchEnded;
  final String description;

  const BallDeliveryResult({
    required this.batterPick,
    required this.bowlerPick,
    required this.isWicket,
    required this.runsScored,
    required this.hitFifty,
    required this.hitHundred,
    required this.inningsEnded,
    required this.matchEnded,
    required this.description,
  });
}

/// Complete hand cricket gameplay engine used by Play with Computer
/// (and shared rule calculation helpers for online & tournament modes).
class HandCricketEngine {
  final Random _rng = Random();

  final int totalOvers;
  final int totalWickets;
  final ComputerDifficulty difficulty;
  final String playerName;
  final String opponentName;

  InningsPhase phase = InningsPhase.toss;
  TossOutcome? tossOutcome;
  bool playerBatsFirst = true;
  bool isPlayerBatting = true;

  int innings1Runs = 0;
  int innings1Wickets = 0;
  int innings1Balls = 0;

  int innings2Runs = 0;
  int innings2Wickets = 0;
  int innings2Balls = 0;

  int playerRuns = 0;
  int playerFours = 0;
  int playerSixes = 0;
  int playerBallsFaced = 0;
  int playerWicketsTaken = 0;
  int opponentRuns = 0;
  int opponentWicketsLost = 0;

  bool _playerFiftyAnnounced = false;
  bool _playerHundredAnnounced = false;

  int targetRuns = 0;
  String result = ''; // 'won' | 'lost' | 'tied'
  String resultSummary = '';

  final List<int> _playerHistory = [];
  final List<String> ballLog = [];

  HandCricketEngine({
    this.totalOvers = 2,
    this.totalWickets = 3,
    this.difficulty = ComputerDifficulty.medium,
    required this.playerName,
    this.opponentName = 'Computer XI',
  });

  int get totalBalls => totalOvers * 6;
  int get currentInnings => phase == InningsPhase.innings2 ? 2 : 1;
  int get currentRuns => currentInnings == 1 ? innings1Runs : innings2Runs;
  int get currentWickets => currentInnings == 1 ? innings1Wickets : innings2Wickets;
  int get currentBalls => currentInnings == 1 ? innings1Balls : innings2Balls;

  static String formatOvers(int balls) => '${balls ~/ 6}.${balls % 6}';

  TossOutcome performToss({required bool playerCalledOdd, required int playerNumber}) {
    final compNum = 1 + _rng.nextInt(6);
    final sum = playerNumber + compNum;
    final isOdd = sum.isOdd;
    final won = (playerCalledOdd == isOdd);
    tossOutcome = won ? TossOutcome.playerWon : TossOutcome.computerWon;
    if (won) {
      phase = InningsPhase.tossChoice;
    } else {
      // Computer randomly chooses bat or bowl (slightly favors chasing on Hard)
      final compBats = difficulty == ComputerDifficulty.hard
          ? _rng.nextDouble() < 0.4
          : _rng.nextBool();
      playerBatsFirst = !compBats;
      isPlayerBatting = playerBatsFirst;
      phase = InningsPhase.innings1;
    }
    return tossOutcome!;
  }

  void chooseBatOrBowl({required bool playerBats}) {
    playerBatsFirst = playerBats;
    isPlayerBatting = playerBats;
    phase = InningsPhase.innings1;
  }

  int _pickComputerNumber({required bool computerIsBowling}) {
    if (difficulty == ComputerDifficulty.easy || _playerHistory.length < 3) {
      return 1 + _rng.nextInt(6);
    }

    // Frequency distribution of player's recent choices
    final window = difficulty == ComputerDifficulty.hard
        ? _playerHistory.reversed.take(12).toList()
        : _playerHistory.reversed.take(6).toList();
    final freq = List<int>.filled(7, 0);
    for (final v in window) {
      if (v >= 1 && v <= 6) freq[v]++;
    }

    int mostCommon = 1;
    for (int i = 2; i <= 6; i++) {
      if (freq[i] > freq[mostCommon]) mostCommon = i;
    }

    if (computerIsBowling) {
      // Try matching player's frequent pick to take a wicket
      final matchChance = difficulty == ComputerDifficulty.hard ? 0.36 : 0.24;
      if (_rng.nextDouble() < matchChance) return mostCommon;
      return 1 + _rng.nextInt(6);
    } else {
      // Computer is batting: favor 4, 5, 6 while avoiding player's most likely bowling pick
      final candidates = [1, 2, 3, 4, 5, 6]
          .where((n) => n != mostCommon)
          .toList();
      final highBias = difficulty == ComputerDifficulty.hard ? 0.65 : 0.45;
      if (_rng.nextDouble() < highBias) {
        final highs = candidates.where((n) => n >= 4).toList();
        if (highs.isNotEmpty) return highs[_rng.nextInt(highs.length)];
      }
      return candidates[_rng.nextInt(candidates.length)];
    }
  }

  BallDeliveryResult playBall(int playerPick) {
    final compPick = _pickComputerNumber(computerIsBowling: isPlayerBatting);
    _playerHistory.add(playerPick);

    final batterPick = isPlayerBatting ? playerPick : compPick;
    final bowlerPick = isPlayerBatting ? compPick : playerPick;
    final isWicket = batterPick == bowlerPick;
    final runs = isWicket ? 0 : batterPick;

    if (currentInnings == 1) {
      innings1Balls++;
      if (isWicket) {
        innings1Wickets++;
      } else {
        innings1Runs += runs;
      }
    } else {
      innings2Balls++;
      if (isWicket) {
        innings2Wickets++;
      } else {
        innings2Runs += runs;
      }
    }

    bool hitFifty = false;
    bool hitHundred = false;

    if (isPlayerBatting) {
      playerBallsFaced++;
      if (!isWicket) {
        playerRuns += runs;
        if (runs == 4) playerFours++;
        if (runs == 6) playerSixes++;
        if (!_playerFiftyAnnounced && playerRuns >= 50) {
          _playerFiftyAnnounced = true;
          hitFifty = true;
        }
        if (!_playerHundredAnnounced && playerRuns >= 100) {
          _playerHundredAnnounced = true;
          hitHundred = true;
        }
      }
    } else {
      if (isWicket) {
        playerWicketsTaken++;
        opponentWicketsLost++;
      } else {
        opponentRuns += runs;
      }
    }

    final actor = isPlayerBatting ? playerName : opponentName;
    final desc = isWicket
        ? 'OUT! Both picked $batterPick — $actor loses a wicket!'
        : (runs == 6
            ? 'SIX! $actor smashed 6 runs (bowler picked $bowlerPick).'
            : (runs == 4
                ? 'FOUR! $actor cracked 4 runs (bowler picked $bowlerPick).'
                : '$actor scored $runs run${runs == 1 ? '' : 's'} (bowler picked $bowlerPick).'));

    ballLog.insert(0, '${formatOvers(currentBalls)} — $desc');
    if (ballLog.length > 40) ballLog.removeLast();

    bool inningsEnded = false;
    bool matchEnded = false;

    if (currentInnings == 1) {
      if (innings1Wickets >= totalWickets || innings1Balls >= totalBalls) {
        inningsEnded = true;
        targetRuns = innings1Runs + 1;
        isPlayerBatting = !playerBatsFirst;
        phase = InningsPhase.innings2;
      }
    } else {
      if (innings2Runs >= targetRuns ||
          innings2Wickets >= totalWickets ||
          innings2Balls >= totalBalls) {
        inningsEnded = true;
        matchEnded = true;
        phase = InningsPhase.completed;
        _finalizeResult();
      }
    }

    return BallDeliveryResult(
      batterPick: batterPick,
      bowlerPick: bowlerPick,
      isWicket: isWicket,
      runsScored: runs,
      hitFifty: hitFifty,
      hitHundred: hitHundred,
      inningsEnded: inningsEnded,
      matchEnded: matchEnded,
      description: desc,
    );
  }

  void _finalizeResult() {
    if (playerRuns > opponentRuns) {
      result = 'won';
      final margin = playerBatsFirst
          ? '${playerRuns - opponentRuns} runs'
          : '${totalWickets - (playerBatsFirst ? innings1Wickets : innings2Wickets)} wickets';
      resultSummary = '$playerName won by $margin!';
    } else if (opponentRuns > playerRuns) {
      result = 'lost';
      final margin = !playerBatsFirst
          ? '${opponentRuns - playerRuns} runs'
          : '${totalWickets - (playerBatsFirst ? innings2Wickets : innings1Wickets)} wickets';
      resultSummary = '$opponentName won by $margin.';
    } else {
      result = 'tied';
      resultSummary = 'Match tied! Both teams scored $playerRuns runs.';
    }
  }
}
