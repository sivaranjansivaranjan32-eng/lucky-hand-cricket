import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

class AccessibilityService {
  final FlutterTts _tts = FlutterTts();
  bool isVisuallyImpaired = false;
  bool audioFeedbackEnabled = true;

  void configure({
    required bool visuallyImpaired,
    required bool audioFeedback,
  }) {
    isVisuallyImpaired = visuallyImpaired;
    audioFeedbackEnabled = audioFeedback;
  }

  /// Announces game events for TalkBack screen readers and optional spoken cue.
  Future<void> announce(BuildContext? context, String message, {bool forceSpeak = false}) async {
    if (context != null) {
      try {
        final view = View.maybeOf(context);
        if (view != null) {
          SemanticsService.sendAnnouncement(
            view,
            message,
            TextDirection.ltr,
          );
        }
      } catch (_) {}
    }

    if ((isVisuallyImpaired && audioFeedbackEnabled) || forceSpeak) {
      try {
        await _tts.setLanguage('en-IN');
        await _tts.setSpeechRate(0.5);
        await _tts.speak(message);
      } catch (_) {}
    }
  }

  void hapticTap() {
    if (audioFeedbackEnabled) HapticFeedback.selectionClick();
  }

  void hapticBoundary() {
    if (audioFeedbackEnabled) HapticFeedback.mediumImpact();
  }

  void hapticWicket() {
    if (audioFeedbackEnabled) HapticFeedback.heavyImpact();
  }
}
