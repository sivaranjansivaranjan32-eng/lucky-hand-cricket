import 'dart:math';
import '../models/commentary_models.dart';
import '../models/match_models.dart';

enum CoinSide { heads, tails }

extension CoinSideX on CoinSide {
  String get label => this == CoinSide.heads ? 'HEADS' : 'TAILS';
}

enum TossOutcome { playerWon, computerWon }
enum InningsPhase { setup, toss, tossChoice, innings1, innings2, completed }

/// Shared reference number-selection rules used across Computer, 1v1, Team, and BCC matches.
/// Selectable numbers: 0, 1, 2, 3, 4, 6 (no 5).
/// - Matching picks -> OUT
/// - Bowler selects 6 AND Batsman selects 0 -> 5 runs
/// - Batsman selects 0 (and bowler != 6) -> 0 runs (defense / dot ball)
/// - Any other non-matching pair -> batsman scores their selected number (1, 2, 3, 4, or 6)
class HandCricketRules {
  HandCricketRules._();

  static const List<int> selectableNumbers = [0, 1, 2, 3, 4, 6];
  static const int unsubmittedMove = -1;

  static bool isValidPick(int n) => selectableNumbers.contains(n);

  static ({bool isWicket, int runs, bool isSpecialFive}) resolveBall({
    required int batterPick,
    required int bowlerPick,
  }) {
    if (batterPick == bowlerPick) {
      return (isWicket: true, runs: 0, isSpecialFive: false);
    }
    if (bowlerPick == 6 && batterPick == 0) {
      return (isWicket: false, runs: 5, isSpecialFive: true);
    }
    if (batterPick == 0) {
      return (isWicket: false, runs: 0, isSpecialFive: false);
    }
    return (isWicket: false, runs: batterPick, isSpecialFive: false);
  }

  static String describeBall({
    required String batterName,
    required int batterPick,
    required int bowlerPick,
    required bool isWicket,
    required int runs,
    required bool isSpecialFive,
  }) {
    if (isWicket) {
      return 'OUT! Both picked $batterPick — $batterName loses a wicket!';
    }
    if (isSpecialFive) {
      return 'FIVE! Bowler picked 6 and $batterName played 0 — 5 bonus runs!';
    }
    if (runs == 0) {
      return 'DOT BALL! $batterName defended safely (bowler picked $bowlerPick).';
    }
    if (runs == 6) {
      return 'SIX! $batterName smashed 6 runs (bowler picked $bowlerPick)!';
    }
    if (runs == 4) {
      return 'FOUR! $batterName cracked 4 runs (bowler picked $bowlerPick)!';
    }
    return '$batterName scored $runs run${runs == 1 ? '' : 's'} (bowler picked $bowlerPick).';
  }
}

class FallOfWicket {
  final int innings;
  final int wicketNumber;
  final int runsAtFall;
  final String overAtFall;
  final String batterName;

  const FallOfWicket({
    required this.innings,
    required this.wicketNumber,
    required this.runsAtFall,
    required this.overAtFall,
    required this.batterName,
  });

  String format() => '$runsAtFall-$wicketNumber ($batterName, $overAtFall ov)';

  Map<String, dynamic> toMap() => {
        'innings': innings,
        'wicketNumber': wicketNumber,
        'runsAtFall': runsAtFall,
        'overAtFall': overAtFall,
        'batterName': batterName,
      };

  factory FallOfWicket.fromMap(Map<String, dynamic> m) => FallOfWicket(
        innings: m['innings'] is int ? m['innings'] : int.tryParse('${m['innings']}') ?? 1,
        wicketNumber: m['wicketNumber'] is int ? m['wicketNumber'] : int.tryParse('${m['wicketNumber']}') ?? 1,
        runsAtFall: m['runsAtFall'] is int ? m['runsAtFall'] : int.tryParse('${m['runsAtFall']}') ?? 0,
        overAtFall: '${m['overAtFall'] ?? '0.0'}',
        batterName: '${m['batterName'] ?? 'Batter'}',
      );
}

class BallDeliveryResult {
  final int batterPick;
  final int bowlerPick;
  final bool isWicket;
  final bool isSpecialFive;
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
    this.isSpecialFive = false,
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
  int playerBallsBowled = 0;
  int playerRunsConceded = 0;

  int opponentRuns = 0;
  int opponentFours = 0;
  int opponentSixes = 0;
  int opponentBallsFaced = 0;
  int opponentWicketsLost = 0;
  int opponentWicketsTaken = 0;
  int opponentBallsBowled = 0;
  int opponentRunsConceded = 0;

  bool _playerFiftyAnnounced = false;
  bool _playerHundredAnnounced = false;

  int targetRuns = 0;
  String result = ''; // 'won' | 'lost' | 'tied'
  String resultSummary = '';

  CoinSide? coinCalled;
  CoinSide? coinResult;
  int consecutiveBoundaries = 0;
  int consecutiveWickets = 0;
  int wicketCounter = 0;
  final List<String> recentOutcomes = [];

  final List<int> _playerHistory = [];
  final List<String> ballLog = [];
  final List<FallOfWicket> fallOfWickets = [];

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
  int get ballsRemaining => (totalBalls - currentBalls).clamp(0, totalBalls);
  int get runsNeeded =>
      currentInnings == 2 ? (targetRuns - innings2Runs).clamp(0, 9999) : 0;
  bool get isPressureSituation =>
      currentInnings == 2 &&
      (ballsRemaining <= 6 ||
          (ballsRemaining > 0 && (runsNeeded / ballsRemaining) * 6.0 >= 14.0) ||
          (totalWickets - currentWickets) <= 1);

  static String formatOvers(int balls) => '${balls ~/ 6}.${balls % 6}';

  int _randomSelectable() =>
      HandCricketRules.selectableNumbers[_rng.nextInt(HandCricketRules.selectableNumbers.length)];

  /// Traditional fair random Heads & Tails coin flip.
  /// Never manipulated to favor either side.
  ({CoinSide actualSide, bool playerWon}) performCoinToss(CoinSide calledSide) {
    coinCalled = calledSide;
    final actual = _rng.nextBool() ? CoinSide.heads : CoinSide.tails;
    coinResult = actual;
    final won = calledSide == actual;
    tossOutcome = won ? TossOutcome.playerWon : TossOutcome.computerWon;
    if (won) {
      phase = InningsPhase.tossChoice;
    } else {
      final compBats = difficulty == ComputerDifficulty.hard
          ? _rng.nextDouble() < 0.4
          : _rng.nextBool();
      playerBatsFirst = !compBats;
      isPlayerBatting = playerBatsFirst;
      phase = InningsPhase.innings1;
    }
    return (actualSide: actual, playerWon: won);
  }

  /// Legacy Odd/Even toss retained for backward compatibility.
  TossOutcome performToss({required bool playerCalledOdd, required int playerNumber}) {
    final compNum = _randomSelectable();
    final sum = playerNumber + compNum;
    final isOdd = sum.isOdd;
    final won = (playerCalledOdd == isOdd);
    tossOutcome = won ? TossOutcome.playerWon : TossOutcome.computerWon;
    if (won) {
      phase = InningsPhase.tossChoice;
    } else {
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
      return _randomSelectable();
    }

    final window = difficulty == ComputerDifficulty.hard
        ? _playerHistory.reversed.take(12).toList()
        : _playerHistory.reversed.take(6).toList();
    final freq = <int, int>{for (final n in HandCricketRules.selectableNumbers) n: 0};
    for (final v in window) {
      if (freq.containsKey(v)) freq[v] = freq[v]! + 1;
    }

    int mostCommon = HandCricketRules.selectableNumbers.first;
    for (final n in HandCricketRules.selectableNumbers) {
      if (freq[n]! > freq[mostCommon]!) mostCommon = n;
    }

    if (computerIsBowling) {
      final matchChance = difficulty == ComputerDifficulty.hard ? 0.34 : 0.22;
      if (_rng.nextDouble() < matchChance) return mostCommon;
      // Avoid bowling 6 excessively if player loves 0
      final pool = (freq[0]! >= 2 && _rng.nextDouble() < 0.5)
          ? [0, 1, 2, 3, 4]
          : HandCricketRules.selectableNumbers;
      return pool[_rng.nextInt(pool.length)];
    } else {
      // Computer is batting: favor 4, 6 (or 0 counter when player frequently bowls 6!)
      if (mostCommon == 6 && difficulty != ComputerDifficulty.easy && _rng.nextDouble() < 0.45) {
        return 0;
      }
      final candidates = HandCricketRules.selectableNumbers
          .where((n) => n != mostCommon)
          .toList();
      final highBias = difficulty == ComputerDifficulty.hard ? 0.65 : 0.45;
      if (_rng.nextDouble() < highBias) {
        final highs = candidates.where((n) => n == 4 || n == 6).toList();
        if (highs.isNotEmpty) return highs[_rng.nextInt(highs.length)];
      }
      return candidates[_rng.nextInt(candidates.length)];
    }
  }

  BallDeliveryResult playBall(int playerPick) {
    final safePlayerPick = HandCricketRules.isValidPick(playerPick) ? playerPick : 0;
    final compPick = _pickComputerNumber(computerIsBowling: isPlayerBatting);
    _playerHistory.add(safePlayerPick);

    final batterPick = isPlayerBatting ? safePlayerPick : compPick;
    final bowlerPick = isPlayerBatting ? compPick : safePlayerPick;
    final outcome = HandCricketRules.resolveBall(
      batterPick: batterPick,
      bowlerPick: bowlerPick,
    );
    final isWicket = outcome.isWicket;
    final runs = outcome.runs;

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
    final actor = isPlayerBatting ? playerName : opponentName;

    if (isPlayerBatting) {
      playerBallsFaced++;
      opponentBallsBowled++;
      if (isWicket) {
        opponentWicketsTaken++;
      } else {
        playerRuns += runs;
        opponentRunsConceded += runs;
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
      opponentBallsFaced++;
      playerBallsBowled++;
      if (isWicket) {
        playerWicketsTaken++;
        opponentWicketsLost++;
      } else {
        opponentRuns += runs;
        playerRunsConceded += runs;
        if (runs == 4) opponentFours++;
        if (runs == 6) opponentSixes++;
      }
    }

    if (isWicket) {
      consecutiveWickets++;
      consecutiveBoundaries = 0;
      wicketCounter++;
      recentOutcomes.add('W');
      fallOfWickets.add(FallOfWicket(
        innings: currentInnings,
        wicketNumber: currentWickets,
        runsAtFall: currentRuns,
        overAtFall: formatOvers(currentBalls),
        batterName: actor,
      ));
    } else {
      consecutiveWickets = 0;
      if (runs == 4 || runs == 6 || outcome.isSpecialFive) {
        consecutiveBoundaries++;
      } else {
        consecutiveBoundaries = 0;
      }
      recentOutcomes.add(outcome.isSpecialFive ? '5*' : '$runs');
    }
    if (recentOutcomes.length > 6) recentOutcomes.removeAt(0);

    final desc = HandCricketRules.describeBall(
      batterName: actor,
      batterPick: batterPick,
      bowlerPick: bowlerPick,
      isWicket: isWicket,
      runs: runs,
      isSpecialFive: outcome.isSpecialFive,
    );

    ballLog.insert(0, '${formatOvers(currentBalls)} — $desc');
    if (ballLog.length > 40) ballLog.removeLast();

    final snapBoundaries = consecutiveBoundaries;
    final snapWickets = consecutiveWickets;
    bool inningsEnded = false;
    bool matchEnded = false;

    if (currentInnings == 1) {
      if (innings1Wickets >= totalWickets || innings1Balls >= totalBalls) {
        inningsEnded = true;
        targetRuns = innings1Runs + 1;
        isPlayerBatting = !playerBatsFirst;
        phase = InningsPhase.innings2;
        consecutiveBoundaries = 0;
        consecutiveWickets = 0;
        recentOutcomes.clear();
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
    _lastDeliveryBoundaries = snapBoundaries;
    _lastDeliveryWickets = snapWickets;

    return BallDeliveryResult(
      batterPick: batterPick,
      bowlerPick: bowlerPick,
      isWicket: isWicket,
      isSpecialFive: outcome.isSpecialFive,
      runsScored: runs,
      hitFifty: hitFifty,
      hitHundred: hitHundred,
      inningsEnded: inningsEnded,
      matchEnded: matchEnded,
      description: desc,
    );
  }

  int _lastDeliveryBoundaries = 0;
  int _lastDeliveryWickets = 0;
  int get lastDeliveryConsecutiveBoundaries => _lastDeliveryBoundaries;
  int get lastDeliveryConsecutiveWickets => _lastDeliveryWickets;

  /// Builds a rich, exact-score context payload for Gemini AI commentary.
  MatchCommentaryContext buildCommentaryContext({
    required String matchId,
    required BallDeliveryResult delivery,
    required CommentaryEventType event,
    required bool wasPlayerBatting,
  }) {
    final inn = delivery.matchEnded ? 2 : (delivery.inningsEnded ? 1 : currentInnings);
    final ballsBowled = inn == 1 ? innings1Balls : innings2Balls;
    final rem = (totalBalls - ballsBowled).clamp(0, totalBalls);
    final scoreNow = delivery.matchEnded
        ? (result == 'won' ? playerRuns : opponentRuns)
        : (delivery.inningsEnded ? innings1Runs : currentRuns);
    final wktsNow = delivery.inningsEnded ? innings1Wickets : currentWickets;
    final needNow = inn == 2 ? (targetRuns - innings2Runs).clamp(0, 9999) : 0;
    final winnerName = result == 'won'
        ? playerName
        : (result == 'lost' ? opponentName : '');

    return MatchCommentaryContext(
      eventKey: '${matchId}_${inn}_$ballsBowled',
      event: event,
      batsman: wasPlayerBatting ? playerName : opponentName,
      bowler: wasPlayerBatting ? opponentName : playerName,
      score: scoreNow,
      wickets: wktsNow,
      totalWickets: totalWickets,
      oversFormatted: formatOvers(ballsBowled),
      totalOvers: totalOvers,
      innings: inn,
      target: targetRuns,
      runsNeeded: needNow,
      ballsRemaining: rem,
      runsOnBall: delivery.runsScored,
      batterPick: delivery.batterPick,
      bowlerPick: delivery.bowlerPick,
      isWicket: delivery.isWicket,
      isSpecialFive: delivery.isSpecialFive,
      consecutiveBoundaries: _lastDeliveryBoundaries,
      consecutiveWickets: _lastDeliveryWickets,
      recentOutcomes: List<String>.from(recentOutcomes),
      winner: winnerName,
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
