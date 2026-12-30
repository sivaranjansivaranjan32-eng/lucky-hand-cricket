enum GameMode { computer, oneVOne, teamVTeam, bccTournament }

extension GameModeX on GameMode {
  String get key {
    switch (this) {
      case GameMode.computer:
        return 'computer';
      case GameMode.oneVOne:
        return 'one_v_one';
      case GameMode.teamVTeam:
        return 'team_v_team';
      case GameMode.bccTournament:
        return 'bcc_tournament';
    }
  }

  String get displayName {
    switch (this) {
      case GameMode.computer:
        return 'Play with Computer';
      case GameMode.oneVOne:
        return 'One vs One';
      case GameMode.teamVTeam:
        return 'Team vs Team';
      case GameMode.bccTournament:
        return 'BCC Tournament';
    }
  }

  bool get supportsOnlineChat => this != GameMode.computer;
  bool get supportsCommentary => this != GameMode.computer;

  static GameMode fromKey(String key) {
    switch (key) {
      case 'one_v_one':
        return GameMode.oneVOne;
      case 'team_v_team':
        return GameMode.teamVTeam;
      case 'bcc_tournament':
        return GameMode.bccTournament;
      default:
        return GameMode.computer;
    }
  }
}

enum ComputerDifficulty { easy, medium, hard }

extension ComputerDifficultyX on ComputerDifficulty {
  String get label {
    switch (this) {
      case ComputerDifficulty.easy:
        return 'Easy';
      case ComputerDifficulty.medium:
        return 'Medium';
      case ComputerDifficulty.hard:
        return 'Hard';
    }
  }

  String get description {
    switch (this) {
      case ComputerDifficulty.easy:
        return 'Friendly AI with balanced random picks';
      case ComputerDifficulty.medium:
        return 'Smart AI that watches your recent patterns';
      case ComputerDifficulty.hard:
        return 'Pro AI using frequency & momentum analysis';
    }
  }
}

class OnlineMatch {
  final String matchId;
  final String mode;
  final String status; // waiting, toss, innings1, innings2, completed, abandoned
  final String inviteCode;
  final bool isPublic;
  final String hostUid;
  final String hostName;
  final String guestUid;
  final String guestName;
  final int totalOvers;
  final int totalWickets;
  final String tossWinnerUid;
  final String tossChoice;
  final String currentBattingUid;
  final int currentInnings;
  final int innings1Runs;
  final int innings1Wickets;
  final int innings1Balls;
  final int innings2Runs;
  final int innings2Wickets;
  final int innings2Balls;
  final int targetRuns;
  final int hostMove;
  final int guestMove;
  final int roundNumber;
  final String lastBallEvent;
  final String winnerUid;
  final String winnerName;
  final List<String> participantIds;
  final String teamAId;
  final String teamBId;
  final String tournamentId;
  final List<String> statsRecordedByUids;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? updateTime; // Firestore precondition token

  const OnlineMatch({
    required this.matchId,
    required this.mode,
    required this.status,
    required this.inviteCode,
    this.isPublic = true,
    required this.hostUid,
    required this.hostName,
    required this.guestUid,
    required this.guestName,
    required this.totalOvers,
    required this.totalWickets,
    this.tossWinnerUid = '',
    this.tossChoice = '',
    this.currentBattingUid = '',
    this.currentInnings = 1,
    this.innings1Runs = 0,
    this.innings1Wickets = 0,
    this.innings1Balls = 0,
    this.innings2Runs = 0,
    this.innings2Wickets = 0,
    this.innings2Balls = 0,
    this.targetRuns = 0,
    this.hostMove = 0,
    this.guestMove = 0,
    this.roundNumber = 0,
    this.lastBallEvent = '',
    this.winnerUid = '',
    this.winnerName = '',
    this.participantIds = const [],
    this.teamAId = '',
    this.teamBId = '',
    this.tournamentId = '',
    this.statsRecordedByUids = const [],
    required this.createdAt,
    required this.updatedAt,
    this.updateTime,
  });

  int get totalBalls => totalOvers * 6;
  int get currentRuns => currentInnings == 1 ? innings1Runs : innings2Runs;
  int get currentWickets => currentInnings == 1 ? innings1Wickets : innings2Wickets;
  int get currentBalls => currentInnings == 1 ? innings1Balls : innings2Balls;

  String formatOvers(int balls) => '${balls ~/ 6}.${balls % 6}';

  Map<String, dynamic> toMap() => {
        'matchId': matchId,
        'mode': mode,
        'status': status,
        'inviteCode': inviteCode,
        'isPublic': isPublic,
        'hostUid': hostUid,
        'hostName': hostName,
        'guestUid': guestUid,
        'guestName': guestName,
        'totalOvers': totalOvers,
        'totalWickets': totalWickets,
        'tossWinnerUid': tossWinnerUid,
        'tossChoice': tossChoice,
        'currentBattingUid': currentBattingUid,
        'currentInnings': currentInnings,
        'innings1Runs': innings1Runs,
        'innings1Wickets': innings1Wickets,
        'innings1Balls': innings1Balls,
        'innings2Runs': innings2Runs,
        'innings2Wickets': innings2Wickets,
        'innings2Balls': innings2Balls,
        'targetRuns': targetRuns,
        'hostMove': hostMove,
        'guestMove': guestMove,
        'roundNumber': roundNumber,
        'lastBallEvent': lastBallEvent,
        'winnerUid': winnerUid,
        'winnerName': winnerName,
        'participantIds': participantIds,
        'teamAId': teamAId,
        'teamBId': teamBId,
        'tournamentId': tournamentId,
        'statsRecordedByUids': statsRecordedByUids,
        'createdAt': createdAt.toUtc(),
        'updatedAt': updatedAt.toUtc(),
      };

  factory OnlineMatch.fromMap(Map<String, dynamic> m, {String? updateTime}) {
    int pInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
    DateTime pDt(dynamic v) => v is DateTime ? v.toUtc() : (DateTime.tryParse('$v')?.toUtc() ?? DateTime.now().toUtc());
    List<String> pList(dynamic v) => v is List ? v.map((e) => e.toString()).toList() : const [];

    return OnlineMatch(
      matchId: '${m['matchId'] ?? ''}',
      mode: '${m['mode'] ?? 'one_v_one'}',
      status: '${m['status'] ?? 'waiting'}',
      inviteCode: '${m['inviteCode'] ?? ''}',
      isPublic: m['isPublic'] == true,
      hostUid: '${m['hostUid'] ?? ''}',
      hostName: '${m['hostName'] ?? 'Host'}',
      guestUid: '${m['guestUid'] ?? ''}',
      guestName: '${m['guestName'] ?? ''}',
      totalOvers: pInt(m['totalOvers']).clamp(1, 50),
      totalWickets: pInt(m['totalWickets']).clamp(1, 10),
      tossWinnerUid: '${m['tossWinnerUid'] ?? ''}',
      tossChoice: '${m['tossChoice'] ?? ''}',
      currentBattingUid: '${m['currentBattingUid'] ?? ''}',
      currentInnings: pInt(m['currentInnings']) == 2 ? 2 : 1,
      innings1Runs: pInt(m['innings1Runs']),
      innings1Wickets: pInt(m['innings1Wickets']),
      innings1Balls: pInt(m['innings1Balls']),
      innings2Runs: pInt(m['innings2Runs']),
      innings2Wickets: pInt(m['innings2Wickets']),
      innings2Balls: pInt(m['innings2Balls']),
      targetRuns: pInt(m['targetRuns']),
      hostMove: pInt(m['hostMove']),
      guestMove: pInt(m['guestMove']),
      roundNumber: pInt(m['roundNumber']),
      lastBallEvent: '${m['lastBallEvent'] ?? ''}',
      winnerUid: '${m['winnerUid'] ?? ''}',
      winnerName: '${m['winnerName'] ?? ''}',
      participantIds: pList(m['participantIds']),
      teamAId: '${m['teamAId'] ?? ''}',
      teamBId: '${m['teamBId'] ?? ''}',
      tournamentId: '${m['tournamentId'] ?? ''}',
      statsRecordedByUids: pList(m['statsRecordedByUids']),
      createdAt: pDt(m['createdAt']),
      updatedAt: pDt(m['updatedAt']),
      updateTime: updateTime,
    );
  }
}

class ChatMessage {
  final String messageId;
  final String senderUid;
  final String senderName;
  final String text;
  final bool isSystem;
  final DateTime createdAt;

  const ChatMessage({
    required this.messageId,
    required this.senderUid,
    required this.senderName,
    required this.text,
    this.isSystem = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'messageId': messageId,
        'senderUid': senderUid,
        'senderName': senderName,
        'text': text,
        'isSystem': isSystem,
        'createdAt': createdAt.toUtc(),
      };

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
        messageId: '${m['messageId'] ?? ''}',
        senderUid: '${m['senderUid'] ?? ''}',
        senderName: '${m['senderName'] ?? 'Player'}',
        text: '${m['text'] ?? ''}',
        isSystem: m['isSystem'] == true,
        createdAt: m['createdAt'] is DateTime
            ? (m['createdAt'] as DateTime).toUtc()
            : (DateTime.tryParse('${m['createdAt']}')?.toUtc() ?? DateTime.now().toUtc()),
      );
}

class MatchHistoryRecord {
  final String recordId;
  final String ownerUid;
  final String matchId;
  final String mode;
  final String opponentName;
  final String result; // won, lost, tied
  final int runsScored;
  final int fours;
  final int sixes;
  final int wicketsTaken;
  final int ballsFaced;
  final int opponentScore;
  final String oversPlayed;
  final String tournamentName;
  final DateTime playedAt;

  const MatchHistoryRecord({
    required this.recordId,
    required this.ownerUid,
    required this.matchId,
    required this.mode,
    required this.opponentName,
    required this.result,
    required this.runsScored,
    required this.fours,
    required this.sixes,
    required this.wicketsTaken,
    required this.ballsFaced,
    required this.opponentScore,
    required this.oversPlayed,
    this.tournamentName = '',
    required this.playedAt,
  });

  Map<String, dynamic> toMap() => {
        'recordId': recordId,
        'ownerUid': ownerUid,
        'matchId': matchId,
        'mode': mode,
        'opponentName': opponentName,
        'result': result,
        'runsScored': runsScored,
        'fours': fours,
        'sixes': sixes,
        'wicketsTaken': wicketsTaken,
        'ballsFaced': ballsFaced,
        'opponentScore': opponentScore,
        'oversPlayed': oversPlayed,
        'tournamentName': tournamentName,
        'playedAt': playedAt.toUtc(),
      };

  factory MatchHistoryRecord.fromMap(Map<String, dynamic> m) {
    int pInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
    return MatchHistoryRecord(
      recordId: '${m['recordId'] ?? ''}',
      ownerUid: '${m['ownerUid'] ?? ''}',
      matchId: '${m['matchId'] ?? ''}',
      mode: '${m['mode'] ?? 'computer'}',
      opponentName: '${m['opponentName'] ?? 'Opponent'}',
      result: '${m['result'] ?? 'lost'}',
      runsScored: pInt(m['runsScored']),
      fours: pInt(m['fours']),
      sixes: pInt(m['sixes']),
      wicketsTaken: pInt(m['wicketsTaken']),
      ballsFaced: pInt(m['ballsFaced']),
      opponentScore: pInt(m['opponentScore']),
      oversPlayed: '${m['oversPlayed'] ?? '0.0'}',
      tournamentName: '${m['tournamentName'] ?? ''}',
      playedAt: m['playedAt'] is DateTime
          ? (m['playedAt'] as DateTime).toUtc()
          : (DateTime.tryParse('${m['playedAt']}')?.toUtc() ?? DateTime.now().toUtc()),
    );
  }
}

class AppNotification {
  final String notificationId;
  final String recipientUid;
  final String senderUid;
  final String senderName;
  final String type; // match_invite, team_invite, tournament_invite, match_start, match_complete, tournament_update, account
  final String title;
  final String body;
  final String targetId;
  final bool isRead;
  final String status; // pending, accepted, declined, info
  final DateTime createdAt;

  const AppNotification({
    required this.notificationId,
    required this.recipientUid,
    required this.senderUid,
    required this.senderName,
    required this.type,
    required this.title,
    required this.body,
    this.targetId = '',
    this.isRead = false,
    this.status = 'info',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'notificationId': notificationId,
        'recipientUid': recipientUid,
        'senderUid': senderUid,
        'senderName': senderName,
        'type': type,
        'title': title,
        'body': body,
        'targetId': targetId,
        'isRead': isRead,
        'status': status,
        'createdAt': createdAt.toUtc(),
      };

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        notificationId: '${m['notificationId'] ?? ''}',
        recipientUid: '${m['recipientUid'] ?? ''}',
        senderUid: '${m['senderUid'] ?? ''}',
        senderName: '${m['senderName'] ?? 'Lucky Hand Cricket'}',
        type: '${m['type'] ?? 'account'}',
        title: '${m['title'] ?? 'Notification'}',
        body: '${m['body'] ?? ''}',
        targetId: '${m['targetId'] ?? ''}',
        isRead: m['isRead'] == true,
        status: '${m['status'] ?? 'info'}',
        createdAt: m['createdAt'] is DateTime
            ? (m['createdAt'] as DateTime).toUtc()
            : (DateTime.tryParse('${m['createdAt']}')?.toUtc() ?? DateTime.now().toUtc()),
      );
}
