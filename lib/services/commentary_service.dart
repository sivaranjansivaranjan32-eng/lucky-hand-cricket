import 'dart:convert';
import 'dart:math';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import '../data/commentary_catalog.dart';
import '../models/commentary_models.dart';

class CommentaryLine {
  final CommentatorProfile commentator;
  final String text;
  final DateTime timestamp;
  final bool usedAiService;
  final String resolvedVoice;

  const CommentaryLine({
    required this.commentator,
    required this.text,
    required this.timestamp,
    this.usedAiService = false,
    this.resolvedVoice = '',
  });
}

class VoiceDiagnostic {
  final String commentatorId;
  final String languageCode;
  final bool nativeLanguageAvailable;
  final String resolvedLocale;
  final String resolvedVoiceName;
  final bool lastSpeakOk;
  final String statusNote;

  const VoiceDiagnostic({
    required this.commentatorId,
    required this.languageCode,
    required this.nativeLanguageAvailable,
    required this.resolvedLocale,
    required this.resolvedVoiceName,
    required this.lastSpeakOk,
    required this.statusNote,
  });
}

/// Multilingual AI-powered cricket commentary engine.
/// Fixes TTS playback by:
/// 1. Discovering real installed Android/Google TTS engines, languages, and voices.
/// 2. Matching each commentator's language & gender to a real voice when installed
///    (with clear fallback to en-IN / en-US + distinct pitch/rate if a voice pack is missing).
/// 3. Single shared TTS instance so screen-reader hints never cut off active commentary.
/// 4. Optional external HTTPS AI voice/text generation endpoint.
/// 5. Live mid-match commentator switching with instant broadcast announcement.
class CommentaryService {
  final FlutterTts _tts = FlutterTts();
  final Random _rng = Random();
  bool _initialized = false;
  bool _voicesLoaded = false;
  int _turnIndex = 0;
  DateTime? _lastSpeakAt;
  final Map<String, int> _lastLineIndex = {};

  final List<Map<String, String>> _installedVoices = [];
  final Map<String, bool> _langAvailability = {};
  final Map<String, VoiceDiagnostic> diagnostics = {};
  String activeEngine = '';
  String lastError = '';

  bool enabled = true;
  CommentaryLanguage language = CommentaryLanguage.tamil;
  List<String> selectedIds = ['ta_badri', 'ta_fathima', 'ta_krishnan'];
  double volume = 0.9;
  double speechRate = 0.50;
  String aiEndpoint = '';

  final List<CommentaryLine> recentLines = [];

  bool get isSpeakingRecently =>
      _lastSpeakAt != null &&
      DateTime.now().difference(_lastSpeakAt!) < const Duration(milliseconds: 2800);

  Future<void> init() async {
    if (_initialized && _voicesLoaded) return;
    try {
      // Prefer Google TTS engine if installed on the phone for Indian languages
      try {
        final engines = await _tts.getEngines;
        if (engines is List) {
          final googleEngine = engines
              .map((e) => e.toString())
              .firstWhere(
                (e) => e.toLowerCase().contains('google'),
                orElse: () => engines.isNotEmpty ? engines.first.toString() : '',
              );
          if (googleEngine.isNotEmpty) {
            activeEngine = googleEngine;
            await _tts.setEngine(googleEngine);
          }
        }
      } catch (_) {}

      await _tts.awaitSpeakCompletion(false);
      try {
        await _tts.setQueueMode(0); // QUEUE_FLUSH for snappy ball-by-ball updates
      } catch (_) {}
      await _tts.setVolume(volume);
      await _tts.setSpeechRate(speechRate);
      await _loadInstalledVoices();
      _initialized = true;
    } catch (e) {
      lastError = 'TTS init notice: $e';
      _initialized = true;
    }
  }

  Future<void> _loadInstalledVoices() async {
    _installedVoices.clear();
    try {
      final raw = await _tts.getVoices;
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            final name = (item['name'] ?? '').toString();
            final locale = (item['locale'] ?? '').toString();
            if (name.isNotEmpty && locale.isNotEmpty) {
              _installedVoices.add({'name': name, 'locale': locale});
            }
          }
        }
      }
      _voicesLoaded = true;
    } catch (_) {
      _voicesLoaded = false;
    }

    for (final lang in CommentaryLanguage.values) {
      try {
        final avail = await _tts.isLanguageAvailable(lang.localeCode);
        final byCode = avail == true || avail == 1;
        final byVoices = _installedVoices.any(
          (v) => _localeMatches(v['locale'] ?? '', lang.localeCode),
        );
        _langAvailability[lang.code] = byCode || byVoices;
      } catch (_) {
        _langAvailability[lang.code] = false;
      }
    }
  }

  bool isLanguagePackInstalled(CommentaryLanguage lang) =>
      _langAvailability[lang.code] == true;

  bool _localeMatches(String voiceLocale, String targetLocale) {
    final vl = voiceLocale.toLowerCase().replaceAll('_', '-');
    final tl = targetLocale.toLowerCase().replaceAll('_', '-');
    return vl == tl || vl.startsWith('${tl.split('-').first}-');
  }

  /// Finds the best matching installed voice for a commentator's language & gender.
  ({String locale, Map<String, String>? voice, bool isNative}) resolveVoice(
    CommentatorProfile profile,
  ) {
    final targetLocale = profile.language.localeCode;
    final matchingVoices = _installedVoices
        .where((v) => _localeMatches(v['locale'] ?? '', targetLocale))
        .toList();

    final isNative = matchingVoices.isNotEmpty || isLanguagePackInstalled(profile.language);

    if (matchingVoices.isNotEmpty) {
      final picked = _pickByGender(matchingVoices, profile);
      return (locale: picked['locale'] ?? targetLocale, voice: picked, isNative: true);
    }

    // Check en-IN then en-US fallback so audio still plays audibly when a language pack isn't installed
    for (final fb in ['en-IN', 'en-US', 'en-GB']) {
      final fbVoices = _installedVoices
          .where((v) => _localeMatches(v['locale'] ?? '', fb))
          .toList();
      if (fbVoices.isNotEmpty) {
        final picked = _pickByGender(fbVoices, profile);
        return (locale: picked['locale'] ?? fb, voice: picked, isNative: isNative);
      }
    }

    return (
      locale: isNative ? targetLocale : 'en-IN',
      voice: null,
      isNative: isNative,
    );
  }

  Map<String, String> _pickByGender(
    List<Map<String, String>> voices,
    CommentatorProfile profile,
  ) {
    final wantFemale = profile.gender == CommentaryGender.female;
    final genderHints = wantFemale
        ? ['female', 'f-', '#female', 'tia', 'tfa', 'tpc', 'v-f', '-f-']
        : ['male', 'm-', '#male', 'tmb', 'tpd', 'v-m', '-m-'];

    final filtered = voices.where((v) {
      final n = (v['name'] ?? '').toLowerCase();
      return genderHints.any((h) => n.contains(h));
    }).toList();

    final pool = filtered.isNotEmpty ? filtered : voices;
    // Deterministically spread different commentators across distinct voices
    final idx = profile.id.hashCode.abs() % pool.length;
    return pool[idx];
  }

  List<CommentatorProfile> get activeCommentators {
    final profiles = selectedIds
        .map(CommentaryCatalog.byId)
        .where((c) => c.language == language)
        .toList();
    if (profiles.isEmpty) {
      final defaults = CommentaryCatalog.defaultIdsForLanguage(language);
      return defaults.map(CommentaryCatalog.byId).toList();
    }
    return profiles.take(3).toList();
  }

  void applySettings({
    required bool enabled,
    required String languageCode,
    required List<String> selectedIds,
    required double volume,
    required double speed,
    required String aiEndpoint,
  }) {
    this.enabled = enabled;
    language = CommentaryLanguage.fromCode(languageCode);
    this.selectedIds = selectedIds.isEmpty
        ? CommentaryCatalog.defaultIdsForLanguage(language)
        : selectedIds.take(3).toList();
    this.volume = volume.clamp(0.0, 1.0);
    speechRate = speed.clamp(0.25, 1.25);
    this.aiEndpoint = aiEndpoint.trim();
  }

  static CommentaryEventType eventForDelivery({
    required bool isWicket,
    required int runs,
    required bool isSpecialFive,
    bool hitFifty = false,
    bool hitHundred = false,
    bool inningsEnded = false,
    bool matchEnded = false,
    String result = '',
  }) {
    if (matchEnded) {
      if (result == 'won') return CommentaryEventType.matchWon;
      if (result == 'lost') return CommentaryEventType.matchLost;
      return CommentaryEventType.matchTied;
    }
    if (isWicket) return CommentaryEventType.wicket;
    if (hitHundred) return CommentaryEventType.hundred;
    if (hitFifty) return CommentaryEventType.fifty;
    if (inningsEnded) return CommentaryEventType.inningsEnd;
    if (isSpecialFive || runs == 5) return CommentaryEventType.fiveRuns;
    if (runs == 6) return CommentaryEventType.six;
    if (runs == 4) return CommentaryEventType.four;
    if (runs == 3) return CommentaryEventType.threeRuns;
    if (runs == 2) return CommentaryEventType.twoRuns;
    if (runs == 1) return CommentaryEventType.oneRun;
    return CommentaryEventType.dotBall;
  }

  Future<CommentaryLine> announceEvent({
    required CommentaryEventType event,
    required String batsman,
    required int score,
    required int wickets,
    int target = 0,
    String winner = '',
    bool forceSpeak = false,
  }) async {
    await init();
    final panel = activeCommentators;
    final speaker = panel[_turnIndex % panel.length];
    final coHost = panel.length > 1 ? panel[(_turnIndex + 1) % panel.length].name : '';
    _turnIndex++;

    String text = '';
    bool usedAi = false;

    if (aiEndpoint.isNotEmpty && aiEndpoint.startsWith('https://')) {
      final aiText = await _tryRemoteAiCommentary(
        event: event,
        commentator: speaker,
        batsman: batsman,
        score: score,
        wickets: wickets,
        target: target,
        winner: winner,
      );
      if (aiText != null && aiText.isNotEmpty) {
        text = aiText;
        usedAi = true;
      }
    }

    if (text.isEmpty) {
      final candidates = CommentaryCatalog.linesFor(
        language: language,
        event: event,
        batsman: batsman,
        score: score,
        wickets: wickets,
        target: target,
        winner: winner,
        coHost: coHost,
      );
      final key = '${language.code}_${event.name}';
      final prev = _lastLineIndex[key] ?? -1;
      int idx = _rng.nextInt(candidates.length);
      if (candidates.length > 1 && idx == prev) {
        idx = (idx + 1) % candidates.length;
      }
      _lastLineIndex[key] = idx;
      text = candidates[idx];
    }

    String resolvedVoiceName = '';
    if (enabled || forceSpeak) {
      resolvedVoiceName = await _speakAs(speaker, text);
    }

    final line = CommentaryLine(
      commentator: speaker,
      text: text,
      timestamp: DateTime.now(),
      usedAiService: usedAi,
      resolvedVoice: resolvedVoiceName,
    );
    recentLines.insert(0, line);
    if (recentLines.length > 30) recentLines.removeLast();
    return line;
  }

  /// Speaks an accessibility/system announcement using the same TTS engine so it never collides.
  Future<void> speakSystemMessage(String text) async {
    await init();
    try {
      await _tts.stop();
      await _tts.setLanguage('en-IN');
      await _tts.setVolume(volume.clamp(0.4, 1.0));
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(speechRate.clamp(0.35, 0.9));
      _lastSpeakAt = DateTime.now();
      await _tts.speak(text);
    } catch (_) {}
  }

  /// Live mid-match commentator switch without restarting the match.
  Future<CommentaryLine> switchCommentatorLive({
    required CommentatorProfile outgoing,
    required CommentatorProfile incoming,
  }) async {
    await init();
    final idx = selectedIds.indexOf(outgoing.id);
    if (idx != -1) {
      final updated = List<String>.from(selectedIds);
      updated[idx] = incoming.id;
      selectedIds = updated;
    } else if (selectedIds.length < 3) {
      selectedIds = [...selectedIds, incoming.id];
    }

    final text = CommentaryCatalog.swapAnnouncement(
      language: language,
      outgoingName: outgoing.name,
      incomingName: incoming.name,
    );
    String voiceName = '';
    if (enabled) {
      voiceName = await _speakAs(incoming, text);
    }
    final line = CommentaryLine(
      commentator: incoming,
      text: text,
      timestamp: DateTime.now(),
      resolvedVoice: voiceName,
    );
    recentLines.insert(0, line);
    if (recentLines.length > 30) recentLines.removeLast();
    return line;
  }

  Future<VoiceDiagnostic> previewVoice(CommentatorProfile profile) async {
    await init();
    final line = CommentaryCatalog.previewLine(profile);
    final resolved = resolveVoice(profile);
    final speakText = resolved.isNative
        ? line
        : 'Hello cricket fans! This is ${profile.name} on Lucky Hand Cricket. (${profile.language.englishName} TTS voice pack is not installed on this phone yet, using English fallback.)';
    final voiceName = await _speakAs(profile, speakText);
    return diagnostics[profile.id] ??
        VoiceDiagnostic(
          commentatorId: profile.id,
          languageCode: profile.language.code,
          nativeLanguageAvailable: resolved.isNative,
          resolvedLocale: resolved.locale,
          resolvedVoiceName: voiceName,
          lastSpeakOk: voiceName.isNotEmpty,
          statusNote: resolved.isNative
              ? 'Native ${profile.language.englishName} voice ready'
              : 'Fallback to ${resolved.locale} (install ${profile.language.englishName} voice pack in Android TTS settings)',
        );
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<String> _speakAs(CommentatorProfile profile, String text) async {
    final resolved = resolveVoice(profile);
    String label = resolved.voice?['name'] ?? resolved.locale;
    try {
      await _tts.stop();
      await _tts.setLanguage(resolved.locale);
      if (resolved.voice != null) {
        try {
          await _tts.setVoice({
            'name': resolved.voice!['name']!,
            'locale': resolved.voice!['locale']!,
          });
        } catch (_) {}
      }
      await _tts.setVolume(volume.clamp(0.0, 1.0));
      await _tts.setPitch(profile.pitch.clamp(0.6, 1.6));
      await _tts.setSpeechRate((speechRate + profile.rateDelta).clamp(0.30, 1.15));
      _lastSpeakAt = DateTime.now();
      final res = await _tts.speak(text);
      final ok = res == 1 || res == true || res == null;
      lastError = ok ? '' : 'TTS engine returned code $res';
      diagnostics[profile.id] = VoiceDiagnostic(
        commentatorId: profile.id,
        languageCode: profile.language.code,
        nativeLanguageAvailable: resolved.isNative,
        resolvedLocale: resolved.locale,
        resolvedVoiceName: label,
        lastSpeakOk: ok,
        statusNote: resolved.isNative
            ? (ok ? 'Verified (${resolved.locale})' : 'Playback issue ($res)')
            : 'Using fallback ${resolved.locale} (${profile.language.englishName} pack missing)',
      );
      return label;
    } catch (e) {
      lastError = 'TTS error: $e';
      diagnostics[profile.id] = VoiceDiagnostic(
        commentatorId: profile.id,
        languageCode: profile.language.code,
        nativeLanguageAvailable: resolved.isNative,
        resolvedLocale: resolved.locale,
        resolvedVoiceName: label,
        lastSpeakOk: false,
        statusNote: 'Error: $e',
      );
      return '';
    }
  }

  Future<String?> _tryRemoteAiCommentary({
    required CommentaryEventType event,
    required CommentatorProfile commentator,
    required String batsman,
    required int score,
    required int wickets,
    required int target,
    required String winner,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse(aiEndpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'language': language.englishName,
              'languageCode': language.code,
              'commentatorName': commentator.name,
              'style': commentator.style,
              'event': event.name,
              'batsman': batsman,
              'score': score,
              'wickets': wickets,
              'target': target,
              'winner': winner,
            }),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j is Map && j['text'] is String) {
          return (j['text'] as String).trim();
        }
      }
    } catch (_) {}
    return null;
  }
}
