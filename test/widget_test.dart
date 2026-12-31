import 'package:flutter_test/flutter_test.dart';
import 'package:lucky_hand_cricket/data/commentary_catalog.dart';
import 'package:lucky_hand_cricket/data/players_catalog.dart';
import 'package:lucky_hand_cricket/models/commentary_models.dart';
import 'package:lucky_hand_cricket/models/match_models.dart';
import 'package:lucky_hand_cricket/models/tournament_models.dart';
import 'package:lucky_hand_cricket/services/hand_cricket_engine.dart';
import 'package:lucky_hand_cricket/services/match_awards.dart';

void main() {
  test('Reference selectable numbers are strictly 0, 1, 2, 3, 4, 6 (no 5)', () {
    expect(HandCricketRules.selectableNumbers, equals([0, 1, 2, 3, 4, 6]));
    expect(HandCricketRules.isValidPick(5), isFalse);
    expect(HandCricketRules.isValidPick(0), isTrue);
    expect(HandCricketRules.isValidPick(6), isTrue);
  });

  test('Bowler 6 vs Batsman 0 awards exactly 5 bonus runs', () {
    final res = HandCricketRules.resolveBall(batterPick: 0, bowlerPick: 6);
    expect(res.isWicket, isFalse);
    expect(res.isSpecialFive, isTrue);
    expect(res.runs, equals(5));
  });

  test('Batsman 0 vs Bowler 1..4 is a dot ball (0 runs)', () {
    for (final bowler in [1, 2, 3, 4]) {
      final res = HandCricketRules.resolveBall(batterPick: 0, bowlerPick: bowler);
      expect(res.isWicket, isFalse);
      expect(res.runs, equals(0));
    }
  });

  test('Matching numbers always result in OUT', () {
    for (final n in HandCricketRules.selectableNumbers) {
      final res = HandCricketRules.resolveBall(batterPick: n, bowlerPick: n);
      expect(res.isWicket, isTrue);
      expect(res.runs, equals(0));
    }
  });

  test('HandCricketEngine completes full 2-innings match cleanly with 0-6 rules', () {
    final engine = HandCricketEngine(
      totalOvers: 1,
      totalWickets: 2,
      difficulty: ComputerDifficulty.easy,
      playerName: 'Arun',
    );
    engine.chooseBatOrBowl(playerBats: true);
    int safety = 0;
    const picks = [0, 1, 2, 3, 4, 6];
    while (engine.phase != InningsPhase.completed && safety < 40) {
      engine.playBall(picks[safety % picks.length]);
      safety++;
    }
    expect(engine.phase, InningsPhase.completed);
    expect(['won', 'lost', 'tied'].contains(engine.result), isTrue);
  });

  test('HandCricketEngine formats overs accurately', () {
    expect(HandCricketEngine.formatOvers(0), '0.0');
    expect(HandCricketEngine.formatOvers(5), '0.5');
    expect(HandCricketEngine.formatOvers(6), '1.0');
    expect(HandCricketEngine.formatOvers(14), '2.2');
  });

  test('Player of the Match rewards 5-wicket haul over pure run-scoring', () {
    final players = [
      const PlayerMatchStats(uid: 'a', name: 'Player A', runs: 50, ballsFaced: 30, fours: 4, sixes: 2, isWinner: false),
      const PlayerMatchStats(uid: 'b', name: 'Player B', runs: 60, ballsFaced: 35, fours: 5, sixes: 2, isWinner: false),
      const PlayerMatchStats(uid: 'c', name: 'Player C', wickets: 5, ballsBowled: 18, runsConceded: 16, isWinner: true),
      const PlayerMatchStats(uid: 'd', name: 'Player D', wickets: 3, ballsBowled: 18, runsConceded: 22, isWinner: true),
      const PlayerMatchStats(uid: 'e', name: 'Player E', runs: 8, ballsFaced: 10, isWinner: false),
    ];
    final potm = MatchAwardsEngine.selectPlayerOfTheMatch(players);
    expect(potm, isNotNull);
    expect(potm!.player.name, equals('Player C'));

    final badges = MatchAwardsEngine.computeBadges(players, isTournamentFinal: true);
    expect(badges['c'], contains(RewardBadge.playerOfMatch));
    expect(badges['c'], contains(RewardBadge.bestBowler));
    expect(badges['c'], contains(RewardBadge.mostWickets));
    expect(badges['c'], contains(RewardBadge.tournamentChampion));
    expect(badges['b'], contains(RewardBadge.bestBatter));
  });

  test('BCC Squad Validation rejects incomplete squad with exact missing role message', () {
    const rules = BccSquadRules(wicketKeepers: 2, batsmen: 8, allRounders: 1, bowlers: 3);
    final selected = [
      ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.wicketKeeper).take(2),
      ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.batsman).take(8),
      ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.allRounder).take(1),
    ];
    final validation = rules.validate(selected);
    expect(validation.isValid, isFalse);
    expect(validation.message, contains('3 Bowlers'));
  });

  test('BCC Squad Validation accepts valid 14-player squad', () {
    const rules = BccSquadRules(wicketKeepers: 2, batsmen: 8, allRounders: 1, bowlers: 3);
    final selected = [
      ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.wicketKeeper).take(2),
      ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.batsman).take(8),
      ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.allRounder).take(1),
      ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.bowler).take(3),
    ];
    final validation = rules.validate(selected);
    expect(validation.isValid, isTrue);
    expect(selected.length, 14);
  });

  test('Multilingual Commentary Catalog covers all 6 languages with 7 voices, dotBall, and fiveRuns', () {
    for (final lang in CommentaryLanguage.values) {
      final voices = CommentaryCatalog.forLanguage(lang);
      expect(voices.length, 7);
      expect(voices.any((v) => v.gender == CommentaryGender.male), isTrue);
      expect(voices.any((v) => v.gender == CommentaryGender.female), isTrue);
      final dotLines = CommentaryCatalog.linesFor(
        language: lang,
        event: CommentaryEventType.dotBall,
        batsman: 'Arun',
        score: 10,
        wickets: 0,
      );
      final fiveLines = CommentaryCatalog.linesFor(
        language: lang,
        event: CommentaryEventType.fiveRuns,
        batsman: 'Arun',
        score: 15,
        wickets: 0,
      );
      expect(dotLines.isNotEmpty, isTrue);
      expect(fiveLines.isNotEmpty, isTrue);
    }
    final taNames = CommentaryCatalog.forLanguage(CommentaryLanguage.tamil).map((v) => v.name).toList();
    expect(taNames, containsAll(['Badri', 'Krishnan', 'Aravind', 'Muthu', 'Fathima', 'Priya', 'Ananya']));
  });

  test('OnlineMatch defaults unsubmitted moves to -1 so 0 is a valid submitted move', () {
    final now = DateTime.now().toUtc();
    final m = OnlineMatch.fromMap({
      'matchId': 'm1',
      'mode': 'one_v_one',
      'status': 'innings1',
      'inviteCode': 'AB12CD34',
      'hostUid': 'h',
      'hostName': 'Sasi Yukesh',
      'guestUid': 'g',
      'guestName': 'Arun',
      'totalOvers': 5,
      'totalWickets': 2,
      'createdAt': now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
    });
    expect(m.hostMove, equals(-1));
    expect(m.guestMove, equals(-1));
    expect(m.statusLabel, equals('1st Innings Live'));
  });
}
