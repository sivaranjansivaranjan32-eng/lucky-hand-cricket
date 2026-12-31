import 'package:flutter/services.dart';

/// Native Android bridge for:
/// - Context-aware realistic cricket bat-and-ball sound effects (by batter/bowler picks)
/// - Dynamic non-verbal stadium audience atmosphere (four, six, wicket, escalating consecutive boundaries)
/// - Smooth crowd ducking while Gemini AI commentary speaks
/// - Real Gemini TTS WAV playback (24 kHz PCM wrapped in WAV)
/// - Vibration waveforms, Downloads saving, PDF generation, and Android share sheet
class DeviceMediaService {
  static const MethodChannel _channel = MethodChannel('lucky_hand_cricket/device');

  bool sfxEnabled = true;
  bool audienceEnabled = true;
  bool vibrationEnabled = true;
  double sfxVolume = 0.85;
  double audienceVolume = 0.55;
  String _lastDeliveryKey = '';

  void configure({
    required bool sfxEnabled,
    required double sfxVolume,
    required bool audienceEnabled,
    required double audienceVolume,
    required bool vibrationEnabled,
  }) {
    this.sfxEnabled = sfxEnabled;
    this.sfxVolume = sfxVolume.clamp(0.0, 1.0);
    this.audienceEnabled = audienceEnabled;
    this.audienceVolume = audienceVolume.clamp(0.0, 1.0);
    this.vibrationEnabled = vibrationEnabled;
    _setCrowdVolume(audienceEnabled ? audienceVolume : 0.0);
  }

  Future<void> _invoke(String method, [Map<String, dynamic>? args]) async {
    try {
      await _channel.invokeMethod(method, args);
    } catch (_) {
      // Safe no-op in unit tests / unsupported platforms
    }
  }

  /// Selects the exact bat-and-ball sound effect & stadium crowd reaction
  /// from the actual batting/bowling number pair and match momentum.
  static ({String batSound, String crowdSound, double crowdGain}) classifyDeliveryAudio({
    required int batterPick,
    required int bowlerPick,
    required int runs,
    required bool isWicket,
    required bool isSpecialFive,
    required int consecutiveBoundaries,
    required bool isPressure,
    int wicketSeed = 0,
  }) {
    if (isWicket) {
      final catchOut = wicketSeed.isOdd;
      return (
        batSound: catchOut ? 'catch_taken' : 'wicket_stumps',
        crowdSound: 'crowd_wicket',
        crowdGain: isPressure ? 1.0 : 0.88,
      );
    }
    if (isSpecialFive) {
      return (
        batSound: 'shot_special_five',
        crowdSound: consecutiveBoundaries >= 1 || isPressure ? 'crowd_excited' : 'crowd_six',
        crowdGain: 1.0,
      );
    }
    if (runs == 6) {
      final intense = consecutiveBoundaries >= 2 || isPressure;
      return (
        batSound: 'shot_six_power',
        crowdSound: intense ? 'crowd_excited' : 'crowd_six',
        crowdGain: intense ? 1.0 : 0.92,
      );
    }
    if (runs == 4) {
      final intense = consecutiveBoundaries >= 2 || isPressure;
      return (
        batSound: 'shot_four_crisp',
        crowdSound: intense ? 'crowd_excited' : 'crowd_four',
        crowdGain: intense ? 0.98 : 0.80,
      );
    }
    if (runs == 0) {
      // Bowler 1/2/3 vs Batter 0 -> solid defense; Bowler 4/6 vs Batter 0 -> beat/miss
      return (
        batSound: bowlerPick >= 4 ? 'shot_missed' : 'shot_defense',
        crowdSound: bowlerPick >= 4 ? 'crowd_appeal' : '',
        crowdGain: 0.45,
      );
    }
    if (runs == 1) {
      final edged = (batterPick == 1 && bowlerPick >= 4);
      return (
        batSound: edged ? 'shot_edge' : 'shot_weak_mistimed',
        crowdSound: '',
        crowdGain: 0.0,
      );
    }
    // 2 or 3 runs — fast clean contact
    return (
      batSound: 'shot_clean_hit',
      crowdSound: runs == 3 && isPressure ? 'crowd_four' : '',
      crowdGain: 0.45,
    );
  }

  /// Synchronizes delivery, bat-and-ball contact, and dynamic non-verbal stadium crowd reaction.
  /// Deduplicates by [eventKey] so no sound ever fires twice for the same delivery.
  Future<void> playDeliverySequence({
    required String eventKey,
    required int batterPick,
    required int bowlerPick,
    required int runs,
    required bool isWicket,
    required bool isSpecialFive,
    required int consecutiveBoundaries,
    required bool isPressure,
    int wicketSeed = 0,
  }) async {
    if (eventKey.isNotEmpty && eventKey == _lastDeliveryKey) return;
    _lastDeliveryKey = eventKey;

    final plan = classifyDeliveryAudio(
      batterPick: batterPick,
      bowlerPick: bowlerPick,
      runs: runs,
      isWicket: isWicket,
      isSpecialFive: isSpecialFive,
      consecutiveBoundaries: consecutiveBoundaries,
      isPressure: isPressure,
      wicketSeed: wicketSeed,
    );

    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': plan.batSound, 'volume': sfxVolume});
    }
    if (audienceEnabled && audienceVolume > 0.01 && plan.crowdSound.isNotEmpty) {
      final vol = (audienceVolume * plan.crowdGain).clamp(0.0, 1.0);
      Future<void>.delayed(const Duration(milliseconds: 110), () {
        _invoke('playSound', {'name': plan.crowdSound, 'volume': vol});
      });
    }
  }

  Future<void> playBallDelivery() async {
    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': 'ball_delivery', 'volume': sfxVolume * 0.72});
    }
  }

  Future<void> playBallBounce() async {
    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': 'ball_bounce', 'volume': sfxVolume * 0.65});
    }
  }

  Future<void> playCoinFlip() async {
    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': 'coin_flip', 'volume': sfxVolume * 0.85});
    }
  }

  Future<void> playCrowdPreview(String name) async {
    if (audienceEnabled && audienceVolume > 0.01) {
      await _invoke('playSound', {'name': name, 'volume': audienceVolume});
    }
  }

  Future<void> playSfxPreview(String name) async {
    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': name, 'volume': sfxVolume});
    }
  }

  Future<void> playMatchWin() async {
    if ((sfxEnabled || audienceEnabled) && (sfxVolume > 0.01 || audienceVolume > 0.01)) {
      final vol = ((sfxVolume * 0.4) + (audienceVolume * 0.6)).clamp(0.25, 1.0);
      await _invoke('playSound', {'name': 'match_win', 'volume': vol});
    }
  }

  Future<void> playMatchStart() async {
    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': 'match_start', 'volume': sfxVolume * 0.75});
    }
  }

  Future<void> playRoomJoin() async {
    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': 'room_join', 'volume': sfxVolume * 0.8});
    }
  }

  Future<void> startStadiumCrowd() async {
    if (audienceEnabled && audienceVolume > 0.01) {
      await _invoke('startCrowd', {'volume': audienceVolume * 0.34});
    }
  }

  Future<void> _setCrowdVolume(double vol) async {
    await _invoke('setCrowdVolume', {'volume': vol.clamp(0.0, 1.0) * 0.34});
  }

  Future<void> duckCrowd(bool ducked) async {
    await _invoke('duckCrowd', {'ducked': ducked});
  }

  Future<void> stopStadiumCrowd() async {
    await _invoke('stopCrowd');
  }

  // Backward-compatible aliases
  Future<void> startOnlineCrowd() => startStadiumCrowd();
  Future<void> stopOnlineCrowd() => stopStadiumCrowd();

  /// Plays real Gemini TTS synthesized WAV bytes natively via Android MediaPlayer.
  Future<bool> playGeminiWavBytes({
    required Uint8List bytes,
    required double volume,
    required String cacheKey,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('playWavBytes', {
        'bytes': bytes,
        'volume': volume.clamp(0.0, 1.0),
        'cacheKey': cacheKey,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopGeminiVoice() async {
    await _invoke('stopVoice');
  }

  Future<void> vibrate(String pattern) async {
    if (!vibrationEnabled) return;
    await _invoke('vibrate', {'pattern': pattern});
  }

  Future<String> saveFileToDownloads({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    final res = await _channel.invokeMethod<String>('saveFile', {
      'fileName': fileName,
      'mimeType': mimeType,
      'bytes': bytes,
    });
    return res ?? 'Downloads/$fileName';
  }

  Future<Uint8List> generateScorecardPdf({
    required String title,
    required String subtitle,
    required List<String> lines,
    Uint8List? logoBytes,
  }) async {
    final res = await _channel.invokeMethod<Uint8List>('generateScorecardPdf', {
      'title': title,
      'subtitle': subtitle,
      'lines': lines,
      'logoBytes': logoBytes,
    });
    if (res == null || res.isEmpty) {
      throw Exception('PDF generation returned empty data.');
    }
    return res;
  }

  Future<void> shareFile({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    required String text,
    required String subject,
  }) async {
    await _channel.invokeMethod('shareFile', {
      'fileName': fileName,
      'mimeType': mimeType,
      'bytes': bytes,
      'text': text,
      'subject': subject,
    });
  }

  Future<void> shareText({
    required String text,
    required String subject,
  }) async {
    await _channel.invokeMethod('shareText', {
      'text': text,
      'subject': subject,
    });
  }
}
