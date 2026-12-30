enum PlayerRole { wicketKeeper, batsman, allRounder, bowler }

extension PlayerRoleX on PlayerRole {
  /// Strictly ordered categories per specification:
  /// 1. Wicket Keepers, 2. Batsmen, 3. All-Rounders, 4. Bowlers
  String get categoryTitle {
    switch (this) {
      case PlayerRole.wicketKeeper:
        return 'Wicket Keepers';
      case PlayerRole.batsman:
        return 'Batsmen';
      case PlayerRole.allRounder:
        return 'All-Rounders';
      case PlayerRole.bowler:
        return 'Bowlers';
    }
  }

  String get shortLabel {
    switch (this) {
      case PlayerRole.wicketKeeper:
        return 'WK';
      case PlayerRole.batsman:
        return 'BAT';
      case PlayerRole.allRounder:
        return 'AR';
      case PlayerRole.bowler:
        return 'BOWL';
    }
  }
}

class CricketCountry {
  final String code;
  final String name;
  final String flagEmoji;

  const CricketCountry({
    required this.code,
    required this.name,
    required this.flagEmoji,
  });
}

class CricketPlayer {
  final String id;
  final String name;
  final String countryCode;
  final String countryName;
  final PlayerRole role;
  final String era; // '90s', '2000s', '2010s', '2020s', 'All'
  final bool isVerifiedRealPlayer; // false = clearly labeled sample database entry
  final String summary;
  final int rating; // 70..99

  const CricketPlayer({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.countryName,
    required this.role,
    this.era = 'All',
    this.isVerifiedRealPlayer = false,
    required this.summary,
    this.rating = 82,
  });
}

class BccSquadRules {
  final int wicketKeepers;
  final int batsmen;
  final int allRounders;
  final int bowlers;

  const BccSquadRules({
    this.wicketKeepers = 2,
    this.batsmen = 8,
    this.allRounders = 1,
    this.bowlers = 3,
  });

  int get total => wicketKeepers + batsmen + allRounders + bowlers;

  int requiredFor(PlayerRole role) {
    switch (role) {
      case PlayerRole.wicketKeeper:
        return wicketKeepers;
      case PlayerRole.batsman:
        return batsmen;
      case PlayerRole.allRounder:
        return allRounders;
      case PlayerRole.bowler:
        return bowlers;
    }
  }

  /// Validates the selected squad and returns a clear user/screen-reader message.
  SquadValidationResult validate(List<CricketPlayer> selected) {
    final counts = <PlayerRole, int>{
      PlayerRole.wicketKeeper: 0,
      PlayerRole.batsman: 0,
      PlayerRole.allRounder: 0,
      PlayerRole.bowler: 0,
    };
    for (final p in selected) {
      counts[p.role] = (counts[p.role] ?? 0) + 1;
    }

    final missingParts = <String>[];
    final excessParts = <String>[];

    for (final role in PlayerRole.values) {
      final req = requiredFor(role);
      final cur = counts[role] ?? 0;
      if (cur < req) {
        final diff = req - cur;
        missingParts.add('$diff ${_pluralize(role.categoryTitle, diff)}');
      } else if (cur > req) {
        final diff = cur - req;
        excessParts.add('$diff ${_pluralize(role.categoryTitle, diff)}');
      }
    }

    if (missingParts.isEmpty && excessParts.isEmpty) {
      return SquadValidationResult(
        isValid: true,
        counts: counts,
        headline: 'Squad Complete!',
        message: 'All $total players selected accurately. You can now choose your Captain.',
      );
    }

    final buf = StringBuffer();
    if (missingParts.isNotEmpty) {
      buf.write('Please select ${_joinNatural(missingParts)}.');
    }
    if (excessParts.isNotEmpty) {
      if (buf.isNotEmpty) buf.write(' ');
      buf.write('Please remove ${_joinNatural(excessParts)}.');
    }

    return SquadValidationResult(
      isValid: false,
      counts: counts,
      headline: 'Your squad selection is incomplete.',
      message: buf.toString(),
    );
  }

  String _pluralize(String title, int count) {
    if (count == 1) {
      if (title == 'Wicket Keepers') return 'Wicket Keeper';
      if (title == 'Batsmen') return 'Batsman';
      if (title == 'All-Rounders') return 'All-Rounder';
      if (title == 'Bowlers') return 'Bowler';
    }
    return title;
  }

  String _joinNatural(List<String> parts) {
    if (parts.length == 1) return parts.first;
    if (parts.length == 2) return '${parts[0]} and ${parts[1]}';
    return '${parts.sublist(0, parts.length - 1).join(', ')}, and ${parts.last}';
  }
}

class SquadValidationResult {
  final bool isValid;
  final Map<PlayerRole, int> counts;
  final String headline;
  final String message;

  const SquadValidationResult({
    required this.isValid,
    required this.counts,
    required this.headline,
    required this.message,
  });
}

class TournamentTeamEntry {
  final String id;
  final String name;
  final String countryCode;
  final String flagEmoji;
  final String captainName;
  final bool isUserTeam;

  const TournamentTeamEntry({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.flagEmoji,
    required this.captainName,
    this.isUserTeam = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'countryCode': countryCode,
        'flagEmoji': flagEmoji,
        'captainName': captainName,
        'isUserTeam': isUserTeam,
      };

  factory TournamentTeamEntry.fromMap(Map<String, dynamic> m) =>
      TournamentTeamEntry(
        id: '${m['id'] ?? ''}',
        name: '${m['name'] ?? ''}',
        countryCode: '${m['countryCode'] ?? ''}',
        flagEmoji: '${m['flagEmoji'] ?? '🏏'}',
        captainName: '${m['captainName'] ?? 'Captain'}',
        isUserTeam: m['isUserTeam'] == true,
      );
}

class TournamentFixture {
  final String id;
  final String stage; // 'Group', 'Semi-Final 1', 'Semi-Final 2', 'Final'
  final String teamA;
  final String teamB;
  final int teamAScore;
  final int teamAWickets;
  final int teamBScore;
  final int teamBWickets;
  final String status; // 'upcoming', 'live', 'completed'
  final String winner;

  const TournamentFixture({
    required this.id,
    required this.stage,
    required this.teamA,
    required this.teamB,
    this.teamAScore = 0,
    this.teamAWickets = 0,
    this.teamBScore = 0,
    this.teamBWickets = 0,
    this.status = 'upcoming',
    this.winner = '',
  });

  TournamentFixture copyWith({
    int? teamAScore,
    int? teamAWickets,
    int? teamBScore,
    int? teamBWickets,
    String? status,
    String? winner,
  }) =>
      TournamentFixture(
        id: id,
        stage: stage,
        teamA: teamA,
        teamB: teamB,
        teamAScore: teamAScore ?? this.teamAScore,
        teamAWickets: teamAWickets ?? this.teamAWickets,
        teamBScore: teamBScore ?? this.teamBScore,
        teamBWickets: teamBWickets ?? this.teamBWickets,
        status: status ?? this.status,
        winner: winner ?? this.winner,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'stage': stage,
        'teamA': teamA,
        'teamB': teamB,
        'teamAScore': teamAScore,
        'teamAWickets': teamAWickets,
        'teamBScore': teamBScore,
        'teamBWickets': teamBWickets,
        'status': status,
        'winner': winner,
      };

  factory TournamentFixture.fromMap(Map<String, dynamic> m) {
    int pInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
    return TournamentFixture(
      id: '${m['id'] ?? ''}',
      stage: '${m['stage'] ?? 'Group'}',
      teamA: '${m['teamA'] ?? ''}',
      teamB: '${m['teamB'] ?? ''}',
      teamAScore: pInt(m['teamAScore']),
      teamAWickets: pInt(m['teamAWickets']),
      teamBScore: pInt(m['teamBScore']),
      teamBWickets: pInt(m['teamBWickets']),
      status: '${m['status'] ?? 'upcoming'}',
      winner: '${m['winner'] ?? ''}',
    );
  }
}

class TournamentStanding {
  final String teamName;
  final int played;
  final int won;
  final int lost;
  final int points;
  final double nrr;

  const TournamentStanding({
    required this.teamName,
    this.played = 0,
    this.won = 0,
    this.lost = 0,
    this.points = 0,
    this.nrr = 0.0,
  });

  Map<String, dynamic> toMap() => {
        'teamName': teamName,
        'played': played,
        'won': won,
        'lost': lost,
        'points': points,
        'nrr': nrr,
      };

  factory TournamentStanding.fromMap(Map<String, dynamic> m) {
    int pInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
    double pDbl(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0;
    return TournamentStanding(
      teamName: '${m['teamName'] ?? ''}',
      played: pInt(m['played']),
      won: pInt(m['won']),
      lost: pInt(m['lost']),
      points: pInt(m['points']),
      nrr: pDbl(m['nrr']),
    );
  }
}

class BccTournament {
  final String tournamentId;
  final String ownerUid;
  final String type; // 'bcc' | 'team'
  final String name;
  final String format; // '90 Overs', '2000s', '2010s', '2020s', or custom
  final String countryCode;
  final String countryName;
  final List<String> squadPlayerIds;
  final String captainPlayerId;
  final String rulesSummary;
  final String status; // 'setup', 'group', 'semifinal', 'final', 'completed'
  final List<TournamentTeamEntry> teams;
  final List<TournamentFixture> fixtures;
  final List<TournamentStanding> standings;
  final String winnerTeamName;
  final List<String> participantUids;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BccTournament({
    required this.tournamentId,
    required this.ownerUid,
    this.type = 'bcc',
    required this.name,
    required this.format,
    this.countryCode = '',
    this.countryName = '',
    this.squadPlayerIds = const [],
    this.captainPlayerId = '',
    this.rulesSummary = '',
    this.status = 'group',
    this.teams = const [],
    this.fixtures = const [],
    this.standings = const [],
    this.winnerTeamName = '',
    this.participantUids = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  static const List<String> defaultFormats = [
    '90 Overs',
    '2000s',
    '2010s',
    '2020s',
  ];

  Map<String, dynamic> toMap() => {
        'tournamentId': tournamentId,
        'ownerUid': ownerUid,
        'type': type,
        'name': name,
        'format': format,
        'countryCode': countryCode,
        'countryName': countryName,
        'squadPlayerIds': squadPlayerIds,
        'captainPlayerId': captainPlayerId,
        'rulesSummary': rulesSummary,
        'status': status,
        'teams': teams.map((e) => e.toMap()).toList(),
        'fixtures': fixtures.map((e) => e.toMap()).toList(),
        'standings': standings.map((e) => e.toMap()).toList(),
        'winnerTeamName': winnerTeamName,
        'participantUids': participantUids,
        'createdAt': createdAt.toUtc(),
        'updatedAt': updatedAt.toUtc(),
      };

  factory BccTournament.fromMap(Map<String, dynamic> m) {
    DateTime pDt(dynamic v) => v is DateTime ? v.toUtc() : (DateTime.tryParse('$v')?.toUtc() ?? DateTime.now().toUtc());
    List<String> pStrList(dynamic v) => v is List ? v.map((e) => '$e').toList() : const [];
    final rawTeams = m['teams'] is List ? m['teams'] as List : const [];
    final rawFixtures = m['fixtures'] is List ? m['fixtures'] as List : const [];
    final rawStandings = m['standings'] is List ? m['standings'] as List : const [];

    return BccTournament(
      tournamentId: '${m['tournamentId'] ?? ''}',
      ownerUid: '${m['ownerUid'] ?? ''}',
      type: '${m['type'] ?? 'bcc'}',
      name: '${m['name'] ?? 'BCC Tournament'}',
      format: '${m['format'] ?? '2020s'}',
      countryCode: '${m['countryCode'] ?? ''}',
      countryName: '${m['countryName'] ?? ''}',
      squadPlayerIds: pStrList(m['squadPlayerIds']),
      captainPlayerId: '${m['captainPlayerId'] ?? ''}',
      rulesSummary: '${m['rulesSummary'] ?? ''}',
      status: '${m['status'] ?? 'group'}',
      teams: rawTeams
          .whereType<Map>()
          .map((e) => TournamentTeamEntry.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      fixtures: rawFixtures
          .whereType<Map>()
          .map((e) => TournamentFixture.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      standings: rawStandings
          .whereType<Map>()
          .map((e) => TournamentStanding.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      winnerTeamName: '${m['winnerTeamName'] ?? ''}',
      participantUids: pStrList(m['participantUids']),
      createdAt: pDt(m['createdAt']),
      updatedAt: pDt(m['updatedAt']),
    );
  }
}
