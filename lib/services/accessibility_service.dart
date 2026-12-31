import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

class AccessibilityService {
  bool isVisuallyImpaired = false;
  bool audioFeedbackEnabled = true;
  bool vibrationEnabled = true;
  Future<void> Function(String text)? _sharedSpeak;
  bool Function()? _isCommentarySpeaking;

  void configure({
    required bool visuallyImpaired,
    required bool audioFeedback,
    bool vibration = true,
    Future<void> Function(String text)? sharedSpeak,
    bool Function()? isCommentarySpeaking,
  }) {
    isVisuallyImpaired = visuallyImpaired;
    audioFeedbackEnabled = audioFeedback;
    vibrationEnabled = vibration;
    if (sharedSpeak != null) _sharedSpeak = sharedSpeak;
    if (isCommentarySpeaking != null) _isCommentarySpeaking = isCommentarySpeaking;
  }

  /// Announces events for TalkBack screen readers.
  /// Shares the single TTS engine with CommentaryService and respects active
  /// commentary so spoken commentary is never cut off mid-sentence.
  Future<void> announce(
    BuildContext? context,
    String message, {
    bool forceSpeak = false,
    bool allowDuringCommentary = false,
  }) async {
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

    final busyWithCommentary = _isCommentarySpeaking?.call() == true;
    if (((isVisuallyImpaired && audioFeedbackEnabled) || forceSpeak) &&
        (allowDuringCommentary || !busyWithCommentary)) {
      try {
        if (_sharedSpeak != null) {
          await _sharedSpeak!(message);
        }
      } catch (_) {}
    }
  }

  void hapticTap() {
    if (vibrationEnabled) HapticFeedback.selectionClick();
  }

  void hapticBoundary() {
    if (vibrationEnabled) HapticFeedback.mediumImpact();
  }

  void hapticWicket() {
    if (vibrationEnabled) HapticFeedback.heavyImpact();
  }
}
