class TeamLogoPreset {
  final String id;
  final String label;
  final String emoji;
  final int colorHex;

  const TeamLogoPreset({
    required this.id,
    required this.label,
    required this.emoji,
    required this.colorHex,
  });

  static const List<TeamLogoPreset> all = [
    TeamLogoPreset(id: 'shield_emerald', label: 'Emerald Strikers', emoji: '🛡️', colorHex: 0xFF0D6B44),
    TeamLogoPreset(id: 'tiger_gold', label: 'Golden Tigers', emoji: '🐯', colorHex: 0xFFB8860B),
    TeamLogoPreset(id: 'fire_kings', label: 'Fire Kings', emoji: '🔥', colorHex: 0xFFB71C1C),
    TeamLogoPreset(id: 'blue_wave', label: 'Ocean Titans', emoji: '🌊', colorHex: 0xFF0277BD),
    TeamLogoPreset(id: 'thunder', label: 'Thunder Bolts', emoji: '⚡', colorHex: 0xFF4527A0),
    TeamLogoPreset(id: 'crown_xi', label: 'Royal Crown XI', emoji: '👑', colorHex: 0xFF00695C),
  ];

  static TeamLogoPreset byId(String id) =>
      all.firstWhere((e) => e.id == id, orElse: () => all.first);
}

class CricketTeam {
  final String teamId;
  final String name;
  final String logoId;
  final String ownerUid;
  final String captainUid;
  final String inviteCode;
  final List<String> memberIds;
  final Map<String, String> memberNames;
  final int matchesPlayed;
  final int wins;
  final int losses;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CricketTeam({
    required this.teamId,
    required this.name,
    required this.logoId,
    required this.ownerUid,
    required this.captainUid,
    required this.inviteCode,
    required this.memberIds,
    required this.memberNames,
    this.matchesPlayed = 0,
    this.wins = 0,
    this.losses = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  String get captainName => memberNames[captainUid] ?? 'Captain';

  Map<String, dynamic> toMap() => {
        'teamId': teamId,
        'name': name,
        'logoId': logoId,
        'ownerUid': ownerUid,
        'captainUid': captainUid,
        'inviteCode': inviteCode,
        'memberIds': memberIds,
        'memberNames': memberNames,
        'matchesPlayed': matchesPlayed,
        'wins': wins,
        'losses': losses,
        'createdAt': createdAt.toUtc(),
        'updatedAt': updatedAt.toUtc(),
      };

  factory CricketTeam.fromMap(Map<String, dynamic> m) {
    int pInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
    DateTime pDt(dynamic v) => v is DateTime ? v.toUtc() : (DateTime.tryParse('$v')?.toUtc() ?? DateTime.now().toUtc());
    final rawMembers = m['memberIds'];
    final members = rawMembers is List ? rawMembers.map((e) => '$e').toList() : <String>[];
    final rawNames = m['memberNames'];
    final names = <String, String>{};
    if (rawNames is Map) {
      rawNames.forEach((k, v) => names['$k'] = '$v');
    }
    return CricketTeam(
      teamId: '${m['teamId'] ?? ''}',
      name: '${m['name'] ?? 'Team'}',
      logoId: '${m['logoId'] ?? 'shield_emerald'}',
      ownerUid: '${m['ownerUid'] ?? ''}',
      captainUid: '${m['captainUid'] ?? ''}',
      inviteCode: '${m['inviteCode'] ?? ''}',
      memberIds: members,
      memberNames: names,
      matchesPlayed: pInt(m['matchesPlayed']),
      wins: pInt(m['wins']),
      losses: pInt(m['losses']),
      createdAt: pDt(m['createdAt']),
      updatedAt: pDt(m['updatedAt']),
    );
  }
}
