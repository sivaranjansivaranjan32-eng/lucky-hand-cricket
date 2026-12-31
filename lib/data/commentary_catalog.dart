import '../models/commentary_models.dart';

class CommentaryCatalog {
  CommentaryCatalog._();

  /// 6 languages × 7 distinct male & female commentator voice profiles.
  static const List<CommentatorProfile> allCommentators = [
    // TAMIL (4 Male, 3 Female — Badri, Krishnan, Aravind, Muthu, Fathima, Priya, Ananya)
    CommentatorProfile(id: 'ta_badri', name: 'Badri', language: CommentaryLanguage.tamil, gender: CommentaryGender.male, style: 'Energetic Lead Anchor', pitch: 0.96, rateDelta: 0.04, geminiVoiceName: 'Puck', personaPrompt: 'Upbeat Tamil lead anchor known for playful rhythm and roaring calls on big sixes.'),
    CommentatorProfile(id: 'ta_krishnan', name: 'Krishnan', language: CommentaryLanguage.tamil, gender: CommentaryGender.male, style: 'Tactical Cricket Analyst', pitch: 0.86, rateDelta: -0.02, geminiVoiceName: 'Charon', personaPrompt: 'Composed veteran Tamil tactical analyst who breaks down bowling matchups and pressure.'),
    CommentatorProfile(id: 'ta_aravind', name: 'Aravind', language: CommentaryLanguage.tamil, gender: CommentaryGender.male, style: 'Fast Thriller Caller', pitch: 1.04, rateDelta: 0.07, geminiVoiceName: 'Fenrir', personaPrompt: 'High-tempo thriller caller who builds tension ball by ball in tight finishes.'),
    CommentatorProfile(id: 'ta_muthu', name: 'Muthu', language: CommentaryLanguage.tamil, gender: CommentaryGender.male, style: 'Warm Classic Storyteller', pitch: 0.82, rateDelta: -0.04, geminiVoiceName: 'Orus', personaPrompt: 'Warm classic Tamil storyteller bringing nostalgia and crisp cricketing wisdom.'),
    CommentatorProfile(id: 'ta_fathima', name: 'Fathima', language: CommentaryLanguage.tamil, gender: CommentaryGender.female, style: 'Sharp Broadcast Host', pitch: 1.18, rateDelta: 0.02, geminiVoiceName: 'Kore', personaPrompt: 'Sharp, commanding female broadcast host blending clarity with passionate reactions.'),
    CommentatorProfile(id: 'ta_priya', name: 'Priya', language: CommentaryLanguage.tamil, gender: CommentaryGender.female, style: 'High-Energy Boundary Voice', pitch: 1.24, rateDelta: 0.05, geminiVoiceName: 'Aoede', personaPrompt: 'Breezy, joyful boundary specialist who lights up consecutive fours and sixes.'),
    CommentatorProfile(id: 'ta_ananya', name: 'Ananya', language: CommentaryLanguage.tamil, gender: CommentaryGender.female, style: 'Calm Expert Strategist', pitch: 1.12, rateDelta: -0.01, geminiVoiceName: 'Leda', personaPrompt: 'Calm, youthful strategist highlighting smart cricket, singles, and turning points.'),

    // ENGLISH (4 Male, 3 Female)
    CommentatorProfile(id: 'en_ravi', name: 'Ravi', language: CommentaryLanguage.english, gender: CommentaryGender.male, style: 'Electric Stadium Caller', pitch: 0.94, rateDelta: 0.05, geminiVoiceName: 'Fenrir', personaPrompt: 'Electric stadium caller famous for booming trademark exclamations on crunch moments.'),
    CommentatorProfile(id: 'en_harsha', name: 'Harsha', language: CommentaryLanguage.english, gender: CommentaryGender.male, style: 'Eloquent Storyteller', pitch: 0.88, rateDelta: -0.01, geminiVoiceName: 'Charon', personaPrompt: 'Eloquent cricket storyteller with sharp wit and evocative phrasing.'),
    CommentatorProfile(id: 'en_mark', name: 'Mark', language: CommentaryLanguage.english, gender: CommentaryGender.male, style: 'Bold Fast-Ball Analyst', pitch: 0.83, rateDelta: 0.02, geminiVoiceName: 'Orus', personaPrompt: 'Bold fast-bowling analyst focused on aggression, lines, and wickets.'),
    CommentatorProfile(id: 'en_dev', name: 'Dev', language: CommentaryLanguage.english, gender: CommentaryGender.male, style: 'Youthful T20 Hype Voice', pitch: 1.03, rateDelta: 0.07, geminiVoiceName: 'Puck', personaPrompt: 'Youthful T20 hype voice full of modern energy and momentum calls.'),
    CommentatorProfile(id: 'en_maya', name: 'Maya', language: CommentaryLanguage.english, gender: CommentaryGender.female, style: 'Crisp Play-by-Play Host', pitch: 1.18, rateDelta: 0.02, geminiVoiceName: 'Kore', personaPrompt: 'Crisp, authoritative play-by-play host who nails tight chase pressure.'),
    CommentatorProfile(id: 'en_claire', name: 'Claire', language: CommentaryLanguage.english, gender: CommentaryGender.female, style: 'Tactical Match Analyst', pitch: 1.12, rateDelta: -0.02, geminiVoiceName: 'Leda', personaPrompt: 'Tactical match analyst explaining required rates and turning points.'),
    CommentatorProfile(id: 'en_shreya', name: 'Shreya', language: CommentaryLanguage.english, gender: CommentaryGender.female, style: 'Dynamic Sideline Voice', pitch: 1.23, rateDelta: 0.04, geminiVoiceName: 'Aoede', personaPrompt: 'Dynamic sideline voice bringing crowd warmth and vivid celebrations.'),

    // HINDI (4 Male, 3 Female)
    CommentatorProfile(id: 'hi_aakash', name: 'Aakash', language: CommentaryLanguage.hindi, gender: CommentaryGender.male, style: 'Punchy Poetic Caller', pitch: 0.95, rateDelta: 0.04, geminiVoiceName: 'Puck', personaPrompt: 'Punchy poetic Hindi commentator using witty metaphors on every turning point.'),
    CommentatorProfile(id: 'hi_vikram', name: 'Vikram', language: CommentaryLanguage.hindi, gender: CommentaryGender.male, style: 'Deep Veteran Anchor', pitch: 0.82, rateDelta: -0.02, geminiVoiceName: 'Orus', personaPrompt: 'Deep veteran anchor with dramatic pause and authority.'),
    CommentatorProfile(id: 'hi_rohit', name: 'Rohit', language: CommentaryLanguage.hindi, gender: CommentaryGender.male, style: 'Fast Match Commentator', pitch: 1.02, rateDelta: 0.06, geminiVoiceName: 'Fenrir', personaPrompt: 'Fast-paced Hindi caller thriving on six-hitting sprees.'),
    CommentatorProfile(id: 'hi_irfan', name: 'Irfan', language: CommentaryLanguage.hindi, gender: CommentaryGender.male, style: 'Bowling Expert Voice', pitch: 0.87, rateDelta: 0.01, geminiVoiceName: 'Charon', personaPrompt: 'Bowling expert voice breaking down smart setups and dismissals.'),
    CommentatorProfile(id: 'hi_kavya', name: 'Kavya', language: CommentaryLanguage.hindi, gender: CommentaryGender.female, style: 'Expressive Broadcast Host', pitch: 1.18, rateDelta: 0.03, geminiVoiceName: 'Kore', personaPrompt: 'Expressive Hindi broadcast host balancing excitement and poise.'),
    CommentatorProfile(id: 'hi_meera', name: 'Meera', language: CommentaryLanguage.hindi, gender: CommentaryGender.female, style: 'Balanced Studio Analyst', pitch: 1.12, rateDelta: -0.01, geminiVoiceName: 'Leda', personaPrompt: 'Balanced studio analyst watching chase math and partnerships.'),
    CommentatorProfile(id: 'hi_zoya', name: 'Zoya', language: CommentaryLanguage.hindi, gender: CommentaryGender.female, style: 'Vibrant Six-Hitter Voice', pitch: 1.24, rateDelta: 0.05, geminiVoiceName: 'Aoede', personaPrompt: 'Vibrant celebration specialist bringing warmth and energy.'),

    // TELUGU (4 Male, 3 Female)
    CommentatorProfile(id: 'te_venkat', name: 'Venkat', language: CommentaryLanguage.telugu, gender: CommentaryGender.male, style: 'Dynamic Stadium Voice', pitch: 0.94, rateDelta: 0.04, geminiVoiceName: 'Puck', personaPrompt: 'Dynamic Telugu stadium voice full of punch and crowd warmth.'),
    CommentatorProfile(id: 'te_prasad', name: 'Prasad', language: CommentaryLanguage.telugu, gender: CommentaryGender.male, style: 'Senior Cricket Expert', pitch: 0.84, rateDelta: -0.02, geminiVoiceName: 'Charon', personaPrompt: 'Senior Telugu expert with calm match reading.'),
    CommentatorProfile(id: 'te_sai', name: 'Sai', language: CommentaryLanguage.telugu, gender: CommentaryGender.male, style: 'High-Tempo T20 Voice', pitch: 1.03, rateDelta: 0.06, geminiVoiceName: 'Fenrir', personaPrompt: 'High-tempo Telugu caller for dramatic overs.'),
    CommentatorProfile(id: 'te_kiran', name: 'Kiran', language: CommentaryLanguage.telugu, gender: CommentaryGender.male, style: 'Sharp Stats Analyst', pitch: 0.89, rateDelta: 0.00, geminiVoiceName: 'Orus', personaPrompt: 'Sharp stats-focused analyst explaining required rates.'),
    CommentatorProfile(id: 'te_swathi', name: 'Swathi', language: CommentaryLanguage.telugu, gender: CommentaryGender.female, style: 'Energetic Anchor', pitch: 1.18, rateDelta: 0.02, geminiVoiceName: 'Kore', personaPrompt: 'Energetic Telugu anchor with commanding delivery.'),
    CommentatorProfile(id: 'te_divya', name: 'Divya', language: CommentaryLanguage.telugu, gender: CommentaryGender.female, style: 'Insightful Analyst', pitch: 1.12, rateDelta: -0.01, geminiVoiceName: 'Leda', personaPrompt: 'Insightful analyst spotting momentum shifts early.'),
    CommentatorProfile(id: 'te_lakshmi', name: 'Lakshmi', language: CommentaryLanguage.telugu, gender: CommentaryGender.female, style: 'Cheerful Boundary Caller', pitch: 1.23, rateDelta: 0.04, geminiVoiceName: 'Aoede', personaPrompt: 'Cheerful boundary caller celebrating big shots.'),

    // KANNADA (4 Male, 3 Female)
    CommentatorProfile(id: 'kn_srinath', name: 'Srinath', language: CommentaryLanguage.kannada, gender: CommentaryGender.male, style: 'Classic Lead Voice', pitch: 0.90, rateDelta: -0.01, geminiVoiceName: 'Charon', personaPrompt: 'Classic Kannada lead voice with crisp bowling insight.'),
    CommentatorProfile(id: 'kn_vijay', name: 'Vijay', language: CommentaryLanguage.kannada, gender: CommentaryGender.male, style: 'Exciting Boundary Voice', pitch: 0.98, rateDelta: 0.05, geminiVoiceName: 'Puck', personaPrompt: 'Exciting boundary voice lifting stadium energy.'),
    CommentatorProfile(id: 'kn_chetan', name: 'Chetan', language: CommentaryLanguage.kannada, gender: CommentaryGender.male, style: 'Tactical Analyst', pitch: 0.83, rateDelta: -0.02, geminiVoiceName: 'Orus', personaPrompt: 'Tactical Kannada analyst reading player patterns.'),
    CommentatorProfile(id: 'kn_darshan', name: 'Darshan', language: CommentaryLanguage.kannada, gender: CommentaryGender.male, style: 'Fast Match Caller', pitch: 1.04, rateDelta: 0.06, geminiVoiceName: 'Fenrir', personaPrompt: 'Fast match caller for tense final overs.'),
    CommentatorProfile(id: 'kn_deepa', name: 'Deepa', language: CommentaryLanguage.kannada, gender: CommentaryGender.female, style: 'Crisp Studio Host', pitch: 1.18, rateDelta: 0.02, geminiVoiceName: 'Kore', personaPrompt: 'Crisp Kannada studio host with clear narration.'),
    CommentatorProfile(id: 'kn_rashmi', name: 'Rashmi', language: CommentaryLanguage.kannada, gender: CommentaryGender.female, style: 'Calm Pitch Expert', pitch: 1.12, rateDelta: -0.02, geminiVoiceName: 'Leda', personaPrompt: 'Calm pitch expert guiding chase scenarios.'),
    CommentatorProfile(id: 'kn_aishwarya', name: 'Aishwarya', language: CommentaryLanguage.kannada, gender: CommentaryGender.female, style: 'High-Energy Voice', pitch: 1.24, rateDelta: 0.05, geminiVoiceName: 'Aoede', personaPrompt: 'High-energy Kannada voice celebrating milestones.'),

    // MALAYALAM (4 Male, 3 Female)
    CommentatorProfile(id: 'ml_sree', name: 'Sree', language: CommentaryLanguage.malayalam, gender: CommentaryGender.male, style: 'Passionate Play-by-Play', pitch: 0.95, rateDelta: 0.05, geminiVoiceName: 'Fenrir', personaPrompt: 'Passionate Malayalam play-by-play caller bringing stadium fire.'),
    CommentatorProfile(id: 'ml_rajesh', name: 'Rajesh', language: CommentaryLanguage.malayalam, gender: CommentaryGender.male, style: 'Veteran Match Analyst', pitch: 0.84, rateDelta: -0.02, geminiVoiceName: 'Charon', personaPrompt: 'Veteran Malayalam analyst focusing on strategy.'),
    CommentatorProfile(id: 'ml_arjun', name: 'Arjun', language: CommentaryLanguage.malayalam, gender: CommentaryGender.male, style: 'Quick Ball-by-Ball Caller', pitch: 1.02, rateDelta: 0.06, geminiVoiceName: 'Puck', personaPrompt: 'Quick ball-by-ball caller keeping the energy rolling.'),
    CommentatorProfile(id: 'ml_biju', name: 'Biju', language: CommentaryLanguage.malayalam, gender: CommentaryGender.male, style: 'Storytelling Voice', pitch: 0.82, rateDelta: -0.03, geminiVoiceName: 'Orus', personaPrompt: 'Warm storyteller adding flair to dramatic finishes.'),
    CommentatorProfile(id: 'ml_anjali', name: 'Anjali', language: CommentaryLanguage.malayalam, gender: CommentaryGender.female, style: 'Dynamic Lead Anchor', pitch: 1.18, rateDelta: 0.02, geminiVoiceName: 'Kore', personaPrompt: 'Dynamic Malayalam lead anchor with crisp tone.'),
    CommentatorProfile(id: 'ml_nithya', name: 'Nithya', language: CommentaryLanguage.malayalam, gender: CommentaryGender.female, style: 'Smart Cricket Expert', pitch: 1.12, rateDelta: -0.01, geminiVoiceName: 'Leda', personaPrompt: 'Smart cricket expert analyzing pressure moments.'),
    CommentatorProfile(id: 'ml_reema', name: 'Reema', language: CommentaryLanguage.malayalam, gender: CommentaryGender.female, style: 'Energetic Crowd Voice', pitch: 1.24, rateDelta: 0.05, geminiVoiceName: 'Aoede', personaPrompt: 'Energetic crowd voice radiating excitement on sixes.'),
  ];

  static List<CommentatorProfile> forLanguage(CommentaryLanguage lang) =>
      allCommentators.where((c) => c.language == lang).toList();

  static List<String> defaultIdsForLanguage(CommentaryLanguage lang) {
    final list = forLanguage(lang);
    // Pick 2 male + 1 female balanced broadcast team (e.g. Badri, Fathima, Krishnan)
    final males = list.where((c) => c.gender == CommentaryGender.male).toList();
    final females = list.where((c) => c.gender == CommentaryGender.female).toList();
    return [
      if (males.isNotEmpty) males[0].id,
      if (females.isNotEmpty) females[0].id,
      if (males.length > 1) males[1].id,
    ];
  }

  static CommentatorProfile byId(String id) {
    return allCommentators.firstWhere(
      (c) => c.id == id,
      orElse: () => allCommentators.first,
    );
  }

  static String previewLine(CommentatorProfile profile) {
    switch (profile.language) {
      case CommentaryLanguage.tamil:
        return 'வணக்கம் நண்பர்களே! நான் ${profile.name}. லக்கி ஹேண்ட் கிரிக்கெட் போட்டியில் அசத்தலான கமெண்ட்ரியுடன் இணைந்திருக்கிறேன்!';
      case CommentaryLanguage.english:
        return 'Hello cricket fans! This is ${profile.name}, bringing you live action and thrilling calls on Lucky Hand Cricket!';
      case CommentaryLanguage.hindi:
        return 'नमस्कार क्रिकेट प्रेमियों! मैं हूं ${profile.name}, लकी हैंड क्रिकेट के लाइव मुकाबले में आपका स्वागत है!';
      case CommentaryLanguage.telugu:
        return 'నమస్కారం క్రికెట్ అభిమానులారా! నేను ${profile.name}, లక్కీ హ్యాండ్ క్రికెట్ లైవ్ కామెంటరీతో మీ ముందుకు వచ్చాను!';
      case CommentaryLanguage.kannada:
        return 'ನಮಸ್ಕಾರ ಕ್ರಿಕೆಟ್ ಪ್ರೇಮಿಗಳೇ! ನಾನು ${profile.name}, ಲಕ್ಕಿ ಹ್ಯಾಂಡ್ ಕ್ರಿಕೆಟ್ ನೇರ ವೀಕ್ಷಕ ವಿವರಣೆಯೊಂದಿಗೆ ಇದ್ದೇನೆ!';
      case CommentaryLanguage.malayalam:
        return 'നമസ്കാരം ക്രിക്കറ്റ് ആരാധകരേ! ഞാൻ ${profile.name}, ലക്കി ഹാൻഡ് ക്രിക്കറ്റിന്റെ ആവേശകരമായ കമന്ററിയുമായി ഒപ്പമുണ്ട്!';
    }
  }

  static String swapAnnouncement({
    required CommentaryLanguage language,
    required String outgoingName,
    required String incomingName,
  }) {
    switch (language) {
      case CommentaryLanguage.tamil:
        return 'நேயர்களே, கமெண்ட்ரி குழுவில் ஒரு மாற்றம்! $outgoingName இப்போது ஓய்வெடுக்கிறார், மீதமுள்ள போட்டிக்கு $incomingName நம்மோடு இணைந்திருக்கிறார்.';
      case CommentaryLanguage.english:
        return 'Ladies and gentlemen, we have a change in the commentary team. $outgoingName is stepping away, and $incomingName is joining us for the rest of the match.';
      case CommentaryLanguage.hindi:
        return 'देवियो और सज्जनों, कमेंट्री टीम में बदलाव है। $outgoingName अब विदा ले रहे हैं, और बाकी मैच के लिए $incomingName हमारे साथ जुड़ रहे हैं।';
      case CommentaryLanguage.telugu:
        return 'శ్రోతలకు గమనిక, కామెంటరీ బృందంలో మార్పు ఉంది. $outgoingName తప్పుకుంటున్నారు, మిగిలిన మ్యాచ్ కోసం $incomingName మనతో చేరుతున్నారు.';
      case CommentaryLanguage.kannada:
        return 'ವೀಕ್ಷಕರಿಗೆ ಗಮನಿಸಿ, ಕಾಮೆಂಟರಿ ತಂಡದಲ್ಲಿ ಬದಲಾವಣೆಯಾಗಿದೆ. $outgoingName ಹೊರಡುತ್ತಿದ್ದಾರೆ, ಉಳಿದ ಪಂದ್ಯಕ್ಕೆ $incomingName ನಮ್ಮೊಂದಿಗೆ ಸೇರಿಕೊಳ್ಳುತ್ತಿದ್ದಾರೆ.';
      case CommentaryLanguage.malayalam:
        return 'പ്രിയരേ, കമന്ററി സംഘത്തിൽ ഒരു മാറ്റമുണ്ട്. $outgoingName ഇപ്പോൾ മാറുകയാണ്, ബാക്കിയുള്ള മത്സരത്തിനായി $incomingName നമ്മോടൊപ്പം ചേരുന്നു.';
    }
  }

  static List<String> linesFor({
    required CommentaryLanguage language,
    required CommentaryEventType event,
    required String batsman,
    required int score,
    required int wickets,
    int target = 0,
    String winner = '',
    String coHost = '',
  }) {
    final handoff = coHost.isNotEmpty ? ' ' : '';
    switch (language) {
      case CommentaryLanguage.tamil:
        switch (event) {
          case CommentaryEventType.matchStart:
            return [
              'போட்டி ஆரம்பமாகிறது! ரசிகர்கள் எல்லாம் ஆவலோட காத்திருக்காங்க. முதல் பந்து தயார்!',
              'லக்கி ஹேண்ட் கிரிக்கெட் மைதானத்தில் சூப்பர் சூழல்! ஆட்டத்தை தொடங்கலாம்!',
            ];
          case CommentaryEventType.oneRun:
            return [
              'சாதுர்யமா ஒரு சிங்கிள் எடுத்திருக்காங்க $batsman. ஸ்கோர் இப்போ $score!',
              'நல்ல ரொடேஷன்! ஒரு ரன் சேர்ந்துச்சு, டோட்டல் $score.',
              'அழகான தட்டுதல், ஈஸியா ஒரு ரன் கிடைச்சிருக்கு. இப்போ $score ரன்கள்.',
            ];
          case CommentaryEventType.twoRuns:
            return [
              'கேப்ல அடிச்சு ரெண்டு ரன் ஓடிட்டாங்க! ஸ்கோர் $score!',
              'செம ரன்னிங்! இரண்டு ரன்கள் போர்டுல ஏறியிருக்கு.',
            ];
          case CommentaryEventType.threeRuns:
            return [
              'பிரமாதமான ஓட்டம்! மூன்று ரன்கள் சேர்த்து $score-க்கு வந்திருக்காங்க!',
              'மூணு ரன்! பவுலருக்கு பெரிய பிரஷர் கொடுக்குறாங்க $batsman!',
            ];
          case CommentaryEventType.dotBall:
            return [
              'டாட் பால்! $batsman பாதுகாப்பா டிஃபென்ஸ் ஆடிட்டாங்க. ஸ்கோர் $score.',
              'நல்ல பந்துவீச்சு! ரன் எதுவும் இல்லை, ஸ்கோர் இப்போ $score.',
            ];
          case CommentaryEventType.fiveRuns:
            return [
              'வாவ்! பவுலர் 6, பேட்ஸ்மேன் 0! அதிரடி போனஸ் ஐந்து ரன்கள்! $batsman ஸ்கோர் $score!',
              'சூப்பர் சர்ப்ரைஸ்! அஞ்சு ரன் கிடைச்சிருக்கு! மைதானமே குலுங்குது!',
            ];
          case CommentaryEventType.four:
            return [
              'அடேங்கப்பா! செம ஷாட்! நேரா பவுண்டரி! நான்கு ரன்கள்! ஸ்கோர் $score!',
              'வாவ், க்ளீன் டைமிங்! பந்து மின்னல் வேகத்துல நாலு ரன் போயிடுச்சு!',
              'ஃபோர்! மைதானமே ஆர்ப்பரிக்குது! $batsman வேற லெவல் ஃபார்ம்ல இருக்காங்க!$handoff',
            ];
          case CommentaryEventType.six:
            return [
              'ஓ மை காட்! வானத்தை கிழிச்சிட்டு போற சிக்ஸ்! ஆறு ரன்கள்! ஸ்கோர் இப்போ $score!',
              'சிக்ஸர்! பேட்ல பட்ட சத்தமே சொல்லிடுச்சு — தூக்கி அடிச்சுட்டாங்க $batsman!',
              'அசத்தலான சிக்ஸ்! கூட்டம் எல்லாம் எழுந்து நின்னு கைதட்டுது!',
            ];
          case CommentaryEventType.wicket:
            return [
              'அவுட்! ரெண்டு பேரும் ஒரே நம்பர்! பெரிய விக்கெட் விழுந்திருக்கு! ஸ்கோர் $score-க்கு $wickets விக்கெட்!',
              'போயிடுச்சு விக்கெட்! பவுலரின் அட்டகாசமான கணிப்பு! இப்போ ஆட்டம் ரொம்ப சூடுபிடிக்குது!',
              'வாவ், என்னவொரு திருப்பம்! க்ளீன் அவுட்! பேட்ஸ்மேன் ஏமாற்றத்தோட நடக்கிறாங்க.',
            ];
          case CommentaryEventType.fifty:
            return [
              'அரைசதம்! 50 ரன்கள்! $batsman ஒரு அற்புதமான இன்னிங்ஸ் ஆடியிருக்காங்க! கைதட்டல்கள்!',
            ];
          case CommentaryEventType.hundred:
            return [
              'சதம்! 100 ரன்கள்! வரலாற்றுச் சிறப்புமிக்க ஆட்டம்! $batsman மைதானத்தை தன் கட்டுப்பாட்டில் வச்சிருக்காங்க!',
            ];
          case CommentaryEventType.inningsEnd:
            return [
              'முதல் இன்னிங்ஸ் முடிவடைஞ்சிருக்கு! வெற்றி இலக்கு $target ரன்கள். செம சேஸ் காத்திருக்கு!',
            ];
          case CommentaryEventType.targetReached:
          case CommentaryEventType.matchWon:
            return [
              'வெற்றி! இலக்கை துரத்தி பிடிச்சு அசத்திட்டாங்க! $winner இந்தப் போட்டியை வென்றுட்டாங்க!',
            ];
          case CommentaryEventType.matchLost:
            return [
              'என்னவொரு த்ரில்லர் போட்டி! கடைசி வரைக்கும் போராடினாங்க, ஆனால் $winner வெற்றி பெற்றிருக்காங்க!',
            ];
          case CommentaryEventType.matchTied:
            return ['ஆட்டம் சமனில் முடிஞ்சிருக்கு! இரு அணிகளும் சமபலத்துடன் மோதினார்கள்!'];
          default:
            return ['கவனமா ஆடுறாங்க. ஸ்கோர் $score.'];
        }
      case CommentaryLanguage.english:
        switch (event) {
          case CommentaryEventType.dotBall:
            return [
              'Dot ball! Solid defense from $batsman. Score stays at $score.',
              'Tight delivery — defended safely, zero runs added. Total $score.',
            ];
          case CommentaryEventType.fiveRuns:
            return [
              'FIVE RUNS! Bowler threw 6 and $batsman played 0 — sensational 5 bonus runs! Score surges to $score!',
              'What a twist! Five huge runs added off the 0 versus 6 clash!',
            ];
          case CommentaryEventType.matchStart:
            return [
              'It is showtime here at Lucky Hand Cricket! Both players are locked in for the opening delivery.',
              'The crowd is buzzing and the pitch looks electric. Let the battle begin!',
            ];
          case CommentaryEventType.oneRun:
            return [
              'Smart cricket from $batsman, nudging a single. Score moves to $score.',
              'Good tick-over of the strike! One run added, total is $score.',
              'Tidy single picked up there. Keeping the scoreboard moving at $score.',
            ];
          case CommentaryEventType.twoRuns:
            return [
              'Driven into the gap for a quick brace! Two runs to $batsman, total $score.',
              'Sharp running! That adds a valuable couple to the tally.',
            ];
          case CommentaryEventType.threeRuns:
            return [
              'Superb placement and hustle! Three runs taken, pushing the score to $score!',
              'They sprint back for a thrilling three! Pressure right back on the bowler.',
            ];
          case CommentaryEventType.four:
            return [
              'Cracking shot! That races away to the rope for FOUR! Score now $score!',
              'Absolute timing! One bounce and over the boundary for four gorgeous runs!',
              'What a stroke by $batsman! Pierced the gap like a laser for four!',
            ];
          case CommentaryEventType.six:
            return [
              'HUGE! Launched into orbit for a towering SIX! The score surges to $score!',
              'Stand and deliver! $batsman sends that miles over the boundary for six!',
              'Maximum! Unbelievable power and audacity — six massive runs!',
            ];
          case CommentaryEventType.wicket:
            return [
              'OUT! Same number picked! What a breakthrough! Score reads $score for $wickets!',
              'Timber! The bowler reads the batter like a book — HUGE wicket falls!',
              'Gone! A massive turning point in this contest! $score for $wickets now.',
            ];
          case CommentaryEventType.fifty:
            return [
              'Half-century! Raise the bat, $batsman! Fifty sublime runs on the board!',
            ];
          case CommentaryEventType.hundred:
            return [
              'A MAGNIFICENT HUNDRED! One hundred sparkling runs from $batsman! Pure class!',
            ];
          case CommentaryEventType.inningsEnd:
            return [
              'That wraps up the first innings! The target is set at $target runs. Game on!',
            ];
          case CommentaryEventType.targetReached:
          case CommentaryEventType.matchWon:
            return [
              'Victory sealed in style! $winner wins this unforgettable hand cricket contest!',
            ];
          case CommentaryEventType.matchLost:
            return [
              'Heartbreak in the end, despite a valiant fight! $winner claims the match!',
            ];
          case CommentaryEventType.matchTied:
            return ['What a finish — the match ends in a dramatic TIE!'];
          default:
            return ['Tension building on the crease. Score is $score.'];
        }
      case CommentaryLanguage.hindi:
        switch (event) {
          case CommentaryEventType.dotBall:
            return [
              'डॉट बॉल! $batsman ने समझदारी से बचाव किया। स्कोर $score पर।',
              'अच्छी गेंद! कोई रन नहीं, कुल स्कोर $score।',
            ];
          case CommentaryEventType.fiveRuns:
            return [
              'पांच रन! गेंदबाज ने 6 चुना और $batsman ने 0 — धमाकेदार 5 बोनस रन! स्कोर $score!',
            ];
          case CommentaryEventType.matchStart:
            return ['मुकाबला शुरू हो चुका है! लकी हैंड क्रिकेट के मैदान में जबरदस्त माहौल है!'];
          case CommentaryEventType.oneRun:
            return [
              'समझदारी से एक रन चुराया $batsman ने। स्कोर अब $score।',
              'बढ़िया सिंगल! स्कोरबोर्ड लगातार चल रहा है, कुल $score।',
            ];
          case CommentaryEventType.twoRuns:
            return ['गैप में खेलकर शानदार दो रन! स्कोर पहुंच गया $score पर।'];
          case CommentaryEventType.threeRuns:
            return ['कमाल की दौड़! पूरे तीन रन मिले, अब स्कोर $score!'];
          case CommentaryEventType.four:
            return [
              'चौका! क्या लाजवाब शॉट है $batsman का! गेंद गोली की तरह बाउंड्री पार! स्कोर $score!',
              'शानदार टाइमिंग! सीधा चार रन! दर्शक झूम उठे हैं!',
            ];
          case CommentaryEventType.six:
            return [
              'गगनचुंबी छक्का! गेंद सीधे दर्शकों के बीच! $batsman के बल्ले से आग बरस रही है! स्कोर $score!',
              'छह रन! दमदार प्रहार! क्या मैच चल रहा है भाई!',
            ];
          case CommentaryEventType.wicket:
            return [
              'आउट! दोनों खिलाड़ियों ने एक ही नंबर चुना! बड़ा झटका! स्कोर $score पर $wickets विकेट!',
              'विकेट गिर गया! गेंदबाज की शानदार रणनीति रंग लाई!',
            ];
          case CommentaryEventType.fifty:
            return ['अर्धशतक पूरा! $batsman के बेहतरीन पचास रन! शानदार पारी!'];
          case CommentaryEventType.hundred:
            return ['शतक! सौ रन पूरे! $batsman ने रच दिया इतिहास!'];
          case CommentaryEventType.inningsEnd:
            return ['पहली पारी समाप्त! जीत के लिए लक्ष्य है $target रन!'];
          case CommentaryEventType.targetReached:
          case CommentaryEventType.matchWon:
            return ['जीत! क्या शानदार अंदाज में $winner ने मुकाबला अपने नाम किया!'];
          case CommentaryEventType.matchLost:
            return ['रोमांचक मुकाबले में अंततः $winner ने बाजी मार ली!'];
          case CommentaryEventType.matchTied:
            return ['अविश्वसनीय! यह मुकाबला बराबरी पर खत्म हुआ!'];
          default:
            return ['खेल आगे बढ़ रहा है, स्कोर $score।'];
        }
      case CommentaryLanguage.telugu:
        switch (event) {
          case CommentaryEventType.dotBall:
            return [
              'డాట్ బాల్! $batsman జాగ్రత్తగా డిఫెన్స్ ఆడారు. స్కోరు $score.',
            ];
          case CommentaryEventType.fiveRuns:
            return [
              'ఐదు పరుగులు! బౌలర్ 6, బ్యాట్స్‌మన్ 0 — అద్భుతమైన 5 బోనస్ పరుగులు! స్కోరు $score!',
            ];
          case CommentaryEventType.matchStart:
            return ['మ్యాచ్ మొదలైంది! లక్కీ హ్యాండ్ క్రికెట్ మైదానంలో ఉత్కంఠ నెలకొంది!'];
          case CommentaryEventType.oneRun:
            return ['$batsman తెలివిగా ఒక పరుగు తీశారు. స్కోరు $score.'];
          case CommentaryEventType.twoRuns:
            return ['అద్భుతంగా గ్యాప్‌లోకి ఆడి రెండు పరుగులు! స్కోరు $score!'];
          case CommentaryEventType.threeRuns:
            return ['గొప్ప పరుగు! మూడు పరుగులు వచ్చాయి, స్కోరు $score!'];
          case CommentaryEventType.four:
            return ['ఫోర్! అద్భుతమైన షాట్! బంతి నేరుగా బౌండరీ దాటింది! స్కోరు $score!'];
          case CommentaryEventType.six:
            return ['సిక్స్! మైదానం దద్దరిల్లేలా ఆరు పరుగులు కొట్టారు $batsman! స్కోరు $score!'];
          case CommentaryEventType.wicket:
            return ['ఔట్! ఇద్దరూ ఒకే నంబర్ ఎంచుకున్నారు! భారీ వికెట్ పడింది! స్కోరు $score/$wickets!'];
          case CommentaryEventType.fifty:
            return ['అర్ధ సెంచరీ! $batsman యాభై పరుగులు పూర్తి చేశారు! అభినందనలు!'];
          case CommentaryEventType.hundred:
            return ['సెంచరీ! వంద పరుగుల అద్భుత ఇన్నింగ్స్! $batsman చరిత్ర సృష్టించారు!'];
          case CommentaryEventType.inningsEnd:
            return ['మొదటి ఇన్నింగ్స్ ముగిసింది! లక్ష్యం $target పరుగులు!'];
          case CommentaryEventType.targetReached:
          case CommentaryEventType.matchWon:
            return ['విజయం! $winner అద్భుతంగా మ్యాచ్ గెలుచుకున్నారు!'];
          case CommentaryEventType.matchLost:
            return ['ఉత్కంఠభరిత పోరులో $winner విజయం సాధించారు!'];
          case CommentaryEventType.matchTied:
            return ['మ్యాచ్ టై అయ్యింది! రెండు జట్లూ సమంగా పోరాడాయి!'];
          default:
            return ['స్కోరు $score వద్ద కొనసాగుతోంది.'];
        }
      case CommentaryLanguage.kannada:
        switch (event) {
          case CommentaryEventType.dotBall:
            return [
              'ಡಾಟ್ ಬಾಲ್! $batsman ಜಾಣತನದಿಂದ ರಕ್ಷಿಸಿಕೊಂಡಿದ್ದಾರೆ. ಸ್ಕೋರ್ $score.',
            ];
          case CommentaryEventType.fiveRuns:
            return [
              'ಐದು ರನ್! ಬೌಲರ್ 6, ಬ್ಯಾಟರ್ 0 — ಭರ್ಜರಿ 5 ಬೋನಸ್ ರನ್! ಸ್ಕೋರ್ $score!',
            ];
          case CommentaryEventType.matchStart:
            return ['ಪಂದ್ಯ ಆರಂಭವಾಗಿದೆ! ಲಕ್ಕಿ ಹ್ಯಾಂಡ್ ಕ್ರಿಕೆಟ್ ಮೈದಾನದಲ್ಲಿ ಭಾರೀ ಉತ್ಸಾಹ!'];
          case CommentaryEventType.oneRun:
            return ['$batsman ಜಾಣತನದಿಂದ ಒಂದು ರನ್ ಪಡೆದಿದ್ದಾರೆ. ಸ್ಕೋರ್ $score.'];
          case CommentaryEventType.twoRuns:
            return ['ಚೆನ್ನಾಗಿ ಗ್ಯಾಪ್‌ನಲ್ಲಿ ಹೊಡೆದು ಎರಡು ರನ್! ಸ್ಕೋರ್ $score!'];
          case CommentaryEventType.threeRuns:
            return ['ಅದ್ಭುತ ಓಟ! ಮೂರು ರನ್ ಸಿಕ್ಕಿವೆ, ಸ್ಕೋರ್ $score!'];
          case CommentaryEventType.four:
            return ['ಫೋರ್! ಭರ್ಜರಿ ಬೌಂಡರಿ! ಚೆಂಡು ಮಿಂಚಿನ ವೇಗದಲ್ಲಿ ಸಾಗಿದೆ! ಸ್ಕೋರ್ $score!'];
          case CommentaryEventType.six:
            return ['ಸಿಕ್ಸರ್! ಅಮೋಘ ಆರು ರನ್! $batsman ಅದ್ಭುತ ಪ್ರದರ್ಶನ! ಸ್ಕೋರ್ $score!'];
          case CommentaryEventType.wicket:
            return ['ಔಟ್! ಇಬ್ಬರೂ ಒಂದೇ ಸಂಖ್ಯೆ ಆಯ್ಕೆ ಮಾಡಿದ್ದಾರೆ! ದೊಡ್ಡ ವಿಕೆಟ್ ಪತನ! ಸ್ಕೋರ್ $score/$wickets!'];
          case CommentaryEventType.fifty:
            return ['ಅರ್ಧಶತಕ! $batsman ಐವತ್ತು ರನ್ ಪೂರೈಸಿದ್ದಾರೆ!'];
          case CommentaryEventType.hundred:
            return ['ಶತಕ! ನೂರು ರನ್‌ಗಳ ಐತಿಹಾಸಿಕ ಆಟ!'];
          case CommentaryEventType.inningsEnd:
            return ['ಮೊದಲ ಇನ್ನಿಂಗ್ಸ್ ಮುಗಿದಿದೆ! ಗುರಿ $target ರನ್!'];
          case CommentaryEventType.targetReached:
          case CommentaryEventType.matchWon:
            return ['ಗೆಲುವು! $winner ಈ ಪಂದ್ಯವನ್ನು ಅದ್ಭುತವಾಗಿ ಗೆದ್ದಿದ್ದಾರೆ!'];
          case CommentaryEventType.matchLost:
            return ['ರೋಮಾಂಚಕ ಹೋರಾಟದ ನಂತರ $winner ಗೆಲುವು ಸಾಧಿಸಿದ್ದಾರೆ!'];
          case CommentaryEventType.matchTied:
            return ['ಪಂದ್ಯ ಟೈ ಆಗಿದೆ!'];
          default:
            return ['ಸ್ಕೋರ್ ಈಗ $score.'];
        }
      case CommentaryLanguage.malayalam:
        switch (event) {
          case CommentaryEventType.dotBall:
            return [
              'ഡോട്ട് ബോൾ! $batsman സുരക്ഷിതമായി പ്രതിരോധിച്ചു. സ്കോർ $score.',
            ];
          case CommentaryEventType.fiveRuns:
            return [
              'അഞ്ച് റൺസ്! ബൗളർ 6, ബാറ്റ്സ്മാൻ 0 — തകർപ്പൻ 5 ബോണസ് റൺസ്! സ്കോർ $score!',
            ];
          case CommentaryEventType.matchStart:
            return ['മത്സരം ആരംഭിക്കുകയാണ്! ലക്കി ഹാൻഡ് ക്രിക്കറ്റ് വേദിയിൽ ആവേശം നിറഞ്ഞിരിക്കുന്നു!'];
          case CommentaryEventType.oneRun:
            return ['$batsman മിടുക്കോടെ ഒരു റൺ എടുത്തു. സ്കോർ $score.'];
          case CommentaryEventType.twoRuns:
            return ['മികച്ച ഷോട്ട്! രണ്ട് റൺസ് നേടി, സ്കോർ $score!'];
          case CommentaryEventType.threeRuns:
            return ['വേഗമേറിയ ഓട്ടം! മൂന്ന് റൺസ് സ്വന്തമാക്കി, സ്കോർ $score!'];
          case CommentaryEventType.four:
            return ['ഫോർ! തകർപ്പൻ ബൗണ്ടറി! പന്ത് വര കടന്നിരിക്കുന്നു! സ്കോർ $score!'];
          case CommentaryEventType.six:
            return ['സിക്സർ! ആകാശം മുട്ടുന്ന ആറ് റൺസ്! $batsman ഗംഭീര ഫോമിലാണ്! സ്കോർ $score!'];
          case CommentaryEventType.wicket:
            return ['ഔട്ട്! രണ്ടുപേരും ഒരേ നമ്പർ തിരഞ്ഞെടുത്തു! നിർണ്ണായക വിക്കറ്റ് വീണു! സ്കോർ $score/$wickets!'];
          case CommentaryEventType.fifty:
            return ['അർധസെഞ്ചുറി! $batsman അമ്പത് റൺസ് തികച്ചിരിക്കുന്നു!'];
          case CommentaryEventType.hundred:
            return ['സെഞ്ചുറി! നൂറ് റൺസിന്റെ മനോഹര ഇന്നിംഗ്സ്!'];
          case CommentaryEventType.inningsEnd:
            return ['ആദ്യ ഇന്നിംഗ്സ് അവസാനിച്ചു! വിജയലക്ഷ്യം $target റൺസ്!'];
          case CommentaryEventType.targetReached:
          case CommentaryEventType.matchWon:
            return ['വിജയം! $winner ഗംഭീരമായി മത്സരം സ്വന്തമാക്കി!'];
          case CommentaryEventType.matchLost:
            return ['ആവേശകരമായ പോരാട്ടത്തിനൊടുവിൽ $winner വിജയിച്ചിരിക്കുന്നു!'];
          case CommentaryEventType.matchTied:
            return ['മത്സരം സമനിലയിൽ അവസാനിച്ചിരിക്കുന്നു!'];
          default:
            return ['സ്കോർ ഇപ്പോൾ $score.'];
        }
    }
  }
}
