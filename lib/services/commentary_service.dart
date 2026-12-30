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

  const CommentaryLine({
    required this.commentator,
    required this.text,
    required this.timestamp,
    this.usedAiService = false,
  });
}

/// Multilingual AI-powered cricket commentary engine.
/// Supports:
/// 1. Optional external AI voice/text generation HTTP endpoint (user-configurable).
/// 2. Natural multi-commentator broadcast dialogue (up to 3 voices rotating smoothly).
/// 3. Fallback to Android/Google TTS with distinct pitch/rate profiles per commentator.
/// 4. Live mid-match commentator switching with instant broadcast announcement.
class CommentaryService {
  final FlutterTts _tts = FlutterTts();
  final Random _rng = Random();
  bool _initialized = false;
  int _turnIndex = 0;
  final Map<String, int> _lastLineIndex = {};

  bool enabled = true;
  CommentaryLanguage language = CommentaryLanguage.tamil;
  List<String> selectedIds = ['ta_badri', 'ta_fathima', 'ta_krishnan'];
  double volume = 0.9;
  double speechRate = 0.52;
  String aiEndpoint = '';

  final List<CommentaryLine> recentLines = [];

  Future<void> init() async {
    if (_initialized) return;
    try {
      await _tts.awaitSpeakCompletion(false);
      await _tts.setVolume(volume);
      await _tts.setSpeechRate(speechRate);
      await _tts.setLanguage(language.localeCode);
    } catch (_) {}
    _initialized = true;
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
    this.language = CommentaryLanguage.fromCode(languageCode);
    this.selectedIds = selectedIds.isEmpty
        ? CommentaryCatalog.defaultIdsForLanguage(this.language)
        : selectedIds.take(3).toList();
    this.volume = volume.clamp(0.0, 1.0);
    this.speechRate = speed.clamp(0.25, 1.5);
    this.aiEndpoint = aiEndpoint.trim();
  }

  Future<CommentaryLine> announceEvent({
    required CommentaryEventType event,
    required String batsman,
    required int score,
    required int wickets,
    int target = 0,
    String winner = '',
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

    final line = CommentaryLine(
      commentator: speaker,
      text: text,
      timestamp: DateTime.now(),
      usedAiService: usedAi,
    );
    recentLines.insert(0, line);
    if (recentLines.length > 30) recentLines.removeLast();

    if (enabled) {
      await _speakAs(speaker, text);
    }
    return line;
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
    final line = CommentaryLine(
      commentator: incoming,
      text: text,
      timestamp: DateTime.now(),
    );
    recentLines.insert(0, line);
    if (recentLines.length > 30) recentLines.removeLast();

    if (enabled) {
      await _speakAs(incoming, text);
    }
    return line;
  }

  Future<void> previewVoice(CommentatorProfile profile) async {
    await init();
    final line = CommentaryCatalog.previewLine(profile);
    await _speakAs(profile, line);
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> _speakAs(CommentatorProfile profile, String text) async {
    try {
      await _tts.stop();
      await _tts.setLanguage(profile.language.localeCode);
      await _tts.setVolume(volume);
      await _tts.setPitch(profile.pitch.clamp(0.5, 1.8));
      await _tts.setSpeechRate((speechRate + profile.rateDelta).clamp(0.25, 1.35));
      await _tts.speak(text);
    } catch (_) {
      // Fallback safely if TTS engine is missing on a test device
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
