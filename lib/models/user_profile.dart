class AvatarPreset {
  final String id;
  final String label;
  final String emoji;
  final int colorHex;

  const AvatarPreset({
    required this.id,
    required this.label,
    required this.emoji,
    required this.colorHex,
  });

  static const List<AvatarPreset> all = [
    AvatarPreset(id: 'bat_gold', label: 'Champion Batter', emoji: '🏏', colorHex: 0xFF138A57),
    AvatarPreset(id: 'ball_fire', label: 'Express Bowler', emoji: '🔥', colorHex: 0xFFB71C1C),
    AvatarPreset(id: 'trophy', label: 'Trophy Captain', emoji: '🏆', colorHex: 0xFF8D6E00),
    AvatarPreset(id: 'keeper', label: 'Safe Hands', emoji: '🧤', colorHex: 0xFF1565C0),
    AvatarPreset(id: 'star', label: 'All-Rounder Star', emoji: '⭐', colorHex: 0xFF4A148C),
    AvatarPreset(id: 'crown', label: 'Cricket Royalty', emoji: '👑', colorHex: 0xFF00695C),
    AvatarPreset(id: 'lion', label: 'Roaring Lion', emoji: '🦁', colorHex: 0xFFD84315),
    AvatarPreset(id: 'eagle', label: 'Sharp Eagle', emoji: '🦅', colorHex: 0xFF283593),
  ];

  static AvatarPreset byId(String id) {
    return all.firstWhere((e) => e.id == id, orElse: () => all.first);
  }
}

class UserProfile {
  final String uid;
  final String displayName;
  final String avatarId;
  final String role;
  final bool isOnline;
  final int matchesPlayed;
  final int matchesWon;
  final int matchesLost;
  final int runsScored;
  final int fours;
  final int sixes;
  final int fifties;
  final int hundreds;
  final int wickets;
  final int highestScore;
  final Map<String, int> earnedBadges;
  final DateTime lastUsernameChangedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserProfile({
    required this.uid,
    required this.displayName,
    this.avatarId = 'bat_gold',
    this.role = 'user',
    this.isOnline = true,
    this.matchesPlayed = 0,
    this.matchesWon = 0,
    this.matchesLost = 0,
    this.runsScored = 0,
    this.fours = 0,
    this.sixes = 0,
    this.fifties = 0,
    this.hundreds = 0,
    this.wickets = 0,
    this.highestScore = 0,
    this.earnedBadges = const {},
    required this.lastUsernameChangedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Backend-enforced 24-hour waiting period before next display name edit.
  Duration get usernameChangeCooldownRemaining {
    final nextAllowed = lastUsernameChangedAt.add(const Duration(hours: 24));
    final diff = nextAllowed.difference(DateTime.now().toUtc());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool get canChangeUsername => usernameChangeCooldownRemaining == Duration.zero;

  double get winPercentage =>
      matchesPlayed == 0 ? 0 : (matchesWon / matchesPlayed) * 100.0;

  double get battingAverage =>
      matchesPlayed == 0 ? 0 : runsScored / matchesPlayed;

  UserProfile copyWith({
    String? displayName,
    String? avatarId,
    bool? isOnline,
    int? matchesPlayed,
    int? matchesWon,
    int? matchesLost,
    int? runsScored,
    int? fours,
    int? sixes,
    int? fifties,
    int? hundreds,
    int? wickets,
    int? highestScore,
    Map<String, int>? earnedBadges,
    DateTime? lastUsernameChangedAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      avatarId: avatarId ?? this.avatarId,
      role: role,
      isOnline: isOnline ?? this.isOnline,
      matchesPlayed: matchesPlayed ?? this.matchesPlayed,
      matchesWon: matchesWon ?? this.matchesWon,
      matchesLost: matchesLost ?? this.matchesLost,
      runsScored: runsScored ?? this.runsScored,
      fours: fours ?? this.fours,
      sixes: sixes ?? this.sixes,
      fifties: fifties ?? this.fifties,
      hundreds: hundreds ?? this.hundreds,
      wickets: wickets ?? this.wickets,
      highestScore: highestScore ?? this.highestScore,
      earnedBadges: earnedBadges ?? this.earnedBadges,
      lastUsernameChangedAt: lastUsernameChangedAt ?? this.lastUsernameChangedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'avatarId': avatarId,
        'role': role,
        'isOnline': isOnline,
        'matchesPlayed': matchesPlayed,
        'matchesWon': matchesWon,
        'matchesLost': matchesLost,
        'runsScored': runsScored,
        'fours': fours,
        'sixes': sixes,
        'fifties': fifties,
        'hundreds': hundreds,
        'wickets': wickets,
        'highestScore': highestScore,
        'earnedBadges': earnedBadges,
        'lastUsernameChangedAt': lastUsernameChangedAt.toUtc(),
        'createdAt': createdAt.toUtc(),
        'updatedAt': updatedAt.toUtc(),
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    DateTime parseDt(dynamic v) {
      if (v is DateTime) return v.toUtc();
      if (v is String) return DateTime.tryParse(v)?.toUtc() ?? DateTime.now().toUtc();
      return DateTime.now().toUtc();
    }

    int parseInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v) ?? 0;
      return 0;
    }

    final rawBadges = map['earnedBadges'];
    final badges = <String, int>{};
    if (rawBadges is Map) {
      rawBadges.forEach((k, v) {
        final cnt = parseInt(v);
        if (cnt > 0) badges[k.toString()] = cnt;
      });
    }

    return UserProfile(
      uid: (map['uid'] ?? '').toString(),
      displayName: (map['displayName'] ?? 'Cricket Player').toString(),
      avatarId: (map['avatarId'] ?? 'bat_gold').toString(),
      role: (map['role'] ?? 'user').toString(),
      isOnline: map['isOnline'] == true,
      matchesPlayed: parseInt(map['matchesPlayed']),
      matchesWon: parseInt(map['matchesWon']),
      matchesLost: parseInt(map['matchesLost']),
      runsScored: parseInt(map['runsScored']),
      fours: parseInt(map['fours']),
      sixes: parseInt(map['sixes']),
      fifties: parseInt(map['fifties']),
      hundreds: parseInt(map['hundreds']),
      wickets: parseInt(map['wickets']),
      highestScore: parseInt(map['highestScore']),
      earnedBadges: badges,
      lastUsernameChangedAt: parseDt(map['lastUsernameChangedAt']),
      createdAt: parseDt(map['createdAt']),
      updatedAt: parseDt(map['updatedAt']),
    );
  }
}

class UserPrivateSettings {
  final String uid;
  final String email;
  final bool isVisuallyImpaired;
  final double textScaleFactor;
  final bool audioFeedbackEnabled;
  final bool vibrationEnabled;
  final bool sfxEnabled;
  final double sfxVolume; // 0.0 - 1.0
  final bool audienceEnabled;
  final double audienceVolume; // 0.0 - 1.0
  final bool commentaryEnabled;
  final String commentaryLanguage; // 'ta','en','hi','te','kn','ml'
  final List<String> selectedCommentators; // up to 3 commentator IDs
  final double commentaryVolume; // 0.0 - 1.0
  final double commentarySpeed; // 0.25 - 1.25
  final String aiCommentaryEndpoint; // Optional custom AI TTS/LLM endpoint
  final bool notificationsEnabled;
  final List<String> blockedUserIds;
  final DateTime updatedAt;

  const UserPrivateSettings({
    required this.uid,
    required this.email,
    this.isVisuallyImpaired = false,
    this.textScaleFactor = 1.0,
    this.audioFeedbackEnabled = true,
    this.vibrationEnabled = true,
    this.sfxEnabled = true,
    this.sfxVolume = 0.85,
    this.audienceEnabled = true,
    this.audienceVolume = 0.45,
    this.commentaryEnabled = true,
    this.commentaryLanguage = 'ta',
    this.selectedCommentators = const ['ta_badri', 'ta_fathima', 'ta_krishnan'],
    this.commentaryVolume = 0.9,
    this.commentarySpeed = 0.50,
    this.aiCommentaryEndpoint = '',
    this.notificationsEnabled = true,
    this.blockedUserIds = const [],
    required this.updatedAt,
  });

  UserPrivateSettings copyWith({
    bool? isVisuallyImpaired,
    double? textScaleFactor,
    bool? audioFeedbackEnabled,
    bool? vibrationEnabled,
    bool? sfxEnabled,
    double? sfxVolume,
    bool? audienceEnabled,
    double? audienceVolume,
    bool? commentaryEnabled,
    String? commentaryLanguage,
    List<String>? selectedCommentators,
    double? commentaryVolume,
    double? commentarySpeed,
    String? aiCommentaryEndpoint,
    bool? notificationsEnabled,
    List<String>? blockedUserIds,
    DateTime? updatedAt,
  }) {
    return UserPrivateSettings(
      uid: uid,
      email: email,
      isVisuallyImpaired: isVisuallyImpaired ?? this.isVisuallyImpaired,
      textScaleFactor: textScaleFactor ?? this.textScaleFactor,
      audioFeedbackEnabled: audioFeedbackEnabled ?? this.audioFeedbackEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
      sfxVolume: sfxVolume ?? this.sfxVolume,
      audienceEnabled: audienceEnabled ?? this.audienceEnabled,
      audienceVolume: audienceVolume ?? this.audienceVolume,
      commentaryEnabled: commentaryEnabled ?? this.commentaryEnabled,
      commentaryLanguage: commentaryLanguage ?? this.commentaryLanguage,
      selectedCommentators: selectedCommentators ?? this.selectedCommentators,
      commentaryVolume: commentaryVolume ?? this.commentaryVolume,
      commentarySpeed: commentarySpeed ?? this.commentarySpeed,
      aiCommentaryEndpoint: aiCommentaryEndpoint ?? this.aiCommentaryEndpoint,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      blockedUserIds: blockedUserIds ?? this.blockedUserIds,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'email': email,
        'isVisuallyImpaired': isVisuallyImpaired,
        'textScaleFactor': textScaleFactor,
        'audioFeedbackEnabled': audioFeedbackEnabled,
        'vibrationEnabled': vibrationEnabled,
        'sfxEnabled': sfxEnabled,
        'sfxVolume': sfxVolume,
        'audienceEnabled': audienceEnabled,
        'audienceVolume': audienceVolume,
        'commentaryEnabled': commentaryEnabled,
        'commentaryLanguage': commentaryLanguage,
        'selectedCommentators': selectedCommentators.take(3).toList(),
        'commentaryVolume': commentaryVolume,
        'commentarySpeed': commentarySpeed,
        'aiCommentaryEndpoint': aiCommentaryEndpoint,
        'notificationsEnabled': notificationsEnabled,
        'blockedUserIds': blockedUserIds.take(100).toList(),
        'updatedAt': updatedAt.toUtc(),
      };

  factory UserPrivateSettings.fromMap(Map<String, dynamic> map) {
    DateTime parseDt(dynamic v) {
      if (v is DateTime) return v.toUtc();
      if (v is String) return DateTime.tryParse(v)?.toUtc() ?? DateTime.now().toUtc();
      return DateTime.now().toUtc();
    }

    double parseDouble(dynamic v, double fallback) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? fallback;
      return fallback;
    }

    List<String> parseList(dynamic v) {
      if (v is List) return v.map((e) => e.toString()).toList();
      return const [];
    }

    final lang = (map['commentaryLanguage'] ?? 'ta').toString();
    final comms = parseList(map['selectedCommentators']);
    return UserPrivateSettings(
      uid: (map['uid'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      isVisuallyImpaired: map['isVisuallyImpaired'] == true,
      textScaleFactor: parseDouble(map['textScaleFactor'], 1.0).clamp(0.8, 1.8),
      audioFeedbackEnabled: map['audioFeedbackEnabled'] != false,
      vibrationEnabled: map['vibrationEnabled'] != false,
      sfxEnabled: map['sfxEnabled'] != false,
      sfxVolume: parseDouble(map['sfxVolume'], 0.85).clamp(0.0, 1.0),
      audienceEnabled: map['audienceEnabled'] != false,
      audienceVolume: parseDouble(map['audienceVolume'], 0.45).clamp(0.0, 1.0),
      commentaryEnabled: map['commentaryEnabled'] != false,
      commentaryLanguage: lang,
      selectedCommentators: comms.isEmpty
          ? const ['ta_badri', 'ta_fathima', 'ta_krishnan']
          : comms.take(3).toList(),
      commentaryVolume: parseDouble(map['commentaryVolume'], 0.9).clamp(0.0, 1.0),
      commentarySpeed: parseDouble(map['commentarySpeed'], 0.50).clamp(0.25, 1.25),
      aiCommentaryEndpoint: (map['aiCommentaryEndpoint'] ?? '').toString(),
      notificationsEnabled: map['notificationsEnabled'] != false,
      blockedUserIds: parseList(map['blockedUserIds']).take(100).toList(),
      updatedAt: parseDt(map['updatedAt']),
    );
  }
}
