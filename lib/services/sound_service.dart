import 'package:flutter/services.dart';

/// Native Android bridge for cricket sound effects, online stadium crowd audio,
/// vibration waveforms, Downloads saving, PDF scorecard generation, and sharing.
class DeviceMediaService {
  static const MethodChannel _channel = MethodChannel('lucky_hand_cricket/device');

  bool sfxEnabled = true;
  bool audienceEnabled = true;
  bool vibrationEnabled = true;
  double sfxVolume = 0.85;
  double audienceVolume = 0.40;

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

  Future<void> playBallDelivery() async {
    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': 'ball_delivery', 'volume': sfxVolume * 0.7});
    }
  }

  Future<void> playBatHit() async {
    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': 'bat_hit', 'volume': sfxVolume * 0.85});
    }
  }

  Future<void> playDotDefense() async {
    if (sfxEnabled && sfxVolume > 0.01) {
      await _invoke('playSound', {'name': 'dot_defense', 'volume': sfxVolume * 0.65});
    }
  }

  Future<void> playBoundaryFour({bool onlineCrowd = false}) async {
    final vol = onlineCrowd ? ((sfxVolume + audienceVolume) * 0.5) : sfxVolume;
    if ((sfxEnabled || (onlineCrowd && audienceEnabled)) && vol > 0.01) {
      await _invoke('playSound', {'name': 'boundary_four', 'volume': vol.clamp(0.0, 1.0)});
    }
  }

  Future<void> playBoundarySix({bool onlineCrowd = false}) async {
    final vol = onlineCrowd ? ((sfxVolume + audienceVolume) * 0.55) : sfxVolume;
    if ((sfxEnabled || (onlineCrowd && audienceEnabled)) && vol > 0.01) {
      await _invoke('playSound', {'name': 'boundary_six', 'volume': vol.clamp(0.0, 1.0)});
    }
  }

  Future<void> playWicket({bool onlineCrowd = false}) async {
    final vol = onlineCrowd ? ((sfxVolume + audienceVolume) * 0.55) : sfxVolume;
    if ((sfxEnabled || (onlineCrowd && audienceEnabled)) && vol > 0.01) {
      await _invoke('playSound', {'name': 'wicket', 'volume': vol.clamp(0.0, 1.0)});
    }
  }

  Future<void> playMatchWin() async {
    if ((sfxEnabled || audienceEnabled) && (sfxVolume > 0.01 || audienceVolume > 0.01)) {
      final vol = ((sfxVolume * 0.5) + (audienceVolume * 0.5)).clamp(0.2, 1.0);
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

  Future<void> startOnlineCrowd() async {
    if (audienceEnabled && audienceVolume > 0.01) {
      await _invoke('startCrowd', {'volume': audienceVolume * 0.45});
    }
  }

  Future<void> _setCrowdVolume(double vol) async {
    await _invoke('setCrowdVolume', {'volume': vol.clamp(0.0, 1.0) * 0.45});
  }

  Future<void> stopOnlineCrowd() async {
    await _invoke('stopCrowd');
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
