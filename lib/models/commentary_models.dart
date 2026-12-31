enum CommentaryLanguage {
  tamil('ta', 'Tamil', 'தமிழ்', 'ta-IN'),
  english('en', 'English', 'English', 'en-IN'),
  hindi('hi', 'Hindi', 'हिन्दी', 'hi-IN'),
  telugu('te', 'Telugu', 'తెలుగు', 'te-IN'),
  kannada('kn', 'Kannada', 'ಕನ್ನಡ', 'kn-IN'),
  malayalam('ml', 'Malayalam', 'മലയാളം', 'ml-IN');

  final String code;
  final String englishName;
  final String nativeName;
  final String localeCode;

  const CommentaryLanguage(
    this.code,
    this.englishName,
    this.nativeName,
    this.localeCode,
  );

  static CommentaryLanguage fromCode(String code) {
    return CommentaryLanguage.values.firstWhere(
      (e) => e.code == code,
      orElse: () => CommentaryLanguage.tamil,
    );
  }
}

enum CommentaryGender { male, female }

class CommentatorProfile {
  final String id;
  final String name;
  final CommentaryLanguage language;
  final CommentaryGender gender;
  final String style;
  final double pitch;
  final double rateDelta;
  /// Distinct official Gemini TTS prebuilt voice name (e.g. Puck, Charon, Kore, Aoede, Fenrir, Orus, Leda).
  final String geminiVoiceName;
  /// Personality & vocal direction passed to Gemini text + TTS generation.
  final String personaPrompt;

  const CommentatorProfile({
    required this.id,
    required this.name,
    required this.language,
    required this.gender,
    required this.style,
    required this.pitch,
    this.rateDelta = 0.0,
    this.geminiVoiceName = 'Puck',
    this.personaPrompt = 'Energetic, expressive cricket broadcaster.',
  });

  String get genderLabel => gender == CommentaryGender.male ? 'Male' : 'Female';
}

enum CommentaryEventType {
  matchStart,
  dotBall,
  oneRun,
  twoRuns,
  threeRuns,
  four,
  fiveRuns,
  six,
  wicket,
  fifty,
  hundred,
  inningsEnd,
  targetReached,
  matchWon,
  matchLost,
  matchTied,
  commentatorChange,
}

enum CommentaryAudioSource {
  gemini,
  remoteProxy,
  fallbackTts,
  textOnly,
}

/// Full live match context passed to Gemini API so commentary reacts to exact
/// score, overs, wickets, pressure, momentum, streaks, and seasonal occasions.
class MatchCommentaryContext {
  final String eventKey;
  final CommentaryEventType event;
  final String batsman;
  final String bowler;
  final int score;
  final int wickets;
  final int totalWickets;
  final String oversFormatted;
  final int totalOvers;
  final int innings;
  final int target;
  final int runsNeeded;
  final int ballsRemaining;
  final int runsOnBall;
  final int batterPick;
  final int bowlerPick;
  final bool isWicket;
  final bool isSpecialFive;
  final int consecutiveBoundaries;
  final int consecutiveWickets;
  final List<String> recentOutcomes;
  final String winner;
  final String occasionNote;

  const MatchCommentaryContext({
    required this.eventKey,
    required this.event,
    required this.batsman,
    this.bowler = 'Bowler',
    required this.score,
    required this.wickets,
    this.totalWickets = 3,
    this.oversFormatted = '0.0',
    this.totalOvers = 2,
    this.innings = 1,
    this.target = 0,
    this.runsNeeded = 0,
    this.ballsRemaining = 0,
    this.runsOnBall = 0,
    this.batterPick = 0,
    this.bowlerPick = 0,
    this.isWicket = false,
    this.isSpecialFive = false,
    this.consecutiveBoundaries = 0,
    this.consecutiveWickets = 0,
    this.recentOutcomes = const [],
    this.winner = '',
    this.occasionNote = '',
  });

  double get requiredRunRate =>
      (innings == 2 && ballsRemaining > 0 && runsNeeded > 0)
          ? (runsNeeded / ballsRemaining) * 6.0
          : 0.0;

  bool get isFinalOver => ballsRemaining > 0 && ballsRemaining <= 6;
  bool get isLastBall => ballsRemaining == 1;
  bool get isPressureSituation =>
      innings == 2 &&
      (isFinalOver || (requiredRunRate >= 14.0 && runsNeeded > 0) || (totalWickets - wickets) <= 1);

  static String detectOccasion(DateTime now) {
    final m = now.month;
    final d = now.day;
    if (m == 12 && d == 31) return "New Year's Eve (tomorrow is New Year!)";
    if (m == 1 && d == 1) return "New Year's Day celebration";
    if (m == 1 && (d >= 14 && d <= 16)) return 'Pongal / Makar Sankranti festival season';
    if (m == 8 && d == 15) return 'Independence Day in India';
    if (m == 1 && d == 26) return 'Republic Day in India';
    return '';
  }
}
