import 'package:flutter_test/flutter_test.dart';
import 'package:lucky_hand_cricket/data/commentary_catalog.dart';
import 'package:lucky_hand_cricket/data/players_catalog.dart';
import 'package:lucky_hand_cricket/models/commentary_models.dart';
import 'package:lucky_hand_cricket/models/match_models.dart';
import 'package:lucky_hand_cricket/models/tournament_models.dart';
import 'package:lucky_hand_cricket/services/hand_cricket_engine.dart';

void main() {
  group('HandCricketEngine', () {
    test('completes full 2-innings match cleanly', () {
      final eng = HandCricketEngine(
        totalOvers: 1,
        totalWickets: 2,
        difficulty: ComputerDifficulty.easy,
        playerName: 'Arun',
      );
      eng.chooseBatOrBowl(playerBats: true);
      int safety = 0;
      while (eng.phase != InningsPhase.completed && safety < 40) {
        eng.playBall(4);
        safety++;
      }
      expect(eng.phase, InningsPhase.completed);
      expect(['won', 'lost', 'tied'], contains(eng.result));
      expect(eng.playerBallsFaced, greaterThan(0));
    });

    test('formats overs accurately', () {
      expect(HandCricketEngine.formatOvers(0), '0.0');
      expect(HandCricketEngine.formatOvers(5), '0.5');
      expect(HandCricketEngine.formatOvers(6), '1.0');
      expect(HandCricketEngine.formatOvers(14), '2.2');
    });
  });

  group('BCC Squad Validation', () {
    const rules = BccSquadRules(
      wicketKeepers: 2,
      batsmen: 8,
      allRounders: 1,
      bowlers: 3,
    );

    test('rejects incomplete squad with exact missing role message', () {
      final selected = [
        ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.wicketKeeper).take(2),
        ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.batsman).take(8),
        ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.allRounder).take(1),
      ];
      final res = rules.validate(selected);
      expect(res.isValid, isFalse);
      expect(res.headline, contains('incomplete'));
      expect(res.message, contains('3 Bowlers'));
    });

    test('accepts valid 14-player squad', () {
      final selected = [
        ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.wicketKeeper).take(2),
        ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.batsman).take(8),
        ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.allRounder).take(1),
        ...PlayersCatalog.playersByCountryAndRole('IN', PlayerRole.bowler).take(3),
      ];
      final res = rules.validate(selected);
      expect(res.isValid, isTrue);
    });
  });

  group('Multilingual Commentary Catalog', () {
    test('provides 6 languages with 7 voices each including Tamil names', () {
      for (final lang in CommentaryLanguage.values) {
        final voices = CommentaryCatalog.forLanguage(lang);
        expect(voices.length, 7);
        final defaults = CommentaryCatalog.defaultIdsForLanguage(lang);
        expect(defaults.length, 3);
      }
      final tamilNames =
          CommentaryCatalog.forLanguage(CommentaryLanguage.tamil).map((c) => c.name).toList();
      expect(tamilNames, containsAll(['Badri', 'Krishnan', 'Aravind', 'Muthu', 'Fathima', 'Priya', 'Ananya']));
    });

    test('generates live swap announcement in Tamil and English', () {
      final en = CommentaryCatalog.swapAnnouncement(
        language: CommentaryLanguage.english,
        outgoingName: 'Badri',
        incomingName: 'Krishnan',
      );
      expect(en, contains('Badri is stepping away'));
      expect(en, contains('Krishnan is joining us'));

      final ta = CommentaryCatalog.swapAnnouncement(
        language: CommentaryLanguage.tamil,
        outgoingName: 'Badri',
        incomingName: 'Krishnan',
      );
      expect(ta, contains('Badri'));
      expect(ta, contains('Krishnan'));
    });
  });
}
