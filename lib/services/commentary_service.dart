import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import '../data/commentary_catalog.dart';
import '../models/commentary_models.dart';
import 'gemini_commentary_service.dart';

class CommentaryLine {
  final CommentatorProfile commentator;
  final String text;
  final DateTime timestamp;
  final bool usedAiService;
  final CommentaryAudioSource source;
  final String resolvedVoice;
  final String geminiModel;

  const CommentaryLine({
    required this.commentator,
    required this.text,
    required this.timestamp,
    this.usedAiService = false,
    this.source = CommentaryAudioSource.fallbackTts,
    this.resolvedVoice = '',
    this.geminiModel = '',
  });

  String get sourceBadge {
    switch (source) {
      case CommentaryAudioSource.gemini:
        return 'GEMINI AI • ${commentator.geminiVoiceName}';
      case CommentaryAudioSource.remoteProxy:
        return 'AI PROXY';
      case CommentaryAudioSource.fallbackTts:
        return 'Fallback TTS';
      case CommentaryAudioSource.textOnly:
        return 'Text Only';
    }
  }
}

class VoiceDiagnostic {
  final String commentatorId;
  final String languageCode;
  final bool nativeLanguageAvailable;
  final String resolvedLocale;
  final String resolvedVoiceName;
  final bool lastSpeakOk;
  final bool usedGeminiAudio;
  final String statusNote;

  const VoiceDiagnostic({
    required this.commentatorId,
    required this.languageCode,
    required this.nativeLanguageAvailable,
    required this.resolvedLocale,
    required this.resolvedVoiceName,
    required this.lastSpeakOk,
    this.usedGeminiAudio = false,
    required this.statusNote,
  });
}

/// Multilingual situation-aware cricket commentary engine.
///
/// Priority order:
/// 1. **Gemini API (`gemini-2.5-flash` + `gemini-2.5-flash-preview-tts` / `gemini-3.1-flash-tts-preview`)**
///    when the user supplies a Gemini API key locally in Commentary & Audio Settings.
///    Generates creative, score-accurate, momentum/occasion-aware commentary and
///    expressive distinct prebuilt AI voices for every commentator.
/// 2. **Optional HTTPS AI Proxy endpoint** (if configured).
/// 3. **Clearly-labelled Fallback Android/Google TTS** ONLY when Gemini is unset or
///    temporarily unavailable — never disguised as Gemini AI.
class CommentaryService {
  final FlutterTts _tts = FlutterTts();
  final GeminiCommentaryService gemini = GeminiCommentaryService();
  final Random _rng = Random();

  bool _initialized = false;
  bool _voicesLoaded = false;
  int _turnIndex = 0;
  DateTime? _lastSpeakAt;
  String _lastEventKey = '';
  final Map<String, int> _lastLineIndex = {};

  final List<Map<String, String>> _installedVoices = [];
  final Map<String, bool> _langAvailability = {};
  final Map<String, VoiceDiagnostic> diagnostics = {};
  String activeEngine = '';
  String lastError = '';
  String lastGeminiStatus = '';

  bool enabled = true;
  CommentaryLanguage language = CommentaryLanguage.tamil;
  List<String> selectedIds = ['ta_badri', 'ta_fathima', 'ta_krishnan'];
  double volume = 0.9;
  double speechRate = 0.50;
  String aiEndpoint = '';
  String geminiApiKey = '';

  /// Native WAV playback callback (bound to [DeviceMediaService.playGeminiWavBytes]).
  Future<bool> Function({
    required Uint8List bytes,
    required double volume,
    required String cacheKey,
  })? onPlayWav;

  /// Stops active native WAV voice playback.
  Future<void> Function()? onStopWav;

  /// Lowers ambient crowd bed while commentator speaks (bound to [DeviceMediaService.duckCrowd]).
  Future<void> Function(bool ducked)? onDuckCrowd;

  final List<CommentaryLine> recentLines = [];

  bool get hasGeminiKey => geminiApiKey.trim().isNotEmpty;

  bool get isSpeakingRecently =>
      _lastSpeakAt != null &&
      DateTime.now().difference(_lastSpeakAt!) < const Duration(milliseconds: 2800);

  Future<void> init() async {
    if (_initialized && _voicesLoaded) return;
    try {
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
        await _tts.setQueueMode(0);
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
    String? geminiApiKey,
  }) {
    this.enabled = enabled;
    language = CommentaryLanguage.fromCode(languageCode);
    this.selectedIds = selectedIds.isEmpty
        ? CommentaryCatalog.defaultIdsForLanguage(language)
        : selectedIds.take(3).toList();
    this.volume = volume.clamp(0.0, 1.0);
    speechRate = speed.clamp(0.25, 1.25);
    this.aiEndpoint = aiEndpoint.trim();
    if (geminiApiKey != null) {
      this.geminiApiKey = geminiApiKey.trim();
    }
  }

  void setGeminiApiKey(String key) {
    geminiApiKey = key.trim();
    lastGeminiStatus = geminiApiKey.isEmpty
        ? 'Gemini API key cleared — using Fallback TTS.'
        : 'Gemini API key saved locally on this device.';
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

  bool _isExcitedEvent(MatchCommentaryContext ctx) {
    return ctx.isWicket ||
        ctx.runsOnBall >= 4 ||
        ctx.isSpecialFive ||
        ctx.consecutiveBoundaries >= 2 ||
        ctx.consecutiveWickets >= 2 ||
        ctx.isLastBall ||
        ctx.event == CommentaryEventType.matchWon ||
        ctx.event == CommentaryEventType.fifty ||
        ctx.event == CommentaryEventType.hundred;
  }

  /// Situation-aware commentary announcement using Gemini API as primary engine
  /// (text + expressive prebuilt AI voice WAV), deduplicated by [ctx.eventKey].
  Future<CommentaryLine> announceContext(
    MatchCommentaryContext ctx, {
    bool forceSpeak = false,
  }) async {
    await init();
    if (ctx.eventKey.isNotEmpty && ctx.eventKey == _lastEventKey && recentLines.isNotEmpty) {
      return recentLines.first;
    }
    if (ctx.eventKey.isNotEmpty) {
      _lastEventKey = ctx.eventKey;
    }

    final panel = activeCommentators;
    final speaker = panel[_turnIndex % panel.length];
    final coHost = panel.length > 1 ? panel[(_turnIndex + 1) % panel.length].name : '';
    _turnIndex++;

    String text = '';
    CommentaryAudioSource source = CommentaryAudioSource.fallbackTts;
    String resolvedVoiceName = '';
    String modelUsed = '';

    // 1. Primary path: Gemini AI context-aware commentary text
    if (hasGeminiKey) {
      final aiText = await gemini.generateCommentaryLine(
        apiKey: geminiApiKey,
        commentator: speaker,
        ctx: ctx,
        coHostName: coHost,
      );
      if (aiText != null && aiText.isNotEmpty) {
        text = aiText;
        modelUsed = gemini.lastModelUsed;
        lastGeminiStatus = 'Gemini text active ($modelUsed)';
      } else {
        lastGeminiStatus = gemini.lastError.isEmpty
            ? 'Gemini text unavailable — using fallback line.'
            : gemini.lastError;
      }
    }

    // 2. Optional custom HTTPS proxy endpoint (if Gemini key unset or failed)
    if (text.isEmpty && aiEndpoint.isNotEmpty && aiEndpoint.startsWith('https://')) {
      final proxyText = await _tryRemoteAiCommentary(
        event: ctx.event,
        commentator: speaker,
        batsman: ctx.batsman,
        score: ctx.score,
        wickets: ctx.wickets,
        target: ctx.target,
        winner: ctx.winner,
      );
      if (proxyText != null && proxyText.isNotEmpty) {
        text = proxyText;
        source = CommentaryAudioSource.remoteProxy;
      }
    }

    // 3. Score-accurate catalog line fallback
    if (text.isEmpty) {
      final candidates = CommentaryCatalog.linesFor(
        language: language,
        event: ctx.event,
        batsman: ctx.batsman,
        score: ctx.score,
        wickets: ctx.wickets,
        target: ctx.target,
        winner: ctx.winner,
        coHost: coHost,
      );
      final key = '${language.code}_${ctx.event.name}';
      final prev = _lastLineIndex[key] ?? -1;
      int idx = _rng.nextInt(candidates.length);
      if (candidates.length > 1 && idx == prev) {
        idx = (idx + 1) % candidates.length;
      }
      _lastLineIndex[key] = idx;
      text = candidates[idx];
    }

    // Audio playback: try Gemini TTS voice WAV first when key is configured
    if (enabled || forceSpeak) {
      final playedGemini = await _tryPlayGeminiVoice(
        speaker: speaker,
        spokenText: text,
        excited: _isExcitedEvent(ctx),
        cacheKey: '${speaker.id}_${ctx.eventKey}',
      );
      if (playedGemini != null) {
        source = CommentaryAudioSource.gemini;
        resolvedVoiceName = 'Gemini ${playedGemini.voiceName}';
        modelUsed = playedGemini.modelUsed;
        lastGeminiStatus = 'Gemini AI voice playing (${playedGemini.voiceName})';
      } else {
        if (hasGeminiKey && gemini.lastError.isNotEmpty) {
          lastGeminiStatus = 'Gemini voice fallback: ${gemini.lastError}';
        }
        resolvedVoiceName = await _speakAsFallbackTts(speaker, text);
        if (source != CommentaryAudioSource.remoteProxy) {
          source = CommentaryAudioSource.fallbackTts;
        }
      }
    } else {
      source = CommentaryAudioSource.textOnly;
    }

    final line = CommentaryLine(
      commentator: speaker,
      text: text,
      timestamp: DateTime.now(),
      usedAiService: source == CommentaryAudioSource.gemini ||
          source == CommentaryAudioSource.remoteProxy,
      source: source,
      resolvedVoice: resolvedVoiceName,
      geminiModel: modelUsed,
    );
    recentLines.insert(0, line);
    if (recentLines.length > 30) recentLines.removeLast();
    return line;
  }

  /// Backward-compatible wrapper calling [announceContext].
  Future<CommentaryLine> announceEvent({
    required CommentaryEventType event,
    required String batsman,
    required int score,
    required int wickets,
    int target = 0,
    String winner = '',
    bool forceSpeak = false,
  }) {
    return announceContext(
      MatchCommentaryContext(
        eventKey: '',
        event: event,
        batsman: batsman,
        score: score,
        wickets: wickets,
        target: target,
        winner: winner,
      ),
      forceSpeak: forceSpeak,
    );
  }

  Future<GeminiTtsResult?> _tryPlayGeminiVoice({
    required CommentatorProfile speaker,
    required String spokenText,
    required bool excited,
    required String cacheKey,
  }) async {
    if (!hasGeminiKey || onPlayWav == null) return null;
    try {
      final res = await gemini.synthesizeVoiceWav(
        apiKey: geminiApiKey,
        commentator: speaker,
        spokenText: spokenText,
        excited: excited,
      );
      if (res == null || res.wavBytes.isEmpty) return null;

      await _tts.stop();
      await onDuckCrowd?.call(true);
      _lastSpeakAt = DateTime.now();
      final played = await onPlayWav!(
        bytes: res.wavBytes,
        volume: volume.clamp(0.0, 1.0),
        cacheKey: cacheKey,
      );
      if (!played) {
        await onDuckCrowd?.call(false);
        return null;
      }
      diagnostics[speaker.id] = VoiceDiagnostic(
        commentatorId: speaker.id,
        languageCode: speaker.language.code,
        nativeLanguageAvailable: true,
        resolvedLocale: speaker.language.localeCode,
        resolvedVoiceName: 'Gemini ${res.voiceName}',
        lastSpeakOk: true,
        usedGeminiAudio: true,
        statusNote: 'Gemini AI audio played (${res.voiceName} • ${res.modelUsed})',
      );
      return res;
    } catch (e) {
      await onDuckCrowd?.call(false);
      lastGeminiStatus = 'Gemini audio error: $e';
      return null;
    }
  }

  /// Speaks an accessibility/system announcement using the same TTS engine.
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
    CommentaryAudioSource source = CommentaryAudioSource.textOnly;
    String modelUsed = '';

    if (enabled) {
      final playedGemini = await _tryPlayGeminiVoice(
        speaker: incoming,
        spokenText: text,
        excited: false,
        cacheKey: 'swap_${outgoing.id}_${incoming.id}',
      );
      if (playedGemini != null) {
        voiceName = 'Gemini ${playedGemini.voiceName}';
        source = CommentaryAudioSource.gemini;
        modelUsed = playedGemini.modelUsed;
      } else {
        voiceName = await _speakAsFallbackTts(incoming, text);
        source = CommentaryAudioSource.fallbackTts;
      }
    }

    final line = CommentaryLine(
      commentator: incoming,
      text: text,
      timestamp: DateTime.now(),
      usedAiService: source == CommentaryAudioSource.gemini,
      source: source,
      resolvedVoice: voiceName,
      geminiModel: modelUsed,
    );
    recentLines.insert(0, line);
    if (recentLines.length > 30) recentLines.removeLast();
    return line;
  }

  /// Tests a commentator profile using Gemini AI first (if key is set),
  /// or transparently reports fallback Android/Google TTS status.
  Future<VoiceDiagnostic> previewVoice(CommentatorProfile profile) async {
    await init();
    final line = CommentaryCatalog.previewLine(profile);

    if (hasGeminiKey && onPlayWav != null) {
      final played = await _tryPlayGeminiVoice(
        speaker: profile,
        spokenText: line,
        excited: true,
        cacheKey: 'preview_${profile.id}',
      );
      if (played != null) {
        return diagnostics[profile.id]!;
      }
    }

    final resolved = resolveVoice(profile);
    final reason = hasGeminiKey
        ? 'Gemini unavailable (${gemini.lastError.isEmpty ? "check key/network" : gemini.lastError}).'
        : 'No Gemini API key set — using Fallback TTS.';
    final speakText = resolved.isNative
        ? line
        : 'Hello cricket fans! This is ${profile.name} on Lucky Hand Cricket. Fallback English voice active.';
    final voiceName = await _speakAsFallbackTts(profile, speakText);
    final diag = VoiceDiagnostic(
      commentatorId: profile.id,
      languageCode: profile.language.code,
      nativeLanguageAvailable: resolved.isNative,
      resolvedLocale: resolved.locale,
      resolvedVoiceName: voiceName,
      lastSpeakOk: voiceName.isNotEmpty,
      usedGeminiAudio: false,
      statusNote: 'Fallback TTS: ${resolved.locale} • $reason',
    );
    diagnostics[profile.id] = diag;
    return diag;
  }

  /// Explicit end-to-end diagnostic testing BOTH Gemini text generation and
  /// Gemini TTS WAV playback for the selected commentator.
  Future<({bool ok, String message, String sampleText})> testGeminiCommentator(
    CommentatorProfile profile,
  ) async {
    await init();
    if (!hasGeminiKey) {
      return (
        ok: false,
        message: 'No Gemini API key entered. Paste your Gemini API key above to test live AI commentary & voice.',
        sampleText: '',
      );
    }

    final testCtx = MatchCommentaryContext(
      eventKey: 'test_${DateTime.now().millisecondsSinceEpoch}',
      event: CommentaryEventType.six,
      batsman: 'Striker',
      bowler: 'Fast Bowler',
      score: 36,
      wickets: 1,
      totalWickets: 5,
      oversFormatted: '2.4',
      totalOvers: 3,
      innings: 2,
      target: 42,
      runsNeeded: 6,
      ballsRemaining: 2,
      runsOnBall: 6,
      batterPick: 6,
      bowlerPick: 4,
      consecutiveBoundaries: 2,
      recentOutcomes: const ['4', '6'],
    );

    final aiText = await gemini.generateCommentaryLine(
      apiKey: geminiApiKey,
      commentator: profile,
      ctx: testCtx,
    );
    if (aiText == null || aiText.isEmpty) {
      return (
        ok: false,
        message: 'Gemini text call failed: ${gemini.lastError}',
        sampleText: '',
      );
    }

    final played = await _tryPlayGeminiVoice(
      speaker: profile,
      spokenText: aiText,
      excited: true,
      cacheKey: 'gemini_diag_${profile.id}',
    );
    if (played != null) {
      return (
        ok: true,
        message: 'Gemini AI verified! Voice "${played.voiceName}" (${played.modelUsed}) played live.',
        sampleText: aiText,
      );
    }
    return (
      ok: false,
      message: 'Gemini text succeeded, but TTS voice failed: ${gemini.lastError}.',
      sampleText: aiText,
    );
  }

  Future<void> stop() async {
    try {
      await onStopWav?.call();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
    try {
      await onDuckCrowd?.call(false);
    } catch (_) {}
  }

  Future<String> _speakAsFallbackTts(CommentatorProfile profile, String text) async {
    final resolved = resolveVoice(profile);
    String label = resolved.voice?['name'] ?? resolved.locale;
    try {
      await onStopWav?.call();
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
        usedGeminiAudio: false,
        statusNote: resolved.isNative
            ? (ok ? 'Fallback TTS (${resolved.locale})' : 'Fallback TTS issue ($res)')
            : 'Fallback TTS ${resolved.locale} (${profile.language.englishName} pack missing)',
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
        usedGeminiAudio: false,
        statusNote: 'Fallback TTS Error: $e',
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
