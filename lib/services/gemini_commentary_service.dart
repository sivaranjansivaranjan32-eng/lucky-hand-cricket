import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/commentary_models.dart';

class GeminiTtsResult {
  final Uint8List wavBytes;
  final String voiceName;
  final String modelUsed;
  const GeminiTtsResult({
    required this.wavBytes,
    required this.voiceName,
    required this.modelUsed,
  });
}

/// Real Gemini API client for situation-aware cricket commentary text generation
/// (`gemini-2.5-flash`) and expressive prebuilt AI voice synthesis
/// (`gemini-2.5-flash-preview-tts` / `gemini-3.1-flash-tts-preview`).
///
/// NOTE: Never hardcode API keys into source code or public APKs. Users supply
/// their own Gemini API key in More -> Commentary & Audio Settings (saved locally).
class GeminiCommentaryService {
  static const String _base = 'https://generativelanguage.googleapis.com/v1beta/models';
  static const String textModel = 'gemini-2.5-flash';
  static const List<String> ttsModels = [
    'gemini-2.5-flash-preview-tts',
    'gemini-3.1-flash-tts-preview',
  ];

  // Lightweight in-memory LRU-like cache for instant repeat / preview audio playback
  final Map<String, Uint8List> _audioCache = {};
  final List<String> _recentLines = [];
  String lastError = '';
  String lastModelUsed = '';

  /// Wraps raw 16-bit signed mono PCM (default 24 kHz from Gemini TTS) into a valid WAV file.
  static Uint8List wrapPcmAsWav(Uint8List pcmBytes, {int sampleRate = 24000, int channels = 1}) {
    final byteRate = sampleRate * channels * 2;
    final blockAlign = channels * 2;
    final dataLen = pcmBytes.length;
    final totalLen = 36 + dataLen;
    final header = ByteData(44);
    void writeStr(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        header.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeStr(0, 'RIFF');
    header.setUint32(4, totalLen, Endian.little);
    writeStr(8, 'WAVE');
    writeStr(12, 'fmt ');
    header.setUint32(16, 16, Endian.little); // PCM chunk size
    header.setUint16(20, 1, Endian.little); // PCM format = 1
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, 16, Endian.little); // bits per sample
    writeStr(36, 'data');
    header.setUint32(40, dataLen, Endian.little);

    final out = Uint8List(44 + dataLen);
    out.setAll(0, header.buffer.asUint8List());
    out.setAll(44, pcmBytes);
    return out;
  }

  static int _parseSampleRate(String mimeType) {
    final m = RegExp(r'rate=(\d+)').firstMatch(mimeType);
    if (m != null) {
      final v = int.tryParse(m.group(1)!);
      if (v != null && v >= 8000 && v <= 48000) return v;
    }
    return 24000;
  }

  /// Generates creative, match-aware, accurate commentary in the selected language.
  Future<String?> generateCommentaryLine({
    required String apiKey,
    required CommentatorProfile commentator,
    required MatchCommentaryContext ctx,
    String coHostName = '',
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      lastError = 'No Gemini API key configured.';
      return null;
    }

    final occasion = ctx.occasionNote.isNotEmpty
        ? ctx.occasionNote
        : MatchCommentaryContext.detectOccasion(DateTime.now());
    final avoidList = _recentLines.take(6).join(' | ');

    final situation = StringBuffer()
      ..writeln('Language: ${commentator.language.englishName} (${commentator.language.nativeName}). Use natural spoken ${commentator.language.englishName} script.')
      ..writeln('Commentator persona: ${commentator.name} (${commentator.genderLabel}) — ${commentator.style}. ${commentator.personaPrompt}')
      ..writeln(coHostName.isNotEmpty ? 'Broadcast partner: $coHostName.' : '')
      ..writeln('Event: ${ctx.event.name}')
      ..writeln('Batsman: ${ctx.batsman} | Bowler: ${ctx.bowler}')
      ..writeln('Exact delivery: Batsman picked ${ctx.batterPick}, Bowler picked ${ctx.bowlerPick}, Wicket=${ctx.isWicket}, Runs=${ctx.runsOnBall}${ctx.isSpecialFive ? " (special bonus 5: bowler 6 vs batter 0!)" : ""}')
      ..writeln('Exact score: ${ctx.score}/${ctx.wickets} in ${ctx.oversFormatted}/${ctx.totalOvers} overs (Innings ${ctx.innings})')
      ..writeln(ctx.target > 0
          ? 'Chase: Target ${ctx.target}, need ${ctx.runsNeeded} off ${ctx.ballsRemaining} balls (RRR ${ctx.requiredRunRate.toStringAsFixed(1)}).'
          : 'Setting first-innings total.')
      ..writeln(ctx.consecutiveBoundaries >= 2 ? 'Momentum: ${ctx.consecutiveBoundaries} consecutive boundaries! Stadium erupting!' : '')
      ..writeln(ctx.consecutiveWickets >= 2 ? 'Momentum: ${ctx.consecutiveWickets} consecutive wickets! Hat-trick threat!' : '')
      ..writeln(ctx.isFinalOver ? 'Crunch time: Final over of the innings!' : '')
      ..writeln(ctx.isLastBall ? 'DRAMATIC LAST BALL!' : '')
      ..writeln(ctx.recentOutcomes.isNotEmpty ? 'Recent balls: ${ctx.recentOutcomes.join(", ")}' : '')
      ..writeln(ctx.winner.isNotEmpty ? 'Final winner: ${ctx.winner}' : '')
      ..writeln(occasion.isNotEmpty ? 'Special date/occasion you may weave in naturally on big moments: $occasion' : '')
      ..writeln(avoidList.isNotEmpty ? 'Do NOT repeat these recent lines: $avoidList' : '');

    final prompt = '''
You are a thrilling live cricket broadcast commentator for Lucky Hand Cricket.
Write ONLY 1 or 2 short, expressive spoken sentences (max 28 words total) reacting to the exact ball below.
RULES:
- NEVER contradict the exact score, wickets, overs, runs, or player names.
- Zero markdown, zero emojis, zero quotes, zero speaker labels.
- Sound like a real live TV/radio broadcast with genuine emotion and variety.

$situation''';

    final uri = Uri.parse('$_base/$textModel:generateContent');
    try {
      final res = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': key,
            },
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.95,
                'maxOutputTokens': 110,
              },
            }),
          )
          .timeout(const Duration(seconds: 7));

      if (res.statusCode != 200) {
        lastError = 'Gemini text HTTP ${res.statusCode}: ${_shortErr(res.body)}';
        return null;
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final candidates = body['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) return null;
      final parts = candidates.first['content']?['parts'] as List?;
      if (parts == null || parts.isEmpty) return null;
      final text = parts.first['text']?.toString().trim() ?? '';
      if (text.isEmpty) return null;

      final clean = text.replaceAll('"', '').replaceAll('*', '').trim();
      _recentLines.insert(0, clean);
      if (_recentLines.length > 10) _recentLines.removeLast();
      lastError = '';
      lastModelUsed = textModel;
      return clean;
    } catch (e) {
      lastError = 'Gemini text error: $e';
      return null;
    }
  }

  /// Synthesizes expressive AI speech WAV bytes via Gemini TTS preview models.
  /// Important: preview TTS models reject `systemInstruction` (HTTP 400), so direction
  /// is kept inline inside `contents`, and temperature stays at default (1.0).
  Future<GeminiTtsResult?> synthesizeVoiceWav({
    required String apiKey,
    required CommentatorProfile commentator,
    required String spokenText,
    bool excited = false,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty || spokenText.trim().isEmpty) return null;

    final cacheKey = '${commentator.geminiVoiceName}|${commentator.language.code}|${excited ? 1 : 0}|$spokenText';
    final cached = _audioCache[cacheKey];
    if (cached != null) {
      return GeminiTtsResult(
        wavBytes: cached,
        voiceName: commentator.geminiVoiceName,
        modelUsed: lastModelUsed.isEmpty ? ttsModels.first : lastModelUsed,
      );
    }

    final mood = excited
        ? 'Speak with electric live cricket stadium excitement and rising passion'
        : 'Speak naturally like a seasoned live cricket broadcaster';
    final inlinePrompt =
        '$mood (${commentator.language.englishName}, ${commentator.style}):\n$spokenText';

    for (final model in ttsModels) {
      try {
        final uri = Uri.parse('$_base/$model:generateContent');
        final res = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': key,
              },
              body: jsonEncode({
                'contents': [
                  {
                    'parts': [
                      {'text': inlinePrompt}
                    ]
                  }
                ],
                'generationConfig': {
                  'responseModalities': ['AUDIO'],
                  'speechConfig': {
                    'voiceConfig': {
                      'prebuiltVoiceConfig': {
                        'voiceName': commentator.geminiVoiceName,
                      }
                    }
                  }
                },
              }),
            )
            .timeout(const Duration(seconds: 12));

        if (res.statusCode != 200) {
          lastError = 'Gemini TTS ($model) HTTP ${res.statusCode}: ${_shortErr(res.body)}';
          continue;
        }
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final candidates = body['candidates'] as List?;
        if (candidates == null || candidates.isEmpty) continue;
        final parts = candidates.first['content']?['parts'] as List?;
        if (parts == null) continue;
        for (final part in parts) {
          if (part is Map && part['inlineData'] is Map) {
            final inline = part['inlineData'] as Map;
            final b64 = inline['data']?.toString() ?? '';
            final mime = inline['mimeType']?.toString() ?? 'audio/L16;codec=pcm;rate=24000';
            if (b64.isEmpty) continue;
            final raw = base64Decode(b64);
            final wav = mime.contains('wav')
                ? raw
                : wrapPcmAsWav(raw, sampleRate: _parseSampleRate(mime));
            _audioCache[cacheKey] = wav;
            if (_audioCache.length > 24) {
              _audioCache.remove(_audioCache.keys.first);
            }
            lastError = '';
            lastModelUsed = model;
            return GeminiTtsResult(
              wavBytes: wav,
              voiceName: commentator.geminiVoiceName,
              modelUsed: model,
            );
          }
        }
      } catch (e) {
        lastError = 'Gemini TTS ($model) error: $e';
      }
    }
    return null;
  }

  String _shortErr(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map && j['error'] is Map) {
        return '${j['error']['message'] ?? body}'.substring(0, 120.clamp(0, '${j['error']['message'] ?? body}'.length));
      }
    } catch (_) {}
    return body.length > 120 ? body.substring(0, 120) : body;
  }
}
