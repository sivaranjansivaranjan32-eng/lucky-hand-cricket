import '../models/tournament_models.dart';

/// Editable sample cricket player catalog for BCC Tournament squad selection.
/// All bundled records are explicitly marked `isVerifiedRealPlayer: false`
/// so users clearly distinguish sample database entries from verified live API data.
class PlayersCatalog {
  PlayersCatalog._();

  static const List<CricketCountry> countries = [
    CricketCountry(code: 'IN', name: 'India', flagEmoji: '🇮🇳'),
    CricketCountry(code: 'AU', name: 'Australia', flagEmoji: '🇦🇺'),
    CricketCountry(code: 'GB', name: 'England', flagEmoji: '🏴'),
    CricketCountry(code: 'ZA', name: 'South Africa', flagEmoji: '🇿🇦'),
    CricketCountry(code: 'NZ', name: 'New Zealand', flagEmoji: '🇳🇿'),
    CricketCountry(code: 'PK', name: 'Pakistan', flagEmoji: '🇵🇰'),
    CricketCountry(code: 'LK', name: 'Sri Lanka', flagEmoji: '🇱🇰'),
    CricketCountry(code: 'WI', name: 'West Indies', flagEmoji: '🏝️'),
    CricketCountry(code: 'BD', name: 'Bangladesh', flagEmoji: '🇧🇩'),
    CricketCountry(code: 'AF', name: 'Afghanistan', flagEmoji: '🇦🇫'),
  ];

  static final Map<String, List<String>> _sampleNamesByCountry = {
    'IN': [
      // 3 Wicket Keepers
      'R. Karthik (Sample)', 'S. Menon (Sample)', 'D. Patel (Sample)',
      // 10 Batsmen
      'A. Sharma (Sample)', 'V. Nair (Sample)', 'K. Iyer (Sample)', 'P. Verma (Sample)',
      'S. Kulkarni (Sample)', 'M. Tiwari (Sample)', 'H. Gill (Sample)', 'N. Reddy (Sample)',
      'R. Gaikwad (Sample)', 'T. Chatterjee (Sample)',
      // 3 All-Rounders
      'J. Pandya (Sample)', 'R. Ashwin-Jr (Sample)', 'S. Dubey (Sample)',
      // 5 Bowlers
      'J. Rao (Sample)', 'M. Siraj-Jr (Sample)', 'K. Yadav (Sample)', 'A. Singh (Sample)', 'V. Chahar (Sample)',
    ],
    'AU': [
      'A. Carey-S (Sample)', 'J. Inglis-S (Sample)', 'M. Wade-S (Sample)',
      'D. Warner-S (Sample)', 'S. Smith-S (Sample)', 'T. Head-S (Sample)', 'M. Marsh-S (Sample)',
      'M. Labuschagne-S (Sample)', 'C. Green-S (Sample)', 'U. Khawaja-S (Sample)', 'G. Maxwell-S (Sample)',
      'J. Fraser-S (Sample)', 'M. Short-S (Sample)',
      'P. Cummins-S (Sample)', 'M. Stoinis-S (Sample)', 'A. Hardie-S (Sample)',
      'M. Starc-S (Sample)', 'J. Hazlewood-S (Sample)', 'A. Zampa-S (Sample)', 'N. Ellis-S (Sample)', 'S. Abbott-S (Sample)',
    ],
    'GB': [
      'J. Buttler-S (Sample)', 'P. Salt-S (Sample)', 'J. Bairstow-S (Sample)',
      'J. Root-S (Sample)', 'H. Brook-S (Sample)', 'B. Duckett-S (Sample)', 'Z. Crawley-S (Sample)',
      'D. Malan-S (Sample)', 'W. Jacks-S (Sample)', 'O. Pope-S (Sample)', 'J. Roy-S (Sample)',
      'L. Livingstone-S (Sample)', 'B. Foakes-S (Sample)',
      'B. Stokes-S (Sample)', 'S. Curran-S (Sample)', 'M. Ali-S (Sample)',
      'J. Archer-S (Sample)', 'M. Wood-S (Sample)', 'A. Rashid-S (Sample)', 'C. Woakes-S (Sample)', 'R. Topley-S (Sample)',
    ],
    'ZA': [
      'Q. De Kock-S (Sample)', 'H. Klaasen-S (Sample)', 'R. Rickelton-S (Sample)',
      'A. Markram-S (Sample)', 'T. Bavuma-S (Sample)', 'D. Miller-S (Sample)', 'T. Stubbs-S (Sample)',
      'R. Van Dussen-S (Sample)', 'D. Brevis-S (Sample)', 'R. Hendricks-S (Sample)', 'T. Zorzi-S (Sample)',
      'K. Petersen-S (Sample)', 'A. Keegan-S (Sample)',
      'M. Jansen-S (Sample)', 'W. Mulder-S (Sample)', 'A. Phehlukwayo-S (Sample)',
      'K. Rabada-S (Sample)', 'A. Nortje-S (Sample)', 'L. Ngidi-S (Sample)', 'K. Maharaj-S (Sample)', 'T. Shamsi-S (Sample)',
    ],
    'NZ': [
      'D. Conway-S (Sample)', 'T. Latham-S (Sample)', 'T. Seifert-S (Sample)',
      'K. Williamson-S (Sample)', 'R. Ravindra-S (Sample)', 'D. Mitchell-S (Sample)', 'G. Phillips-S (Sample)',
      'M. Chapman-S (Sample)', 'W. Young-S (Sample)', 'F. Allen-S (Sample)', 'H. Nicholls-S (Sample)',
      'M. Bracewell-S (Sample)', 'J. Carter-S (Sample)',
      'M. Santner-S (Sample)', 'J. Neesham-S (Sample)', 'R. O-Donnell-S (Sample)',
      'T. Boult-S (Sample)', 'M. Henry-S (Sample)', 'L. Ferguson-S (Sample)', 'I. Sodhi-S (Sample)', 'T. Southee-S (Sample)',
    ],
    'PK': [
      'M. Rizwan-S (Sample)', 'A. Khan-S (Sample)', 'S. Ahmed-S (Sample)',
      'B. Azam-S (Sample)', 'F. Zaman-S (Sample)', 'S. Ayub-S (Sample)', 'A. Shafique-S (Sample)',
      'S. Shakeel-S (Sample)', 'I. Haq-S (Sample)', 'U. Khan-S (Sample)', 'I. Ahmed-S (Sample)',
      'H. Ali-S (Sample)', 'K. Ghulam-S (Sample)',
      'S. Khan-S (Sample)', 'I. Wasim-S (Sample)', 'A. Jamal-S (Sample)',
      'S. Afridi-S (Sample)', 'N. Shah-S (Sample)', 'H. Rauf-S (Sample)', 'A. Ahmed-S (Sample)', 'M. Amir-S (Sample)',
    ],
    'LK': [
      'K. Mendis-S (Sample)', 'S. Samarawickrama-S (Sample)', 'D. Chandimal-S (Sample)',
      'P. Nissanka-S (Sample)', 'C. Asalanka-S (Sample)', 'K. Perera-S (Sample)', 'A. Fernando-S (Sample)',
      'K. Mishara-S (Sample)', 'N. Madushka-S (Sample)', 'O. Fernando-S (Sample)', 'B. Rajapaksa-S (Sample)',
      'J. Liyanage-S (Sample)', 'A. Mathews-S (Sample)',
      'W. Hasaranga-S (Sample)', 'D. Wellalage-S (Sample)', 'D. Shanaka-S (Sample)',
      'M. Pathirana-S (Sample)', 'M. Theekshana-S (Sample)', 'D. Madushanka-S (Sample)', 'L. Kumara-S (Sample)', 'A. Fernando-P (Sample)',
    ],
    'WI': [
      'N. Pooran-S (Sample)', 'S. Hope-S (Sample)', 'J. Charles-S (Sample)',
      'R. Powell-S (Sample)', 'S. Hetmyer-S (Sample)', 'B. King-S (Sample)', 'E. Lewis-S (Sample)',
      'K. Carty-S (Sample)', 'S. Rutherford-S (Sample)', 'K. Mayers-S (Sample)', 'J. Greaves-S (Sample)',
      'A. Athanaze-S (Sample)', 'T. Chanderpaul-S (Sample)',
      'A. Russell-S (Sample)', 'J. Holder-S (Sample)', 'R. Shepherd-S (Sample)',
      'A. Joseph-S (Sample)', 'G. Motie-S (Sample)', 'A. Hosein-S (Sample)', 'O. McCoy-S (Sample)', 'S. Joseph-S (Sample)',
    ],
    'BD': [
      'L. Das-S (Sample)', 'M. Rahim-S (Sample)', 'N. Hasan-S (Sample)',
      'N. Shanto-S (Sample)', 'T. Hridoy-S (Sample)', 'T. Iqbal-S (Sample)', 'S. Sarkar-S (Sample)',
      'M. Mahmudullah-S (Sample)', 'Z. Hasan-S (Sample)', 'M. Haque-S (Sample)', 'A. Hossain-S (Sample)',
      'P. Hossain-S (Sample)', 'S. Nafees-S (Sample)',
      'S. Al Hasan-S (Sample)', 'M. Miraz-S (Sample)', 'M. Mahedi-S (Sample)',
      'T. Ahmed-S (Sample)', 'M. Rahman-S (Sample)', 'S. Islam-S (Sample)', 'R. Hossain-S (Sample)', 'T. Sakib-S (Sample)',
    ],
    'AF': [
      'R. Gurbaz-S (Sample)', 'I. Alikhil-S (Sample)', 'M. Shahzad-S (Sample)',
      'I. Zadran-S (Sample)', 'R. Shah-S (Sample)', 'H. Shahidi-S (Sample)', 'N. Zadran-S (Sample)',
      'S. Atal-S (Sample)', 'D. Rasooli-S (Sample)', 'H. Zazai-S (Sample)', 'U. Ghani-S (Sample)',
      'A. Malik-S (Sample)', 'Z. Akbar-S (Sample)',
      'M. Nabi-S (Sample)', 'A. Omarzai-S (Sample)', 'G. Naib-S (Sample)',
      'R. Khan-S (Sample)', 'F. Farooqi-S (Sample)', 'N. Ahmad-S (Sample)', 'M. Rahman-A (Sample)', 'N. Ul-Haq-S (Sample)',
    ],
  };

  static final List<CricketPlayer> _allPlayers = _buildCatalog();

  static List<CricketPlayer> _buildCatalog() {
    final result = <CricketPlayer>[];
    for (final country in countries) {
      final names = _sampleNamesByCountry[country.code] ?? const [];
      for (int i = 0; i < names.length; i++) {
        final PlayerRole role;
        final String desc;
        final int rating;
        if (i < 3) {
          role = PlayerRole.wicketKeeper;
          desc = 'Agile glovework & quick finishing batter';
          rating = 84 + (3 - i) * 3;
        } else if (i < 13) {
          role = PlayerRole.batsman;
          desc = i < 6 ? 'Consistent top-order run scorer' : 'Explosive middle-order boundary hitter';
          rating = 80 + ((13 - i) % 12);
        } else if (i < 16) {
          role = PlayerRole.allRounder;
          desc = 'Match-winning dual contributor with bat & ball';
          rating = 85 + (16 - i) * 2;
        } else {
          role = PlayerRole.bowler;
          desc = i.isEven ? 'Strike pace bowler with sharp variations' : 'Control spinner effective in pressure overs';
          rating = 82 + ((21 - i) % 9);
        }

        final era = i % 4 == 0
            ? '90s'
            : (i % 4 == 1 ? '2000s' : (i % 4 == 2 ? '2010s' : '2020s'));

        result.add(CricketPlayer(
          id: '${country.code.toLowerCase()}_${role.shortLabel.toLowerCase()}_$i',
          name: names[i],
          countryCode: country.code,
          countryName: country.name,
          role: role,
          era: era,
          isVerifiedRealPlayer: false,
          summary: 'Sample player profile — $desc',
          rating: rating.clamp(75, 96),
        ));
      }
    }
    return result;
  }

  static List<CricketPlayer> playersForCountry(String countryCode) {
    return _allPlayers.where((p) => p.countryCode == countryCode).toList();
  }

  static List<CricketPlayer> playersByCountryAndRole(
    String countryCode,
    PlayerRole role,
  ) {
    return _allPlayers
        .where((p) => p.countryCode == countryCode && p.role == role)
        .toList();
  }

  static CricketPlayer? byId(String id) {
    for (final p in _allPlayers) {
      if (p.id == id) return p;
    }
    return null;
  }

  static CricketCountry countryByCode(String code) {
    return countries.firstWhere(
      (c) => c.code == code,
      orElse: () => countries.first,
    );
  }
}
