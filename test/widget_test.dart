import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucky_hand_cricket/data/commentary_catalog.dart';
import 'package:lucky_hand_cricket/data/players_catalog.dart';
import 'package:lucky_hand_cricket/models/commentary_models.dart';
import 'package:lucky_hand_cricket/models/match_models.dart';
import 'package:lucky_hand_cricket/models/series_models.dart';
import 'package:lucky_hand_cricket/models/tournament_models.dart';
import 'package:lucky_hand_cricket/services/gemini_commentary_service.dart';
import 'package:lucky_hand_cricket/services/hand_cricket_engine.dart';
import 'package:lucky_hand_cricket/services/match_awards.dart';
import 'package:lucky_hand_cricket/services/sound_service.dart';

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

  test('Multilingual Commentary Catalog covers all 6 languages with 7 distinct Gemini voices', () {
    for (final lang in CommentaryLanguage.values) {
      final voices = CommentaryCatalog.forLanguage(lang);
      expect(voices.length, 7);
      expect(voices.any((v) => v.gender == CommentaryGender.male), isTrue);
      expect(voices.any((v) => v.gender == CommentaryGender.female), isTrue);
      final geminiNames = voices.map((v) => v.geminiVoiceName).toSet();
      expect(geminiNames.length, equals(7), reason: '${lang.englishName} should map 7 distinct Gemini voices');
      for (final v in voices) {
        expect(v.geminiVoiceName.isNotEmpty, isTrue);
        expect(v.personaPrompt.isNotEmpty, isTrue);
      }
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

  test('Realistic bat-and-ball & stadium crowd classifier differentiates every event & escalates', () {
    final six = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 6, bowlerPick: 4, runs: 6, isWicket: false,
      isSpecialFive: false, consecutiveBoundaries: 1, isPressure: false,
    );
    expect(six.batSound, equals('shot_six_power'));
    expect(six.crowdSound, equals('crowd_six'));

    final consecSix = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 6, bowlerPick: 2, runs: 6, isWicket: false,
      isSpecialFive: false, consecutiveBoundaries: 2, isPressure: false,
    );
    expect(consecSix.crowdSound, equals('crowd_excited'));
    expect(consecSix.crowdGain, equals(1.0));

    final four = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 4, bowlerPick: 1, runs: 4, isWicket: false,
      isSpecialFive: false, consecutiveBoundaries: 1, isPressure: false,
    );
    expect(four.batSound, equals('shot_four_crisp'));
    expect(four.crowdSound, equals('crowd_four'));

    final specialFive = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 0, bowlerPick: 6, runs: 5, isWicket: false,
      isSpecialFive: true, consecutiveBoundaries: 0, isPressure: false,
    );
    expect(specialFive.batSound, equals('shot_special_five'));

    final defense = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 0, bowlerPick: 2, runs: 0, isWicket: false,
      isSpecialFive: false, consecutiveBoundaries: 0, isPressure: false,
    );
    expect(defense.batSound, equals('shot_defense'));

    final missed = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 0, bowlerPick: 4, runs: 0, isWicket: false,
      isSpecialFive: false, consecutiveBoundaries: 0, isPressure: false,
    );
    expect(missed.batSound, equals('shot_missed'));
    expect(missed.crowdSound, equals('crowd_appeal'));

    final edge = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 1, bowlerPick: 6, runs: 1, isWicket: false,
      isSpecialFive: false, consecutiveBoundaries: 0, isPressure: false,
    );
    expect(edge.batSound, equals('shot_edge'));

    final weak = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 1, bowlerPick: 2, runs: 1, isWicket: false,
      isSpecialFive: false, consecutiveBoundaries: 0, isPressure: false,
    );
    expect(weak.batSound, equals('shot_weak_mistimed'));

    final clean = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 3, bowlerPick: 1, runs: 3, isWicket: false,
      isSpecialFive: false, consecutiveBoundaries: 0, isPressure: false,
    );
    expect(clean.batSound, equals('shot_clean_hit'));

    final stumps = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 4, bowlerPick: 4, runs: 0, isWicket: true,
      isSpecialFive: false, consecutiveBoundaries: 0, isPressure: false, wicketSeed: 2,
    );
    expect(stumps.batSound, equals('wicket_stumps'));
    expect(stumps.crowdSound, equals('crowd_wicket'));

    final catchOut = DeviceMediaService.classifyDeliveryAudio(
      batterPick: 4, bowlerPick: 4, runs: 0, isWicket: true,
      isSpecialFive: false, consecutiveBoundaries: 0, isPressure: false, wicketSeed: 3,
    );
    expect(catchOut.batSound, equals('catch_taken'));
    expect(catchOut.crowdSound, equals('crowd_wicket'));
  });

  test('GeminiCommentaryService.wrapPcmAsWav builds valid 44-byte RIFF/WAVE header', () {
    final pcm = Uint8List.fromList(List.filled(100, 0));
    final wav = GeminiCommentaryService.wrapPcmAsWav(pcm, sampleRate: 24000, channels: 1);
    expect(wav.length, equals(144));
    expect(String.fromCharCodes(wav.sublist(0, 4)), equals('RIFF'));
    expect(String.fromCharCodes(wav.sublist(8, 12)), equals('WAVE'));
    expect(String.fromCharCodes(wav.sublist(12, 16)), equals('fmt '));
    expect(String.fromCharCodes(wav.sublist(36, 40)), equals('data'));
    final bd = ByteData.sublistView(wav);
    expect(bd.getUint32(4, Endian.little), equals(36 + 100));
    expect(bd.getUint32(24, Endian.little), equals(24000));
    expect(bd.getUint16(34, Endian.little), equals(16));
    expect(bd.getUint32(40, Endian.little), equals(100));
  });

  test('MatchCommentaryContext detects seasonal occasions and pressure RRR', () {
    expect(MatchCommentaryContext.detectOccasion(DateTime(2026, 12, 31)), contains('New Year'));
    expect(MatchCommentaryContext.detectOccasion(DateTime(2027, 1, 1)), contains('New Year'));
    expect(MatchCommentaryContext.detectOccasion(DateTime(2027, 1, 15)), contains('Pongal'));
    expect(MatchCommentaryContext.detectOccasion(DateTime(2027, 8, 15)), contains('Independence'));

    const ctx = MatchCommentaryContext(
      eventKey: 'k1',
      event: CommentaryEventType.six,
      batsman: 'Arun',
      score: 36,
      wickets: 2,
      totalWickets: 3,
      innings: 2,
      target: 42,
      runsNeeded: 6,
      ballsRemaining: 1,
    );
    expect(ctx.isFinalOver, isTrue);
    expect(ctx.isLastBall, isTrue);
    expect(ctx.isPressureSituation, isTrue);
    expect(ctx.requiredRunRate, equals(36.0));
  });

  test('Fair Heads & Tails coin toss yields both wins and losses and advances phase properly', () {
    int wins = 0;
    int losses = 0;
    for (int i = 0; i < 60; i++) {
      final eng = HandCricketEngine(playerName: 'Arun');
      final res = eng.performCoinToss(i.isEven ? CoinSide.heads : CoinSide.tails);
      expect(res.playerWon, equals(res.actualSide == eng.coinCalled));
      if (res.playerWon) {
        wins++;
        expect(eng.phase, equals(InningsPhase.tossChoice));
      } else {
        losses++;
        expect(eng.phase, equals(InningsPhase.innings1));
      }
    }
    expect(wins > 0, isTrue);
    expect(losses > 0, isTrue);
  });

  test('SavedSquad and CricketSeries serialize cleanly and compute series winner', () {
    final sq = SavedSquad(
      id: 'sq1',
      name: 'India Blues',
      countryCode: 'IN',
      countryName: 'India',
      playerIds: const ['p1', 'p2', 'p3', 'p4', 'p5'],
      captainId: 'p1',
      viceCaptainId: 'p2',
      updatedAt: DateTime.utc(2026, 12, 31),
    );
    final sq2 = SavedSquad.fromMap(sq.toMap());
    expect(sq2.name, equals('India Blues'));
    expect(sq2.captainId, equals('p1'));
    expect(sq2.playerIds.length, equals(5));

    final ser = CricketSeries(
      id: 'ser1',
      name: 'BCCI Winter Series',
      format: 'T20 Series',
      userTeamName: 'India Blues',
      opponentTeamName: 'Australia XI',
      opponentFlag: '🇦🇺',
      totalMatches: 3,
      oversPerMatch: 2,
      wicketsPerMatch: 3,
      matches: const [
        SeriesMatch(matchNumber: 1, userRuns: 28, opponentRuns: 20, userWicketsTaken: 2, winner: 'user', status: 'completed'),
        SeriesMatch(matchNumber: 2, userRuns: 18, opponentRuns: 25, userWicketsTaken: 1, winner: 'opponent', status: 'completed'),
        SeriesMatch(matchNumber: 3, userRuns: 34, opponentRuns: 29, userWicketsTaken: 3, userSixes: 4, winner: 'user', status: 'completed'),
      ],
      createdAt: DateTime.utc(2026, 12, 31),
    );
    final ser2 = CricketSeries.fromMap(ser.toMap());
    expect(ser2.isCompleted, isTrue);
    expect(ser2.userWins, equals(2));
    expect(ser2.opponentWins, equals(1));
    expect(ser2.seriesWinner, equals('India Blues'));
    expect(ser2.playerOfTheSeries, contains('India Blues'));
  });
}
