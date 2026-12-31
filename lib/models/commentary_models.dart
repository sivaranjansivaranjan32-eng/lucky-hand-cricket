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
  final String style; // e.g., "Energetic Play-by-Play", "Calm Analyst"
  final double pitch; // 0.7..1.4 distinct voice pitch
  final double rateDelta; // -0.06..+0.08 relative rate offset

  const CommentatorProfile({
    required this.id,
    required this.name,
    required this.language,
    required this.gender,
    required this.style,
    required this.pitch,
    this.rateDelta = 0.0,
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
