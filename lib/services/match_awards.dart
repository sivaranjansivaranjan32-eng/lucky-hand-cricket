import 'dart:math';
import 'hand_cricket_engine.dart';

/// Individual player performance snapshot used for Player of the Match & Scorecard.
class PlayerMatchStats {
  final String uid;
  final String name;
  final String avatarId;
  final String teamName;
  final int runs;
  final int ballsFaced;
  final int fours;
  final int sixes;
  final int wickets;
  final int ballsBowled;
  final int runsConceded;
  final bool isWinner;
  final bool isCaptain;
  final String role;

  const PlayerMatchStats({
    required this.uid,
    required this.name,
    this.avatarId = 'bat_gold',
    this.teamName = '',
    this.runs = 0,
    this.ballsFaced = 0,
    this.fours = 0,
    this.sixes = 0,
    this.wickets = 0,
    this.ballsBowled = 0,
    this.runsConceded = 0,
    this.isWinner = false,
    this.isCaptain = false,
    this.role = '',
  });

  double get strikeRate => ballsFaced == 0 ? 0.0 : (runs / ballsFaced) * 100.0;
  double get economyRate => ballsBowled == 0 ? 0.0 : runsConceded / (ballsBowled / 6.0);
  String get oversBowled => HandCricketEngine.formatOvers(ballsBowled);

  /// Balanced impact rating combining batting, boundaries, milestones, bowling hauls,
  /// economy, and match-winning contribution so bowlers (e.g. 5 wickets) can beat pure run scorers.
  double get impactScore {
    double score = 0.0;
    // Batting contribution
    score += runs * 1.0;
    score += fours * 1.2;
    score += sixes * 2.2;
    if (runs >= 50) score += 10.0;
    if (runs >= 100) score += 20.0;
    if (ballsFaced >= 6 && strikeRate >= 150) {
      score += min(12.0, (strikeRate - 150) * 0.08);
    }

    // Bowling contribution (wickets heavily valued — e.g. 5w ≈ 110 + 25 haul bonus = 135+ pts!)
    score += wickets * 22.0;
    if (wickets >= 3) score += 12.0;
    if (wickets >= 5) score += 25.0;
    if (ballsBowled >= 6) {
      final econBonus = (12.0 - economyRate) * 1.5;
      score += econBonus.clamp(-8.0, 14.0);
    }

    // Match-winning impact bonus
    if (isWinner) score += 10.0;
    return score;
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'avatarId': avatarId,
        'teamName': teamName,
        'runs': runs,
        'ballsFaced': ballsFaced,
        'fours': fours,
        'sixes': sixes,
        'wickets': wickets,
        'ballsBowled': ballsBowled,
        'runsConceded': runsConceded,
        'isWinner': isWinner,
        'isCaptain': isCaptain,
        'role': role,
      };

  factory PlayerMatchStats.fromMap(Map<String, dynamic> m) {
    int pInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
    return PlayerMatchStats(
      uid: '${m['uid'] ?? ''}',
      name: '${m['name'] ?? 'Player'}',
      avatarId: '${m['avatarId'] ?? 'bat_gold'}',
      teamName: '${m['teamName'] ?? ''}',
      runs: pInt(m['runs']),
      ballsFaced: pInt(m['ballsFaced']),
      fours: pInt(m['fours']),
      sixes: pInt(m['sixes']),
      wickets: pInt(m['wickets']),
      ballsBowled: pInt(m['ballsBowled']),
      runsConceded: pInt(m['runsConceded']),
      isWinner: m['isWinner'] == true,
      isCaptain: m['isCaptain'] == true,
      role: '${m['role'] ?? ''}',
    );
  }
}

class PlayerOfTheMatchAward {
  final PlayerMatchStats player;
  final double impactPoints;
  final String reason;

  const PlayerOfTheMatchAward({
    required this.player,
    required this.impactPoints,
    required this.reason,
  });

  Map<String, dynamic> toMap() => {
        'uid': player.uid,
        'name': player.name,
        'avatarId': player.avatarId,
        'runs': player.runs,
        'ballsFaced': player.ballsFaced,
        'fours': player.fours,
        'sixes': player.sixes,
        'wickets': player.wickets,
        'ballsBowled': player.ballsBowled,
        'runsConceded': player.runsConceded,
        'impactPoints': impactPoints,
        'reason': reason,
      };
}

class RewardBadge {
  static const String playerOfMatch = 'Player of the Match';
  static const String bestBatter = 'Best Batter';
  static const String bestBowler = 'Best Bowler';
  static const String mostSixes = 'Most Sixes';
  static const String mostWickets = 'Most Wickets';
  static const String matchWinner = 'Match Winner';
  static const String tournamentChampion = 'Tournament Champion';

  static const Map<String, String> emojiMap = {
    playerOfMatch: '🏅',
    bestBatter: '🏏',
    bestBowler: '🎯',
    mostSixes: '💥',
    mostWickets: '🔥',
    matchWinner: '🏆',
    tournamentChampion: '👑',
  };

  static const List<String> all = [
    playerOfMatch,
    bestBatter,
    bestBowler,
    mostSixes,
    mostWickets,
    matchWinner,
    tournamentChampion,
  ];
}

class MatchScorecard {
  final String matchId;
  final String modeLabel;
  final String title;
  final String teamAName;
  final String teamBName;
  final int teamARuns;
  final int teamAWickets;
  final String teamAOvers;
  final int teamBRuns;
  final int teamBWickets;
  final String teamBOvers;
  final String winnerName;
  final String resultSummary;
  final List<PlayerMatchStats> playerStats;
  final List<FallOfWicket> fallOfWickets;
  final PlayerOfTheMatchAward? playerOfTheMatch;
  final Map<String, List<String>> badgesByUid;
  final DateTime playedAt;

  const MatchScorecard({
    required this.matchId,
    required this.modeLabel,
    required this.title,
    required this.teamAName,
    required this.teamBName,
    required this.teamARuns,
    required this.teamAWickets,
    required this.teamAOvers,
    required this.teamBRuns,
    required this.teamBWickets,
    required this.teamBOvers,
    required this.winnerName,
    required this.resultSummary,
    required this.playerStats,
    this.fallOfWickets = const [],
    this.playerOfTheMatch,
    this.badgesByUid = const {},
    required this.playedAt,
  });

  String toPlainTextSummary() {
    final buf = StringBuffer();
    buf.writeln('LUCKY HAND CRICKET — MATCH SCORECARD');
    buf.writeln('====================================');
    buf.writeln('$title ($modeLabel)');
    buf.writeln('$teamAName: $teamARuns/$teamAWickets ($teamAOvers ov)');
    buf.writeln('$teamBName: $teamBRuns/$teamBWickets ($teamBOvers ov)');
    buf.writeln('Result: $resultSummary');
    if (playerOfTheMatch != null) {
      final p = playerOfTheMatch!.player;
      buf.writeln('');
      buf.writeln('Player of the Match: ${p.name}');
      buf.writeln('  Batting: ${p.runs} (${p.ballsFaced}b, ${p.fours}x4, ${p.sixes}x6)');
      buf.writeln('  Bowling: ${p.wickets}/${p.runsConceded} (${p.oversBowled} ov)');
      buf.writeln('  Reason: ${playerOfTheMatch!.reason}');
    }
    buf.writeln('');
    buf.writeln('BATTING SCORECARD');
    buf.writeln('Player                R   B   4s  6s   SR');
    for (final p in playerStats) {
      final n = p.name.length > 18 ? p.name.substring(0, 18) : p.name.padRight(18);
      buf.writeln(
        '$n ${p.runs.toString().padLeft(3)} ${p.ballsFaced.toString().padLeft(3)} '
        '${p.fours.toString().padLeft(3)} ${p.sixes.toString().padLeft(3)} '
        '${p.strikeRate.toStringAsFixed(1).padLeft(5)}',
      );
    }
    buf.writeln('');
    buf.writeln('BOWLING SCORECARD');
    buf.writeln('Bowler                O    R   W  Econ');
    for (final p in playerStats.where((e) => e.ballsBowled > 0 || e.wickets > 0)) {
      final n = p.name.length > 18 ? p.name.substring(0, 18) : p.name.padRight(18);
      buf.writeln(
        '$n ${p.oversBowled.padLeft(4)} ${p.runsConceded.toString().padLeft(4)} '
        '${p.wickets.toString().padLeft(3)} ${p.economyRate.toStringAsFixed(1).padLeft(5)}',
      );
    }
    if (fallOfWickets.isNotEmpty) {
      buf.writeln('');
      buf.writeln('FALL OF WICKETS');
      for (final f in fallOfWickets) {
        buf.writeln('  Inn ${f.innings}: ${f.format()}');
      }
    }
    buf.writeln('');
    buf.writeln('Played on Lucky Hand Cricket');
    return buf.toString();
  }

  List<String> toPdfLines() {
    final lines = <String>[
      '## MATCH SUMMARY',
      '$teamAName: $teamARuns/$teamAWickets ($teamAOvers ov)',
      '$teamBName: $teamBRuns/$teamBWickets ($teamBOvers ov)',
      'Result: $resultSummary',
      '',
    ];
    if (playerOfTheMatch != null) {
      final p = playerOfTheMatch!.player;
      lines.addAll([
        '## PLAYER OF THE MATCH',
        'Winner: ${p.name}',
        'Batting: ${p.runs} runs (${p.ballsFaced} balls, ${p.fours} fours, ${p.sixes} sixes)',
        'Bowling: ${p.wickets} wkts for ${p.runsConceded} runs (${p.oversBowled} overs)',
        'Reason: ${playerOfTheMatch!.reason}',
        '',
      ]);
    }
    lines.add('## BATTING');
    lines.add('Player               R    B   4s   6s     SR');
    for (final p in playerStats) {
      final n = p.name.length > 18 ? p.name.substring(0, 18) : p.name.padRight(18);
      lines.add(
        '$n ${p.runs.toString().padLeft(4)} ${p.ballsFaced.toString().padLeft(4)} '
        '${p.fours.toString().padLeft(4)} ${p.sixes.toString().padLeft(4)} '
        '${p.strikeRate.toStringAsFixed(1).padLeft(6)}',
      );
    }
    lines.add('');
    lines.add('## BOWLING');
    lines.add('Bowler               O    R    W   Econ');
    for (final p in playerStats.where((e) => e.ballsBowled > 0 || e.wickets > 0)) {
      final n = p.name.length > 18 ? p.name.substring(0, 18) : p.name.padRight(18);
      lines.add(
        '$n ${p.oversBowled.padLeft(4)} ${p.runsConceded.toString().padLeft(4)} '
        '${p.wickets.toString().padLeft(4)} ${p.economyRate.toStringAsFixed(1).padLeft(6)}',
      );
    }
    if (fallOfWickets.isNotEmpty) {
      lines.add('');
      lines.add('## FALL OF WICKETS');
      for (final f in fallOfWickets) {
        lines.add('Innings ${f.innings}: ${f.format()}');
      }
    }
    return lines;
  }
}

class MatchAwardsEngine {
  MatchAwardsEngine._();

  static PlayerOfTheMatchAward? selectPlayerOfTheMatch(List<PlayerMatchStats> players) {
    if (players.isEmpty) return null;
    final ranked = List<PlayerMatchStats>.from(players)
      ..sort((a, b) => b.impactScore.compareTo(a.impactScore));
    final best = ranked.first;
    final reasons = <String>[];
    if (best.wickets >= 5) {
      reasons.add('match-defining ${best.wickets}-wicket haul');
    } else if (best.wickets >= 3) {
      reasons.add('clinical ${best.wickets}-wicket bowling spell');
    } else if (best.wickets > 0 && best.wickets * 22 >= best.runs) {
      reasons.add('${best.wickets} crucial wicket${best.wickets == 1 ? '' : 's'}');
    }
    if (best.runs >= 100) {
      reasons.add('brilliant century (${best.runs} runs)');
    } else if (best.runs >= 50) {
      reasons.add('standout ${best.runs}-run knock');
    } else if (best.runs > 0 && (reasons.isEmpty || best.runs >= 25)) {
      reasons.add('${best.runs} runs (${best.fours}x4, ${best.sixes}x6)');
    }
    if (best.isWinner) reasons.add('helped seal victory');
    final reasonText = reasons.isEmpty
        ? 'Best all-round contribution (${best.impactScore.toStringAsFixed(1)} pts).'
        : '${reasons.join(' • ')} (${best.impactScore.toStringAsFixed(1)} impact pts).';

    return PlayerOfTheMatchAward(
      player: best,
      impactPoints: double.parse(best.impactScore.toStringAsFixed(1)),
      reason: reasonText,
    );
  }

  static Map<String, List<String>> computeBadges(
    List<PlayerMatchStats> players, {
    bool isTournamentFinal = false,
  }) {
    final map = <String, List<String>>{};
    if (players.isEmpty) return map;

    void add(String uid, String badge) {
      if (uid.isEmpty) return;
      final list = map.putIfAbsent(uid, () => []);
      if (!list.contains(badge)) list.add(badge);
    }

    final potm = selectPlayerOfTheMatch(players);
    if (potm != null) add(potm.player.uid, RewardBadge.playerOfMatch);

    final topRuns = List<PlayerMatchStats>.from(players)
      ..sort((a, b) => b.runs.compareTo(a.runs));
    if (topRuns.first.runs > 0) add(topRuns.first.uid, RewardBadge.bestBatter);

    final topWkts = List<PlayerMatchStats>.from(players)
      ..sort((a, b) => b.wickets.compareTo(a.wickets));
    if (topWkts.first.wickets > 0) {
      add(topWkts.first.uid, RewardBadge.bestBowler);
      add(topWkts.first.uid, RewardBadge.mostWickets);
    }

    final topSixes = List<PlayerMatchStats>.from(players)
      ..sort((a, b) => b.sixes.compareTo(a.sixes));
    if (topSixes.first.sixes > 0) add(topSixes.first.uid, RewardBadge.mostSixes);

    for (final p in players.where((e) => e.isWinner)) {
      add(p.uid, RewardBadge.matchWinner);
      if (isTournamentFinal) add(p.uid, RewardBadge.tournamentChampion);
    }
    return map;
  }
}
