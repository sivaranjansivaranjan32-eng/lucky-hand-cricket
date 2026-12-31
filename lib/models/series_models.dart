import '../models/match_models.dart';

/// Saved user-curated squad built manually from the player catalog (never auto-selected).
class SavedSquad {
  final String id;
  final String name;
  final String countryCode;
  final String countryName;
  final List<String> playerIds;
  final String captainId;
  final String viceCaptainId;
  final String wicketKeeperId;
  final DateTime updatedAt;

  const SavedSquad({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.countryName,
    required this.playerIds,
    required this.captainId,
    this.viceCaptainId = '',
    this.wicketKeeperId = '',
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'countryCode': countryCode,
        'countryName': countryName,
        'playerIds': playerIds,
        'captainId': captainId,
        'viceCaptainId': viceCaptainId,
        'wicketKeeperId': wicketKeeperId,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory SavedSquad.fromMap(Map<String, dynamic> m) => SavedSquad(
        id: '${m['id'] ?? ''}',
        name: '${m['name'] ?? 'My Squad'}',
        countryCode: '${m['countryCode'] ?? 'IN'}',
        countryName: '${m['countryName'] ?? 'India'}',
        playerIds: (m['playerIds'] is List)
            ? (m['playerIds'] as List).map((e) => '$e').toList()
            : const [],
        captainId: '${m['captainId'] ?? ''}',
        viceCaptainId: '${m['viceCaptainId'] ?? ''}',
        wicketKeeperId: '${m['wicketKeeperId'] ?? ''}',
        updatedAt: DateTime.tryParse('${m['updatedAt'] ?? ''}')?.toUtc() ??
            DateTime.now().toUtc(),
      );
}

class SeriesMatch {
  final int matchNumber;
  final int userRuns;
  final int userWicketsLost;
  final String userOvers;
  final int opponentRuns;
  final int opponentWicketsLost;
  final String opponentOvers;
  final int userFours;
  final int userSixes;
  final int userWicketsTaken;
  final int opponentFours;
  final int opponentSixes;
  final int opponentWicketsTaken;
  final String winner; // 'user' | 'opponent' | 'tied' | ''
  final String summary;
  final String status; // 'upcoming' | 'completed'

  const SeriesMatch({
    required this.matchNumber,
    this.userRuns = 0,
    this.userWicketsLost = 0,
    this.userOvers = '0.0',
    this.opponentRuns = 0,
    this.opponentWicketsLost = 0,
    this.opponentOvers = '0.0',
    this.userFours = 0,
    this.userSixes = 0,
    this.userWicketsTaken = 0,
    this.opponentFours = 0,
    this.opponentSixes = 0,
    this.opponentWicketsTaken = 0,
    this.winner = '',
    this.summary = '',
    this.status = 'upcoming',
  });

  bool get isCompleted => status == 'completed';

  SeriesMatch copyWith({
    int? userRuns,
    int? userWicketsLost,
    String? userOvers,
    int? opponentRuns,
    int? opponentWicketsLost,
    String? opponentOvers,
    int? userFours,
    int? userSixes,
    int? userWicketsTaken,
    int? opponentFours,
    int? opponentSixes,
    int? opponentWicketsTaken,
    String? winner,
    String? summary,
    String? status,
  }) =>
      SeriesMatch(
        matchNumber: matchNumber,
        userRuns: userRuns ?? this.userRuns,
        userWicketsLost: userWicketsLost ?? this.userWicketsLost,
        userOvers: userOvers ?? this.userOvers,
        opponentRuns: opponentRuns ?? this.opponentRuns,
        opponentWicketsLost: opponentWicketsLost ?? this.opponentWicketsLost,
        opponentOvers: opponentOvers ?? this.opponentOvers,
        userFours: userFours ?? this.userFours,
        userSixes: userSixes ?? this.userSixes,
        userWicketsTaken: userWicketsTaken ?? this.userWicketsTaken,
        opponentFours: opponentFours ?? this.opponentFours,
        opponentSixes: opponentSixes ?? this.opponentSixes,
        opponentWicketsTaken: opponentWicketsTaken ?? this.opponentWicketsTaken,
        winner: winner ?? this.winner,
        summary: summary ?? this.summary,
        status: status ?? this.status,
      );

  Map<String, dynamic> toMap() => {
        'matchNumber': matchNumber,
        'userRuns': userRuns,
        'userWicketsLost': userWicketsLost,
        'userOvers': userOvers,
        'opponentRuns': opponentRuns,
        'opponentWicketsLost': opponentWicketsLost,
        'opponentOvers': opponentOvers,
        'userFours': userFours,
        'userSixes': userSixes,
        'userWicketsTaken': userWicketsTaken,
        'opponentFours': opponentFours,
        'opponentSixes': opponentSixes,
        'opponentWicketsTaken': opponentWicketsTaken,
        'winner': winner,
        'summary': summary,
        'status': status,
      };

  factory SeriesMatch.fromMap(Map<String, dynamic> m) {
    int pInt(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;
    return SeriesMatch(
      matchNumber: pInt(m['matchNumber']),
      userRuns: pInt(m['userRuns']),
      userWicketsLost: pInt(m['userWicketsLost']),
      userOvers: '${m['userOvers'] ?? '0.0'}',
      opponentRuns: pInt(m['opponentRuns']),
      opponentWicketsLost: pInt(m['opponentWicketsLost']),
      opponentOvers: '${m['opponentOvers'] ?? '0.0'}',
      userFours: pInt(m['userFours']),
      userSixes: pInt(m['userSixes']),
      userWicketsTaken: pInt(m['userWicketsTaken']),
      opponentFours: pInt(m['opponentFours']),
      opponentSixes: pInt(m['opponentSixes']),
      opponentWicketsTaken: pInt(m['opponentWicketsTaken']),
      winner: '${m['winner'] ?? ''}',
      summary: '${m['summary'] ?? ''}',
      status: '${m['status'] ?? 'upcoming'}',
    );
  }
}

class CricketSeries {
  final String id;
  final String name;
  final String format; // 'T20 Series', 'ODI Series', 'Test-Style Series'
  final String userTeamName;
  final String opponentTeamName;
  final String opponentFlag;
  final int totalMatches; // 3, 5, or 7
  final int oversPerMatch;
  final int wicketsPerMatch;
  final ComputerDifficulty difficulty;
  final String squadId;
  final List<SeriesMatch> matches;
  final DateTime createdAt;

  const CricketSeries({
    required this.id,
    required this.name,
    required this.format,
    required this.userTeamName,
    required this.opponentTeamName,
    required this.opponentFlag,
    required this.totalMatches,
    required this.oversPerMatch,
    required this.wicketsPerMatch,
    this.difficulty = ComputerDifficulty.medium,
    this.squadId = '',
    required this.matches,
    required this.createdAt,
  });

  int get userWins => matches.where((m) => m.winner == 'user').length;
  int get opponentWins => matches.where((m) => m.winner == 'opponent').length;
  int get ties => matches.where((m) => m.winner == 'tied').length;
  int get completedCount => matches.where((m) => m.isCompleted).length;
  bool get isCompleted => completedCount >= totalMatches;

  int get userTotalRuns => matches.fold(0, (s, m) => s + m.userRuns);
  int get userTotalFours => matches.fold(0, (s, m) => s + m.userFours);
  int get userTotalSixes => matches.fold(0, (s, m) => s + m.userSixes);
  int get userTotalWickets => matches.fold(0, (s, m) => s + m.userWicketsTaken);

  int get opponentTotalRuns => matches.fold(0, (s, m) => s + m.opponentRuns);
  int get opponentTotalWickets => matches.fold(0, (s, m) => s + m.opponentWicketsTaken);

  String get seriesWinner {
    if (!isCompleted) return '';
    if (userWins > opponentWins) return userTeamName;
    if (opponentWins > userWins) return opponentTeamName;
    return 'Series Drawn';
  }

  /// Balanced batting + bowling impact score for Player of the Series.
  String get playerOfTheSeries {
    final userScore = userTotalRuns + userTotalWickets * 18 + userTotalSixes * 4 + userTotalFours * 2;
    final oppScore = opponentTotalRuns + opponentTotalWickets * 18;
    if (userScore >= oppScore) {
      return '$userTeamName Captain ($userTotalRuns runs, $userTotalWickets wkts)';
    }
    return '$opponentTeamName Star ($opponentTotalRuns runs, $opponentTotalWickets wkts)';
  }

  SeriesMatch? get nextUpcomingMatch {
    for (final m in matches) {
      if (!m.isCompleted) return m;
    }
    return null;
  }

  CricketSeries copyWith({List<SeriesMatch>? matches}) => CricketSeries(
        id: id,
        name: name,
        format: format,
        userTeamName: userTeamName,
        opponentTeamName: opponentTeamName,
        opponentFlag: opponentFlag,
        totalMatches: totalMatches,
        oversPerMatch: oversPerMatch,
        wicketsPerMatch: wicketsPerMatch,
        difficulty: difficulty,
        squadId: squadId,
        matches: matches ?? this.matches,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'format': format,
        'userTeamName': userTeamName,
        'opponentTeamName': opponentTeamName,
        'opponentFlag': opponentFlag,
        'totalMatches': totalMatches,
        'oversPerMatch': oversPerMatch,
        'wicketsPerMatch': wicketsPerMatch,
        'difficulty': difficulty.name,
        'squadId': squadId,
        'matches': matches.map((e) => e.toMap()).toList(),
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory CricketSeries.fromMap(Map<String, dynamic> m) {
    int pInt(dynamic v, int fb) => v is int ? v : int.tryParse('$v') ?? fb;
    final diffName = '${m['difficulty'] ?? 'medium'}';
    final diff = ComputerDifficulty.values.firstWhere(
      (d) => d.name == diffName,
      orElse: () => ComputerDifficulty.medium,
    );
    return CricketSeries(
      id: '${m['id'] ?? ''}',
      name: '${m['name'] ?? 'BCCI Series'}',
      format: '${m['format'] ?? 'T20 Series'}',
      userTeamName: '${m['userTeamName'] ?? 'My XI'}',
      opponentTeamName: '${m['opponentTeamName'] ?? 'Computer XI'}',
      opponentFlag: '${m['opponentFlag'] ?? '🏏'}',
      totalMatches: pInt(m['totalMatches'], 3),
      oversPerMatch: pInt(m['oversPerMatch'], 2),
      wicketsPerMatch: pInt(m['wicketsPerMatch'], 3),
      difficulty: diff,
      squadId: '${m['squadId'] ?? ''}',
      matches: (m['matches'] is List)
          ? (m['matches'] as List)
              .whereType<Map>()
              .map((e) => SeriesMatch.fromMap(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      createdAt: DateTime.tryParse('${m['createdAt'] ?? ''}')?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}
