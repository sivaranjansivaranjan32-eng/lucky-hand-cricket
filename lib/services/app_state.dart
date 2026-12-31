import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/firebase_config.dart';
import '../data/commentary_catalog.dart';
import '../models/commentary_models.dart';
import '../models/match_models.dart';
import '../models/series_models.dart';
import '../models/team_models.dart';
import '../models/tournament_models.dart';
import '../models/user_profile.dart';
import 'accessibility_service.dart';
import 'commentary_service.dart';
import 'firebase_auth_service.dart';
import 'firestore_service.dart';
import 'sound_service.dart';

enum AppStage {
  loading,
  auth,
  googleConfirm,
  profileSetup,
  accessibilitySetup,
  dashboard,
}

class AppState extends ChangeNotifier {
  final FirebaseAuthService authService = FirebaseAuthService();
  final FirestoreService firestore = FirestoreService();
  final CommentaryService commentary = CommentaryService();
  final AccessibilityService accessibility = AccessibilityService();
  final DeviceMediaService media = DeviceMediaService();

  AppStage stage = AppStage.loading;
  bool isBusy = false;
  String? errorMessage;

  AuthSession? session;
  PendingGoogleAccount? pendingGoogle;
  UserProfile? profile;
  UserPrivateSettings? privateSettings;

  List<MatchHistoryRecord> matchHistory = [];
  List<CricketTeam> myTeams = [];
  List<BccTournament> myTournaments = [];
  List<SavedSquad> savedSquads = [];
  List<CricketSeries> mySeries = [];
  List<AppNotification> notifications = [];
  String? cloudSyncNotice;

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isRead).length;

  bool get isVisuallyImpaired => privateSettings?.isVisuallyImpaired ?? false;
  double get textScaleFactor => privateSettings?.textScaleFactor ?? 1.0;

  static const String _viPrefKey = 'lhc_vi_mode_local';
  static const String _scalePrefKey = 'lhc_text_scale_local';
  static const String _setupDonePrefix = 'lhc_setup_done_';
  static const String _localProfilePrefix = 'lhc_profile_cache_';
  static const String _localPrivatePrefix = 'lhc_private_cache_';
  static const String _geminiKeyPref = 'lhc_gemini_api_key_local';
  static const String _savedSquadsPref = 'lhc_saved_squads_v1';
  static const String _seriesPref = 'lhc_cricket_series_v1';
  static const String _localTournamentsPref = 'lhc_local_tournaments_v1';

  Future<void> initialize() async {
    stage = AppStage.loading;
    notifyListeners();

    // Wire real Gemini WAV playback & automatic crowd ducking into CommentaryService
    commentary.onPlayWav = media.playGeminiWavBytes;
    commentary.onStopWav = media.stopGeminiVoice;
    commentary.onDuckCrowd = media.duckCrowd;

    final prefs = await SharedPreferences.getInstance();
    final localVi = prefs.getBool(_viPrefKey) ?? false;
    final storedGeminiKey = prefs.getString(_geminiKeyPref) ?? '';
    commentary.setGeminiApiKey(storedGeminiKey);
    _loadLocalCompetitions(prefs);

    accessibility.configure(
      visuallyImpaired: localVi,
      audioFeedback: true,
      sharedSpeak: commentary.speakSystemMessage,
      isCommentarySpeaking: () => commentary.isSpeakingRecently,
    );

    try {
      final restored = await authService.restoreSession();
      if (restored != null) {
        session = restored;
        await _loadUserData();
        final setupDone = prefs.getBool('$_setupDonePrefix${restored.uid}') ?? false;
        if (profile == null) {
          stage = AppStage.profileSetup;
        } else if (!setupDone && privateSettings == null) {
          stage = AppStage.accessibilitySetup;
        } else {
          stage = AppStage.dashboard;
        }
        if (stage == AppStage.dashboard) {
          await refreshDashboardData();
        }
      } else {
        stage = AppStage.auth;
      }
    } catch (_) {
      stage = AppStage.auth;
    }

    if (privateSettings == null) {
      accessibility.configure(visuallyImpaired: localVi, audioFeedback: true);
    }
    notifyListeners();
  }

  /// Stores the user's Gemini API key strictly on this device (never synced to Firestore/Git).
  Future<void> saveGeminiApiKey(String key) async {
    final clean = key.trim();
    commentary.setGeminiApiKey(clean);
    final prefs = await SharedPreferences.getInstance();
    if (clean.isEmpty) {
      await prefs.remove(_geminiKeyPref);
    } else {
      await prefs.setString(_geminiKeyPref, clean);
    }
    notifyListeners();
  }

  void _loadLocalCompetitions(SharedPreferences prefs) {
    final rawSquads = prefs.getString(_savedSquadsPref);
    if (rawSquads != null && rawSquads.isNotEmpty) {
      try {
        final list = jsonDecode(rawSquads) as List;
        savedSquads = list
            .whereType<Map>()
            .map((e) => SavedSquad.fromMap(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {}
    }

    final rawSeries = prefs.getString(_seriesPref);
    if (rawSeries != null && rawSeries.isNotEmpty) {
      try {
        final list = jsonDecode(rawSeries) as List;
        mySeries = list
            .whereType<Map>()
            .map((e) => CricketSeries.fromMap(Map<String, dynamic>.from(e)))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } catch (_) {}
    }

    final rawTour = prefs.getString(_localTournamentsPref);
    if (rawTour != null && rawTour.isNotEmpty) {
      try {
        final list = jsonDecode(rawTour) as List;
        myTournaments = list
            .whereType<Map>()
            .map((e) => BccTournament.fromMap(Map<String, dynamic>.from(e)))
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      } catch (_) {}
    }
  }

  Future<void> saveSquad(SavedSquad squad) async {
    final idx = savedSquads.indexWhere((s) => s.id == squad.id);
    if (idx >= 0) {
      savedSquads[idx] = squad;
    } else {
      savedSquads.insert(0, squad);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _savedSquadsPref,
      jsonEncode(savedSquads.map((e) => e.toMap()).toList()),
    );
    notifyListeners();
  }

  Future<void> deleteSquad(String id) async {
    savedSquads.removeWhere((s) => s.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _savedSquadsPref,
      jsonEncode(savedSquads.map((e) => e.toMap()).toList()),
    );
    notifyListeners();
  }

  Future<void> saveSeries(CricketSeries series) async {
    final idx = mySeries.indexWhere((s) => s.id == series.id);
    if (idx >= 0) {
      mySeries[idx] = series;
    } else {
      mySeries.insert(0, series);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _seriesPref,
      jsonEncode(mySeries.map((e) => e.toMap()).toList()),
    );
    notifyListeners();
  }

  Future<void> deleteSeries(String id) async {
    mySeries.removeWhere((s) => s.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _seriesPref,
      jsonEncode(mySeries.map((e) => e.toMap()).toList()),
    );
    notifyListeners();
  }

  Future<void> _persistLocalTournaments() async {
    final prefs = await SharedPreferences.getInstance();
    final safe = myTournaments
        .map((t) => _jsonSafeMap(t.toMap()))
        .toList();
    await prefs.setString(_localTournamentsPref, jsonEncode(safe));
  }

  Future<String> _validIdToken() async {
    final s = session;
    if (s == null) throw const AuthException('Not signed in.');
    if (s.isExpired) {
      session = await authService.refreshSession(s);
    }
    return session!.idToken;
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  void _setError(Object e) {
    errorMessage = e.toString().replaceFirst('Exception: ', '');
    notifyListeners();
  }

  // ---------------- AUTH FLOW ----------------

  Future<void> startGoogleSignIn() async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final account = await authService.pickGoogleAccount();
      pendingGoogle = account;
      stage = AppStage.googleConfirm;
    } catch (e) {
      _setError(e);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  void cancelGoogleConfirm() {
    pendingGoogle = null;
    stage = AppStage.auth;
    notifyListeners();
  }

  Future<void> confirmGoogleSignIn() async {
    final pending = pendingGoogle;
    if (pending == null) return;
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      session = await authService.completeGoogleSignIn(pending);
      pendingGoogle = null;
      await _afterAuthSuccess();
    } catch (e) {
      _setError(e);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> signInWithEmail(String email, String password) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      session = await authService.signInWithEmail(email: email, password: password);
      await _afterAuthSuccess();
    } catch (e) {
      _setError(e);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      session = await authService.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      await _afterAuthSuccess();
      return true;
    } catch (e) {
      _setError(e);
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<String> sendPasswordReset(String email) async {
    try {
      await authService.sendPasswordReset(email);
      return 'Password reset email sent to $email.';
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> resendVerificationEmail() async {
    try {
      final token = await _validIdToken();
      await authService.sendVerificationEmail(token);
      return 'Verification email sent! Please check your inbox.';
    } catch (e) {
      return e.toString();
    }
  }

  Future<bool> refreshEmailVerified() async {
    try {
      final token = await _validIdToken();
      final info = await authService.lookupAccount(token);
      final verified = info['emailVerified'] == true;
      session = session?.copyWith(emailVerified: verified);
      if (session != null) await authService.saveSession(session!);
      notifyListeners();
      return verified;
    } catch (_) {
      return false;
    }
  }

  Future<void> _afterAuthSuccess() async {
    await _loadUserData();
    final prefs = await SharedPreferences.getInstance();
    final done = prefs.getBool('$_setupDonePrefix${session!.uid}') ?? false;
    if (profile == null) {
      stage = AppStage.profileSetup;
    } else if (!done) {
      stage = AppStage.accessibilitySetup;
    } else {
      stage = AppStage.dashboard;
      await refreshDashboardData();
    }
  }

  Map<String, dynamic> _jsonSafeMap(Map<String, dynamic> m) {
    final out = <String, dynamic>{};
    m.forEach((k, v) {
      if (v is DateTime) {
        out[k] = v.toUtc().toIso8601String();
      } else {
        out[k] = v;
      }
    });
    return out;
  }

  Future<void> _saveLocalProfile(UserProfile p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_localProfilePrefix${p.uid}', jsonEncode(_jsonSafeMap(p.toMap())));
  }

  Future<void> _saveLocalPrivate(UserPrivateSettings ps) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_localPrivatePrefix${ps.uid}', jsonEncode(_jsonSafeMap(ps.toMap())));
  }

  Future<void> completeProfileSetup({
    required String displayName,
    required String avatarId,
  }) async {
    final s = session;
    if (s == null) return;
    isBusy = true;
    errorMessage = null;
    cloudSyncNotice = null;
    notifyListeners();
    try {
      final token = await _validIdToken();
      final now = DateTime.now().toUtc();
      final newProfile = UserProfile(
        uid: s.uid,
        displayName: displayName.trim(),
        avatarId: avatarId,
        role: 'user',
        isOnline: true,
        lastUsernameChangedAt: now,
        createdAt: now,
        updatedAt: now,
      );

      try {
        await firestore.setDocument(
          idToken: token,
          path: 'users/${s.uid}',
          data: newProfile.toMap(),
          serverTimestampFields: ['lastUsernameChangedAt', 'createdAt', 'updatedAt'],
        );
      } on FirestoreException catch (fe) {
        if (fe.statusCode == 403) {
          cloudSyncNotice =
              'Signed in successfully, but cloud Firestore sync is pending security rules deployment.';
        } else {
          cloudSyncNotice = 'Cloud profile sync pending (${fe.message}).';
        }
      } catch (_) {
        cloudSyncNotice = 'Saved profile locally. Cloud sync will retry when online.';
      }

      try {
        await authService.updateDisplayName(token, displayName.trim());
      } catch (_) {}

      profile = newProfile;
      await _saveLocalProfile(newProfile);
      session = s.copyWith(displayName: displayName.trim());
      await authService.saveSession(session!);
      stage = AppStage.accessibilitySetup;
    } catch (e) {
      _setError(e);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> completeAccessibilitySetup({
    required bool visuallyImpaired,
  }) async {
    final s = session;
    if (s == null) return;
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final now = DateTime.now().toUtc();
      final existing = privateSettings;
      final defaultComms = CommentaryCatalog.defaultIdsForLanguage(CommentaryLanguage.tamil);
      final updated = (existing ??
              UserPrivateSettings(
                uid: s.uid,
                email: s.email,
                selectedCommentators: defaultComms,
                updatedAt: now,
              ))
          .copyWith(
        isVisuallyImpaired: visuallyImpaired,
        textScaleFactor: visuallyImpaired ? 1.15 : 1.0,
        audioFeedbackEnabled: true,
        updatedAt: now,
      );

      try {
        final token = await _validIdToken();
        final privPayload = updated.toMap();
        if (!s.emailVerified) privPayload.remove('email');
        await firestore.setDocument(
          idToken: token,
          path: 'users_private/${s.uid}',
          data: privPayload,
          serverTimestampFields: ['updatedAt'],
        );
      } on FirestoreException catch (fe) {
        if (fe.statusCode == 403) {
          cloudSyncNotice =
              'Accessibility saved on this device. Cloud sync awaits email verification / Firestore rules deployment.';
        } else {
          cloudSyncNotice = 'Accessibility saved on this device. Cloud sync pending (${fe.message}).';
        }
      } catch (_) {
        cloudSyncNotice = 'Accessibility saved on this device. Cloud sync will retry when online.';
      }

      privateSettings = updated;
      await _saveLocalPrivate(updated);
      _applyLocalServices();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_viPrefKey, visuallyImpaired);
      await prefs.setDouble(_scalePrefKey, updated.textScaleFactor);
      await prefs.setBool('$_setupDonePrefix${s.uid}', true);

      stage = AppStage.dashboard;
      await refreshDashboardData();
    } catch (e) {
      _setError(e);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await commentary.stop();
    await authService.clearSession();
    session = null;
    profile = null;
    privateSettings = null;
    matchHistory = [];
    myTeams = [];
    myTournaments = [];
    notifications = [];
    cloudSyncNotice = null;
    stage = AppStage.auth;
    notifyListeners();
  }

  // ---------------- LOAD & SYNC DATA ----------------

  Future<void> _loadUserData() async {
    final s = session;
    if (s == null) return;
    final prefs = await SharedPreferences.getInstance();
    final token = await _validIdToken();

    try {
      final pubDoc = await firestore.getDocument(idToken: token, path: 'users/${s.uid}');
      if (pubDoc != null) {
        profile = UserProfile.fromMap(pubDoc.data);
        await _saveLocalProfile(profile!);
        cloudSyncNotice = null;
      }
    } on FirestoreException catch (fe) {
      if (fe.statusCode == 403) {
        cloudSyncNotice =
            'Signed in via Firebase Auth. Cloud Firestore sync is pending security rules deployment.';
      }
    } catch (_) {}

    if (profile == null) {
      final rawProf = prefs.getString('$_localProfilePrefix${s.uid}');
      if (rawProf != null && rawProf.isNotEmpty) {
        try {
          profile = UserProfile.fromMap(jsonDecode(rawProf) as Map<String, dynamic>);
        } catch (_) {}
      }
    }

    try {
      final privDoc =
          await firestore.getDocument(idToken: token, path: 'users_private/${s.uid}');
      if (privDoc != null) {
        privateSettings = UserPrivateSettings.fromMap(privDoc.data);
        await _saveLocalPrivate(privateSettings!);
        _applyLocalServices();
      }
    } catch (_) {}

    if (privateSettings == null) {
      final rawPriv = prefs.getString('$_localPrivatePrefix${s.uid}');
      if (rawPriv != null && rawPriv.isNotEmpty) {
        try {
          privateSettings =
              UserPrivateSettings.fromMap(jsonDecode(rawPriv) as Map<String, dynamic>);
          _applyLocalServices();
        } catch (_) {}
      }
    }
  }

  void _applyLocalServices() {
    final ps = privateSettings;
    if (ps == null) return;
    commentary.applySettings(
      enabled: ps.commentaryEnabled,
      languageCode: ps.commentaryLanguage,
      selectedIds: ps.selectedCommentators,
      volume: ps.commentaryVolume,
      speed: ps.commentarySpeed,
      aiEndpoint: ps.aiCommentaryEndpoint,
    );
    media.configure(
      sfxEnabled: ps.sfxEnabled,
      sfxVolume: ps.sfxVolume,
      audienceEnabled: ps.audienceEnabled,
      audienceVolume: ps.audienceVolume,
      vibrationEnabled: ps.vibrationEnabled,
    );
    accessibility.configure(
      visuallyImpaired: ps.isVisuallyImpaired,
      audioFeedback: ps.audioFeedbackEnabled,
      vibration: ps.vibrationEnabled,
      sharedSpeak: commentary.speakSystemMessage,
      isCommentarySpeaking: () => commentary.isSpeakingRecently,
    );
  }

  Future<void> refreshDashboardData() async {
    if (session == null) return;
    await Future.wait([
      _loadUserData(),
      loadMatchHistory(),
      loadMyTeams(),
      loadMyTournaments(),
      loadNotifications(),
    ]);
    notifyListeners();
  }

  Future<void> loadMatchHistory() async {
    final s = session;
    if (s == null) return;
    try {
      final token = await _validIdToken();
      final docs = await firestore.queryCollection(
        idToken: token,
        collectionId: 'match_history',
        whereField: 'ownerUid',
        whereValue: s.uid,
        limit: 50,
      );
      matchHistory = docs.map((d) => MatchHistoryRecord.fromMap(d.data)).toList()
        ..sort((a, b) => b.playedAt.compareTo(a.playedAt));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadMyTeams() async {
    final s = session;
    if (s == null) return;
    try {
      final token = await _validIdToken();
      final docs = await firestore.queryCollection(
        idToken: token,
        collectionId: 'teams',
        whereField: 'memberIds',
        whereOp: 'ARRAY_CONTAINS',
        whereValue: s.uid,
        limit: 25,
      );
      myTeams = docs.map((d) => CricketTeam.fromMap(d.data)).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadMyTournaments() async {
    final s = session;
    if (s == null) return;
    try {
      final token = await _validIdToken();
      final docs = await firestore.queryCollection(
        idToken: token,
        collectionId: 'tournaments',
        whereField: 'participantUids',
        whereOp: 'ARRAY_CONTAINS',
        whereValue: s.uid,
        limit: 25,
      );
      myTournaments = docs.map((d) => BccTournament.fromMap(d.data)).toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadNotifications() async {
    final s = session;
    if (s == null) return;
    try {
      final token = await _validIdToken();
      final docs = await firestore.queryCollection(
        idToken: token,
        collectionId: 'notifications',
        whereField: 'recipientUid',
        whereValue: s.uid,
        limit: 30,
      );
      notifications = docs.map((d) => AppNotification.fromMap(d.data)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      notifyListeners();
    } catch (_) {}
  }

  // ---------------- PROFILE MANAGEMENT (24H RULE) ----------------

  Future<String?> updateProfile({
    String? newDisplayName,
    String? newAvatarId,
  }) async {
    final p = profile;
    final s = session;
    if (p == null || s == null) return 'Not signed in.';

    final nameChanged = newDisplayName != null &&
        newDisplayName.trim().isNotEmpty &&
        newDisplayName.trim() != p.displayName;

    if (nameChanged && !p.canChangeUsername) {
      final rem = p.usernameChangeCooldownRemaining;
      return 'You can change your username again after the 24-hour waiting period. '
          'Remaining: ${_formatDuration(rem)}.';
    }

    try {
      final token = await _validIdToken();
      final payload = <String, dynamic>{
        if (nameChanged) 'displayName': newDisplayName.trim(),
        if (newAvatarId != null) 'avatarId': newAvatarId,
      };
      if (payload.isEmpty) return null;

      await firestore.updateDocument(
        idToken: token,
        path: 'users/${s.uid}',
        data: payload,
        serverTimestampFields: [
          'updatedAt',
          if (nameChanged) 'lastUsernameChangedAt',
        ],
      );
      if (nameChanged) {
        try {
          await authService.updateDisplayName(token, newDisplayName.trim());
        } catch (_) {}
      }
      await _loadUserData();
      notifyListeners();
      return null;
    } on FirestoreException catch (e) {
      if (e.statusCode == 403) {
        return 'Backend rejected this change: You can change your username again after the 24-hour waiting period.';
      }
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final sec = d.inSeconds.remainder(60);
    return '${h.toString().padLeft(2, '0')}h ${m.toString().padLeft(2, '0')}m ${sec.toString().padLeft(2, '0')}s';
  }

  // ---------------- SETTINGS ----------------

  Future<void> savePrivateSettings(UserPrivateSettings updated) async {
    privateSettings = updated;
    _applyLocalServices();
    notifyListeners();

    await _saveLocalPrivate(updated);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_viPrefKey, updated.isVisuallyImpaired);
    await prefs.setDouble(_scalePrefKey, updated.textScaleFactor);

    final s = session;
    if (s == null) return;
    try {
      final token = await _validIdToken();
      final payload = updated.toMap();
      if (!s.emailVerified) payload.remove('email');
      await firestore.setDocument(
        idToken: token,
        path: 'users_private/${s.uid}',
        data: payload,
        serverTimestampFields: ['updatedAt'],
      );
    } catch (_) {}
  }

  Future<void> blockUser(String targetUid) async {
    final ps = privateSettings;
    if (ps == null || targetUid.isEmpty) return;
    if (ps.blockedUserIds.contains(targetUid)) return;
    await savePrivateSettings(
      ps.copyWith(blockedUserIds: [...ps.blockedUserIds, targetUid]),
    );
  }

  Future<String?> reportUser({
    required String reportedUid,
    required String matchId,
    required String reason,
  }) async {
    final s = session;
    if (s == null) return 'Sign in required.';
    try {
      final token = await _validIdToken();
      final id = 'rep_${DateTime.now().millisecondsSinceEpoch}_${_shortRand()}';
      await firestore.setDocument(
        idToken: token,
        path: 'reports/$id',
        data: {
          'reportId': id,
          'reporterUid': s.uid,
          'reportedUid': reportedUid,
          'matchId': matchId,
          'reason': reason.trim().substring(0, min(reason.trim().length, 290)),
          'createdAt': DateTime.now().toUtc(),
        },
        createOnly: true,
        serverTimestampFields: ['createdAt'],
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ---------------- RECORD COMPLETED MATCH STATS ----------------

  /// Saves an immutable match history record (deterministic ID prevents duplicates!)
  /// and updates career statistics in Firestore.
  Future<void> recordCompletedMatch({
    required String matchId,
    required GameMode mode,
    required String opponentName,
    required String result, // 'won' | 'lost' | 'tied'
    required int runsScored,
    required int fours,
    required int sixes,
    required int wicketsTaken,
    required int ballsFaced,
    required int opponentScore,
    required String oversPlayed,
    String tournamentName = '',
  }) async {
    final s = session;
    final p = profile;
    if (s == null || p == null) return;

    final recordId = '${matchId}_${s.uid}';
    final record = MatchHistoryRecord(
      recordId: recordId,
      ownerUid: s.uid,
      matchId: matchId,
      mode: mode.key,
      opponentName: opponentName,
      result: result,
      runsScored: runsScored,
      fours: fours,
      sixes: sixes,
      wicketsTaken: wicketsTaken,
      ballsFaced: ballsFaced,
      opponentScore: opponentScore,
      oversPlayed: oversPlayed,
      tournamentName: tournamentName,
      playedAt: DateTime.now().toUtc(),
    );

    try {
      final token = await _validIdToken();
      // Deterministic doc ID with createOnly guarantees no duplicate stats!
      await firestore.setDocument(
        idToken: token,
        path: 'match_history/$recordId',
        data: record.toMap(),
        createOnly: true,
        serverTimestampFields: ['playedAt'],
      );

      final isFifty = runsScored >= 50 && runsScored < 100 ? 1 : 0;
      final isHundred = runsScored >= 100 ? 1 : 0;

      final updatedStats = {
        'matchesPlayed': p.matchesPlayed + 1,
        'matchesWon': p.matchesWon + (result == 'won' ? 1 : 0),
        'matchesLost': p.matchesLost + (result == 'lost' ? 1 : 0),
        'runsScored': p.runsScored + runsScored,
        'fours': p.fours + fours,
        'sixes': p.sixes + sixes,
        'fifties': p.fifties + isFifty,
        'hundreds': p.hundreds + isHundred,
        'wickets': p.wickets + wicketsTaken,
        'highestScore': max(p.highestScore, runsScored),
      };

      await firestore.updateDocument(
        idToken: token,
        path: 'users/${s.uid}',
        data: updatedStats,
        serverTimestampFields: ['updatedAt'],
      );

      profile = p.copyWith(
        matchesPlayed: updatedStats['matchesPlayed'],
        matchesWon: updatedStats['matchesWon'],
        matchesLost: updatedStats['matchesLost'],
        runsScored: updatedStats['runsScored'],
        fours: updatedStats['fours'],
        sixes: updatedStats['sixes'],
        fifties: updatedStats['fifties'],
        hundreds: updatedStats['hundreds'],
        wickets: updatedStats['wickets'],
        highestScore: updatedStats['highestScore'],
      );
      await _saveLocalProfile(profile!);
      matchHistory.insert(0, record);
      notifyListeners();
    } on FirestoreException catch (e) {
      // 409 ALREADY_EXISTS means this match was already recorded safely.
      if (e.statusCode == 409) return;
      // If cloud rules aren't active yet, preserve real played stats locally with notice.
      if (e.statusCode == 403 && !matchHistory.any((r) => r.recordId == recordId)) {
        final isFifty = runsScored >= 50 && runsScored < 100 ? 1 : 0;
        final isHundred = runsScored >= 100 ? 1 : 0;
        profile = p.copyWith(
          matchesPlayed: p.matchesPlayed + 1,
          matchesWon: p.matchesWon + (result == 'won' ? 1 : 0),
          matchesLost: p.matchesLost + (result == 'lost' ? 1 : 0),
          runsScored: p.runsScored + runsScored,
          fours: p.fours + fours,
          sixes: p.sixes + sixes,
          fifties: p.fifties + isFifty,
          hundreds: p.hundreds + isHundred,
          wickets: p.wickets + wicketsTaken,
          highestScore: max(p.highestScore, runsScored),
        );
        await _saveLocalProfile(profile!);
        matchHistory.insert(0, record);
        cloudSyncNotice = 'Match stats saved locally. Deploy Firestore rules to sync across devices.';
        notifyListeners();
      } else {
        errorMessage = e.friendlyMessage;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> awardBadges(List<String> badges) async {
    final p = profile;
    final s = session;
    if (p == null || s == null || badges.isEmpty) return;

    final updated = Map<String, int>.from(p.earnedBadges);
    for (final b in badges) {
      updated[b] = (updated[b] ?? 0) + 1;
    }
    profile = p.copyWith(earnedBadges: updated);
    await _saveLocalProfile(profile!);
    notifyListeners();

    try {
      final token = await _validIdToken();
      await firestore.updateDocument(
        idToken: token,
        path: 'users/${s.uid}',
        data: {'earnedBadges': updated},
        serverTimestampFields: ['updatedAt'],
      );
    } catch (_) {}
  }

  // ---------------- ONLINE 1V1 & TEAM ROOM MATCHMAKING & SYNC ----------------

  String _inviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(8, (_) => chars[r.nextInt(chars.length)]).join();
  }

  String _shortRand() =>
      base64Url.encode(List.generate(6, (_) => Random().nextInt(256))).replaceAll('=', '');

  Future<OnlineMatch> createOnlineMatch({
    required GameMode mode,
    int totalOvers = 2,
    int totalWickets = 3,
    int playersPerTeam = 1,
    String teamAId = '',
    String teamBId = '',
    String teamAName = '',
    String teamBName = '',
    String tournamentId = '',
  }) async {
    final s = session;
    final p = profile;
    if (s == null || p == null) {
      throw const AuthException('Please sign in first before creating a room.');
    }
    final token = await _validIdToken();
    final matchId = 'match_${DateTime.now().millisecondsSinceEpoch}_${_shortRand()}';
    final inviteCode = _inviteCode();
    final now = DateTime.now().toUtc();
    final isTeam = mode == GameMode.teamVTeam || playersPerTeam > 1;
    final effectivePlayersPerTeam = isTeam ? playersPerTeam.clamp(2, 11) : 1;

    final match = OnlineMatch(
      matchId: matchId,
      mode: mode.key,
      status: 'waiting',
      inviteCode: inviteCode,
      isPublic: true,
      hostUid: s.uid,
      hostName: p.displayName,
      hostAvatarId: p.avatarId,
      guestUid: '',
      guestName: '',
      guestAvatarId: '',
      totalOvers: totalOvers,
      totalWickets: totalWickets,
      playersPerTeam: effectivePlayersPerTeam,
      hostMove: -1,
      guestMove: -1,
      participantIds: [s.uid],
      joinedPlayers: [
        RoomParticipant(
          uid: s.uid,
          name: p.displayName,
          avatarId: p.avatarId,
          team: isTeam ? '' : 'A',
          role: 'Captain',
        ),
      ],
      captainAUid: s.uid,
      teamAId: teamAId,
      teamBId: teamBId,
      teamAName: teamAName.isEmpty ? '${p.displayName} XI' : teamAName,
      teamBName: teamBName,
      tournamentId: tournamentId,
      createdAt: now,
      updatedAt: now,
    );

    final docBase =
        'projects/${FirebaseConfig.projectId}/databases/${FirebaseConfig.databaseId}/documents';
    final matchData = Map<String, dynamic>.from(match.toMap())
      ..remove('createdAt')
      ..remove('updatedAt');
    await firestore.commitBatch(
      idToken: token,
      writes: [
        {
          'update': {
            'name': '$docBase/matches/$matchId',
            'fields': FirestoreService.encodeFields(matchData),
          },
          'updateTransforms': [
            {'fieldPath': 'createdAt', 'setToServerValue': 'REQUEST_TIME'},
            {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
          ],
          'currentDocument': {'exists': false},
        },
        {
          'update': {
            'name': '$docBase/match_invites/$inviteCode',
            'fields': FirestoreService.encodeFields({
              'inviteCode': inviteCode,
              'matchId': matchId,
              'hostUid': s.uid,
              'hostName': p.displayName,
              'totalOvers': totalOvers,
              'totalWickets': totalWickets,
              'mode': mode.key,
              'matchCreatedAt': now,
            }),
          },
          'updateTransforms': [
            {'fieldPath': 'matchCreatedAt', 'setToServerValue': 'REQUEST_TIME'},
            {'fieldPath': 'createdAt', 'setToServerValue': 'REQUEST_TIME'},
          ],
          'currentDocument': {'exists': false},
        },
      ],
    );
    return match;
  }

  /// Queries real live public waiting rooms from Firestore using compositeFilter
  /// (status == 'waiting' AND isPublic == true) so allow list rules pass cleanly.
  Future<List<OnlineMatch>> findWaitingMatches({String? modeFilter}) async {
    final token = await _validIdToken();
    final docs = await firestore.queryCollection(
      idToken: token,
      collectionId: 'matches',
      whereField: 'status',
      whereValue: 'waiting',
      additionalFilters: [
        {'field': 'isPublic', 'value': true},
      ],
      limit: 40,
    );
    final myUid = session?.uid ?? '';
    final list = docs
        .map((d) => OnlineMatch.fromMap(d.data, updateTime: d.updateTime))
        .where((m) {
          if (m.isExpired) return false;
          if (m.status != 'waiting') return false;
          if (modeFilter != null && m.mode != modeFilter) return false;
          if (!m.isTeamMatch && m.guestUid.isNotEmpty) return false;
          if (!m.isTeamMatch && m.hostUid == myUid) return false;
          if (m.isTeamMatch && m.participantIds.length >= m.maxParticipants) return false;
          return true;
        })
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Looks up a room via direct match_invites/{code} read (never lists private matches).
  Future<OnlineMatch?> findMatchByInviteCode(String code) async {
    final token = await _validIdToken();
    final upper = code.trim().toUpperCase();
    final inviteDoc = await firestore.getDocument(
      idToken: token,
      path: 'match_invites/$upper',
    );
    if (inviteDoc == null) return null;
    final matchId = '${inviteDoc.data['matchId'] ?? ''}';
    if (matchId.isEmpty) return null;
    final m = await fetchMatch(matchId);
    if (m == null || m.status == 'abandoned') return null;
    return m;
  }

  /// Joins an open 1v1 room and transitions it to 'ready' so the host receives
  /// an immediate update and can start the match cleanly.
  Future<OnlineMatch> joinOnlineMatch(OnlineMatch match) async {
    final s = session!;
    final p = profile!;
    final token = await _validIdToken();
    final participants = {...match.participantIds, s.uid}.toList();
    final updatedPlayers = [
      ...match.joinedPlayers.where((e) => e.uid != s.uid),
      RoomParticipant(
        uid: s.uid,
        name: p.displayName,
        avatarId: p.avatarId,
        team: 'B',
        role: 'Captain',
      ),
    ];

    await firestore.updateDocument(
      idToken: token,
      path: 'matches/${match.matchId}',
      data: {
        'guestUid': s.uid,
        'guestName': p.displayName,
        'guestAvatarId': p.avatarId,
        'participantIds': participants,
        'joinedPlayers': updatedPlayers.map((e) => e.toMap()).toList(),
        'captainBUid': s.uid,
        'status': 'ready',
        'lastBallEvent': '${p.displayName} joined the room! Waiting for host to start.',
      },
      serverTimestampFields: ['updatedAt'],
      expectedUpdateTime: match.updateTime,
    );
    final refreshed = await fetchMatch(match.matchId);
    return refreshed ?? match;
  }

  /// Adds an authenticated player to the Team Match eligible participants pool.
  /// Players are NOT auto-selected into the squad — the captain selects manually.
  Future<OnlineMatch> joinTeamMatchRoom(OnlineMatch match) async {
    final s = session!;
    final p = profile!;
    final token = await _validIdToken();
    if (match.participantIds.contains(s.uid)) return match;
    final participants = {...match.participantIds, s.uid}.toList();
    final updatedPlayers = [
      ...match.joinedPlayers.where((e) => e.uid != s.uid),
      RoomParticipant(
        uid: s.uid,
        name: p.displayName,
        avatarId: p.avatarId,
        team: '',
        role: 'Player',
      ),
    ];
    await firestore.updateDocument(
      idToken: token,
      path: 'matches/${match.matchId}',
      data: {
        'participantIds': participants,
        'joinedPlayers': updatedPlayers.map((e) => e.toMap()).toList(),
        'lastBallEvent': '${p.displayName} joined the player pool. Captain will select the squad.',
      },
      serverTimestampFields: ['updatedAt'],
      expectedUpdateTime: match.updateTime,
    );
    final refreshed = await fetchMatch(match.matchId);
    return refreshed ?? match;
  }

  /// Saves manual captain squad selections, roles, and confirmation status.
  Future<OnlineMatch> updateTeamMatchSquad({
    required OnlineMatch match,
    required List<String> selectedTeamAUids,
    required List<String> selectedTeamBUids,
    required List<RoomParticipant> updatedParticipants,
    required String captainAUid,
    required String captainBUid,
    required bool squadConfirmedA,
    required bool squadConfirmedB,
    String? teamBName,
  }) async {
    final token = await _validIdToken();
    final effectiveGuestUid =
        captainBUid.isNotEmpty && captainBUid != match.hostUid
            ? captainBUid
            : (selectedTeamBUids.isNotEmpty ? selectedTeamBUids.first : '');
    final status = (squadConfirmedA &&
            selectedTeamAUids.length == match.playersPerTeam &&
            (!match.isTeamMatch || selectedTeamAUids.isNotEmpty))
        ? 'ready'
        : 'waiting';
    final data = <String, dynamic>{
      'selectedTeamAUids': selectedTeamAUids,
      'selectedTeamBUids': selectedTeamBUids,
      'joinedPlayers': updatedParticipants.map((e) => e.toMap()).toList(),
      'captainAUid': captainAUid,
      'captainBUid': effectiveGuestUid,
      'guestUid': effectiveGuestUid,
      'squadConfirmedA': squadConfirmedA,
      'squadConfirmedB': squadConfirmedB,
      'status': status,
      if (teamBName != null && teamBName.trim().isNotEmpty) 'teamBName': teamBName.trim(),
      'lastBallEvent': squadConfirmedA
          ? 'Squad confirmed (${selectedTeamAUids.length}/${match.playersPerTeam} players). Ready to start!'
          : 'Captain updated player selection (${selectedTeamAUids.length}/${match.playersPerTeam}).',
    };
    await firestore.updateDocument(
      idToken: token,
      path: 'matches/${match.matchId}',
      data: data,
      serverTimestampFields: ['updatedAt'],
    );
    final refreshed = await fetchMatch(match.matchId);
    return refreshed ?? match;
  }

  /// Host-only transition from 'ready' -> 'toss' using deterministic immutable seed
  /// (createdAt % 2) so the host cannot rig the coin flip.
  Future<void> startMatchByHost(OnlineMatch match) async {
    final s = session!;
    if (match.hostUid != s.uid) {
      throw const AuthException('Only the room host can start the match.');
    }
    final opponentUid = match.guestUid.isNotEmpty
        ? match.guestUid
        : (match.selectedTeamBUids.isNotEmpty
            ? match.selectedTeamBUids.first
            : '');
    final evenSeed = match.createdAt.toUtc().millisecondsSinceEpoch % 2 == 0;
    final tossWinner = (opponentUid.isNotEmpty && !evenSeed)
        ? opponentUid
        : match.hostUid;
    final tossName = tossWinner == match.hostUid
        ? match.hostName
        : (match.guestName.isNotEmpty ? match.guestName : 'Opponent');
    await updateMatchFields(match.matchId, {
      'status': 'toss',
      'tossWinnerUid': tossWinner,
      'hostMove': -1,
      'guestMove': -1,
      'lastBallEvent': 'Match started! $tossName won the toss.',
    });
  }

  Future<void> cancelOnlineMatch(OnlineMatch match) async {
    final s = session;
    if (s == null || match.hostUid != s.uid) return;
    final token = await _validIdToken();
    try {
      if (match.status == 'waiting') {
        await firestore.deleteDocument(idToken: token, path: 'matches/${match.matchId}');
      } else {
        await updateMatchFields(match.matchId, {
          'status': 'abandoned',
          'lastBallEvent': 'Room closed by host.',
        });
      }
    } catch (_) {
      await updateMatchFields(match.matchId, {
        'status': 'abandoned',
        'lastBallEvent': 'Room closed by host.',
      });
    }
  }

  Future<OnlineMatch?> fetchMatch(String matchId) async {
    final token = await _validIdToken();
    final doc = await firestore.getDocument(idToken: token, path: 'matches/$matchId');
    if (doc == null) return null;
    return OnlineMatch.fromMap(doc.data, updateTime: doc.updateTime);
  }

  Future<void> updateMatchFields(
    String matchId,
    Map<String, dynamic> fields, {
    String? expectedUpdateTime,
  }) async {
    final token = await _validIdToken();
    await firestore.updateDocument(
      idToken: token,
      path: 'matches/$matchId',
      data: fields,
      serverTimestampFields: ['updatedAt'],
      expectedUpdateTime: expectedUpdateTime,
    );
  }

  // ---------------- IN-GAME & TEAM CHAT ----------------

  Future<List<ChatMessage>> fetchMessages(String parentPath) async {
    final token = await _validIdToken();
    final docs = await firestore.queryCollection(
      idToken: token,
      collectionId: 'messages',
      parentDocumentPath: parentPath,
      limit: 50,
    );
    return docs.map((d) => ChatMessage.fromMap(d.data)).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<void> sendMessage(String parentPath, String text) async {
    final s = session!;
    final p = profile!;
    final token = await _validIdToken();
    final msgId = 'msg_${DateTime.now().millisecondsSinceEpoch}_${_shortRand()}';
    await firestore.setDocument(
      idToken: token,
      path: '$parentPath/messages/$msgId',
      data: {
        'messageId': msgId,
        'senderUid': s.uid,
        'senderName': p.displayName,
        'text': text.trim(),
        'isSystem': false,
        'createdAt': DateTime.now().toUtc(),
      },
      createOnly: true,
      serverTimestampFields: ['createdAt'],
    );
  }

  // ---------------- TEAMS ----------------

  Future<CricketTeam> createTeam({
    required String name,
    required String logoId,
  }) async {
    final s = session!;
    final p = profile!;
    final token = await _validIdToken();
    final teamId = 'team_${DateTime.now().millisecondsSinceEpoch}_${_shortRand()}';
    final now = DateTime.now().toUtc();
    final team = CricketTeam(
      teamId: teamId,
      name: name.trim(),
      logoId: logoId,
      ownerUid: s.uid,
      captainUid: s.uid,
      inviteCode: _inviteCode(),
      memberIds: [s.uid],
      memberNames: {s.uid: p.displayName},
      createdAt: now,
      updatedAt: now,
    );
    await firestore.setDocument(
      idToken: token,
      path: 'teams/$teamId',
      data: team.toMap(),
      createOnly: true,
      serverTimestampFields: ['createdAt', 'updatedAt'],
    );
    await firestore.setDocument(
      idToken: token,
      path: 'team_invites/${team.inviteCode}',
      data: {
        'inviteCode': team.inviteCode,
        'teamId': teamId,
        'ownerUid': s.uid,
        'teamName': team.name,
        'createdAt': now,
      },
      createOnly: true,
      serverTimestampFields: ['createdAt'],
    );
    myTeams.insert(0, team);
    notifyListeners();
    return team;
  }

  Future<String?> joinTeamByCode(String code) async {
    final s = session!;
    final p = profile!;
    try {
      final token = await _validIdToken();
      final upperCode = code.trim().toUpperCase();
      final inviteDoc = await firestore.getDocument(
        idToken: token,
        path: 'team_invites/$upperCode',
      );
      if (inviteDoc == null) {
        return 'No team found with invite code "$upperCode".';
      }
      final teamId = '${inviteDoc.data['teamId'] ?? ''}';
      if (teamId.isEmpty) {
        return 'Invalid invite code "$upperCode".';
      }
      // Note: Direct team reads are restricted to members for privacy.
      // Invite-verified join uses Firestore field transform when authorized by backend.
      final teamName = '${inviteDoc.data['teamName'] ?? 'Team'}';
      final teamDoc = await firestore.getDocument(
        idToken: token,
        path: 'teams/$teamId',
      );
      if (teamDoc != null) {
        final team = CricketTeam.fromMap(teamDoc.data);
        if (team.memberIds.contains(s.uid)) {
          return 'You are already in ${team.name}.';
        }
        final updatedMembers = [...team.memberIds, s.uid];
        final updatedNames = Map<String, String>.from(team.memberNames)
          ..[s.uid] = p.displayName;
        await firestore.updateDocument(
          idToken: token,
          path: 'teams/$teamId',
          data: {
            'memberIds': updatedMembers,
            'memberNames': updatedNames,
          },
          serverTimestampFields: ['updatedAt'],
        );
        await loadMyTeams();
        return null;
      }
      return 'Invite verified for $teamName. Ask the team owner to approve or share the team via a Cloud Function join endpoint (see BACKEND_SETUP.md).';
    } on FirestoreException catch (e) {
      if (e.statusCode == 403) {
        return 'Invite code found, waiting for team owner approval (member-only privacy rules active).';
      }
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> setTeamCaptain(CricketTeam team, String newCaptainUid) async {
    final token = await _validIdToken();
    await firestore.updateDocument(
      idToken: token,
      path: 'teams/${team.teamId}',
      data: {'captainUid': newCaptainUid},
      serverTimestampFields: ['updatedAt'],
    );
    await loadMyTeams();
  }

  // ---------------- TOURNAMENTS (BCC + TEAM) ----------------

  Future<BccTournament> saveTournament(BccTournament tournament) async {
    final existsLocally =
        myTournaments.any((t) => t.tournamentId == tournament.tournamentId);
    final idx = myTournaments.indexWhere((t) => t.tournamentId == tournament.tournamentId);
    if (idx >= 0) {
      myTournaments[idx] = tournament;
    } else {
      myTournaments.insert(0, tournament);
    }
    await _persistLocalTournaments();
    notifyListeners();

    try {
      final token = await _validIdToken();
      if (existsLocally) {
        await firestore.updateDocument(
          idToken: token,
          path: 'tournaments/${tournament.tournamentId}',
          data: {
            'status': tournament.status,
            'teams': tournament.teams.map((e) => e.toMap()).toList(),
            'fixtures': tournament.fixtures.map((e) => e.toMap()).toList(),
            'standings': tournament.standings.map((e) => e.toMap()).toList(),
            'winnerTeamName': tournament.winnerTeamName,
            'participantUids': tournament.participantUids,
          },
          serverTimestampFields: ['updatedAt'],
        );
      } else {
        await firestore.setDocument(
          idToken: token,
          path: 'tournaments/${tournament.tournamentId}',
          data: tournament.toMap(),
          createOnly: true,
          serverTimestampFields: ['createdAt', 'updatedAt'],
        );
      }
    } catch (_) {
      cloudSyncNotice = 'Tournament saved on this device. Cloud sync awaits network / Firestore rules.';
      notifyListeners();
    }
    return tournament;
  }

  // ---------------- NOTIFICATIONS ----------------

  Future<void> markNotificationRead(AppNotification n, {String? newStatus}) async {
    final token = await _validIdToken();
    await firestore.updateDocument(
      idToken: token,
      path: 'notifications/${n.notificationId}',
      data: {
        'isRead': true,
        if (newStatus != null) 'status': newStatus,
      },
    );
    await loadNotifications();
  }
}
