import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/firebase_config.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
  @override
  String toString() => message;
}

class AuthSession {
  final String uid;
  final String email;
  final String displayName;
  final String idToken;
  final String refreshToken;
  final DateTime expiresAt;
  final bool emailVerified;
  final String provider; // 'google' | 'email'

  const AuthSession({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.idToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.emailVerified,
    required this.provider,
  });

  bool get isExpired =>
      DateTime.now().toUtc().isAfter(expiresAt.subtract(const Duration(minutes: 2)));

  AuthSession copyWith({
    String? displayName,
    String? idToken,
    String? refreshToken,
    DateTime? expiresAt,
    bool? emailVerified,
  }) =>
      AuthSession(
        uid: uid,
        email: email,
        displayName: displayName ?? this.displayName,
        idToken: idToken ?? this.idToken,
        refreshToken: refreshToken ?? this.refreshToken,
        expiresAt: expiresAt ?? this.expiresAt,
        emailVerified: emailVerified ?? this.emailVerified,
        provider: provider,
      );

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'idToken': idToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toIso8601String(),
        'emailVerified': emailVerified,
        'provider': provider,
      };

  factory AuthSession.fromJson(Map<String, dynamic> j) => AuthSession(
        uid: '${j['uid'] ?? ''}',
        email: '${j['email'] ?? ''}',
        displayName: '${j['displayName'] ?? ''}',
        idToken: '${j['idToken'] ?? ''}',
        refreshToken: '${j['refreshToken'] ?? ''}',
        expiresAt: DateTime.tryParse('${j['expiresAt']}')?.toUtc() ??
            DateTime.now().toUtc().add(const Duration(minutes: 55)),
        emailVerified: j['emailVerified'] == true,
        provider: '${j['provider'] ?? 'email'}',
      );
}

class PendingGoogleAccount {
  final String email;
  final String displayName;
  final String idToken;
  final String accessToken;

  const PendingGoogleAccount({
    required this.email,
    required this.displayName,
    required this.idToken,
    required this.accessToken,
  });
}

class FirebaseAuthService {
  static const String _sessionKey = 'lhc_auth_session_v1';
  static const Duration _timeout = Duration(seconds: 20);

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: FirebaseConfig.googleServerClientId,
  );

  String _mapAuthError(String code) {
    final upper = code.toUpperCase();
    if (upper.startsWith('WEAK_PASSWORD')) {
      return 'Password must be at least 6 characters long.';
    }
    switch (upper) {
      case 'EMAIL_EXISTS':
        return 'This email is already registered. Please sign in instead.';
      case 'EMAIL_NOT_FOUND':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Invalid email or password. Please check and try again.';
      case 'INVALID_PASSWORD':
        return 'Incorrect password. Please try again or reset your password.';
      case 'INVALID_EMAIL':
        return 'Please enter a valid email address.';
      case 'USER_DISABLED':
        return 'This account has been disabled.';
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'OPERATION_NOT_ALLOWED':
        return 'This sign-in method is not enabled in Firebase Authentication.';
      case 'INVALID_IDP_RESPONSE':
        return 'Google sign-in token expired or was invalid. Please select your Google account again.';
      case 'INVALID_REQ_TYPE':
        return 'Authentication request configuration error. Please try again.';
      case 'NETWORK_ERROR':
        return 'No internet connection. Please check your mobile data or Wi-Fi and try again.';
      default:
        return code.replaceAll('_', ' ');
    }
  }

  Map<String, dynamic> _safeJson(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return const {};
  }

  Future<http.Response> _postJson(Uri uri, Map<String, dynamic> payload) async {
    try {
      return await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const AuthException(
        'Connection timed out. Please check your internet connection and try again.',
      );
    } catch (e) {
      throw AuthException(
        'Network error while connecting to Firebase Authentication: $e',
      );
    }
  }

  Future<AuthSession?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final session = AuthSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (session.uid.isEmpty || session.refreshToken.isEmpty) return null;
      if (session.isExpired) {
        return await refreshSession(session);
      }
      return session;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(AuthSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }

  /// Step 1 of Google Sign-In: Open official Google account picker and return account details
  /// so the app can display the confirmation screen before exchanging with Firebase.
  Future<PendingGoogleAccount> pickGoogleAccount() async {
    try {
      // Clear any previous selection safely; never let signOut block opening the picker.
      try {
        await _googleSignIn.signOut();
      } catch (_) {}

      final account = await _googleSignIn.signIn();
      if (account == null) {
        throw const AuthException('Google account selection was cancelled.');
      }
      final auth = await account.authentication;
      if ((auth.idToken == null || auth.idToken!.isEmpty) &&
          (auth.accessToken == null || auth.accessToken!.isEmpty)) {
        throw const AuthException(
          'Google returned no authentication token. Please verify Google Play Services is updated and try again, or sign in with Email.',
        );
      }
      return PendingGoogleAccount(
        email: account.email,
        displayName: account.displayName ?? account.email.split('@').first,
        idToken: auth.idToken ?? '',
        accessToken: auth.accessToken ?? '',
      );
    } on AuthException {
      rethrow;
    } on PlatformException catch (e) {
      final msg = '${e.code}: ${e.message ?? ''}';
      if (e.code == 'sign_in_canceled') {
        throw const AuthException('Google account selection was cancelled.');
      }
      if (msg.contains('ApiException: 10') || msg.contains('DEVELOPER_ERROR')) {
        throw const AuthException(
          'Google Sign-In configuration mismatch (code 10). '
          'Ensure this APK\'s SHA-1 certificate matches Firebase Console (see BACKEND_SETUP.md), '
          'or continue with Email Sign-In.',
        );
      }
      if (msg.contains('ApiException: 7') || msg.contains('network_error')) {
        throw const AuthException(
          'Network error during Google Sign-In. Please check your internet connection and try again.',
        );
      }
      if (msg.contains('ApiException: 12500')) {
        throw const AuthException(
          'Google Sign-In failed on Google Play Services (code 12500). '
          'Please update Google Play Services or sign in with Email.',
        );
      }
      throw AuthException('Google Sign-In error ($msg). Please try again or use Email Sign-In.');
    } catch (e) {
      throw AuthException(
        'Google Sign-In error: $e. Please try again or continue with Email Sign-In.',
      );
    }
  }

  /// Step 2 of Google Sign-In: Exchange verified Google token with Firebase Auth.
  Future<AuthSession> completeGoogleSignIn(PendingGoogleAccount pending) async {
    final uri = Uri.parse(
      '${FirebaseConfig.identityToolkitBase}/accounts:signInWithIdp?key=${FirebaseConfig.apiKey}',
    );
    final postBody = pending.idToken.isNotEmpty
        ? 'id_token=${Uri.encodeQueryComponent(pending.idToken)}&providerId=google.com'
        : 'access_token=${Uri.encodeQueryComponent(pending.accessToken)}&providerId=google.com';

    final res = await _postJson(uri, {
      'postBody': postBody,
      'requestUri': 'https://${FirebaseConfig.authDomain}/__/auth/handler',
      'returnIdpCredential': true,
      'returnSecureToken': true,
    });

    final body = _safeJson(res.body);
    if (res.statusCode != 200) {
      final errCode = (body['error']?['message'] ?? 'GOOGLE_SIGN_IN_FAILED').toString();
      throw AuthException(_mapAuthError(errCode));
    }

    final expiresIn = int.tryParse('${body['expiresIn']}') ?? 3600;
    final session = AuthSession(
      uid: '${body['localId']}',
      email: '${body['email'] ?? pending.email}',
      displayName: '${body['displayName'] ?? pending.displayName}',
      idToken: '${body['idToken']}',
      refreshToken: '${body['refreshToken']}',
      expiresAt: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
      emailVerified: body['emailVerified'] == true,
      provider: 'google',
    );
    await saveSession(session);
    return session;
  }

  Future<AuthSession> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final uri = Uri.parse(
      '${FirebaseConfig.identityToolkitBase}/accounts:signUp?key=${FirebaseConfig.apiKey}',
    );
    final res = await _postJson(uri, {
      'email': email.trim(),
      'password': password,
      'returnSecureToken': true,
    });
    final body = _safeJson(res.body);
    if (res.statusCode != 200) {
      final errCode = (body['error']?['message'] ?? 'SIGN_UP_FAILED').toString();
      throw AuthException(_mapAuthError(errCode));
    }

    final expiresIn = int.tryParse('${body['expiresIn']}') ?? 3600;
    final session = AuthSession(
      uid: '${body['localId']}',
      email: '${body['email'] ?? email.trim()}',
      displayName: displayName.trim(),
      idToken: '${body['idToken']}',
      refreshToken: '${body['refreshToken']}',
      expiresAt: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
      emailVerified: false,
      provider: 'email',
    );

    if (displayName.trim().isNotEmpty) {
      try {
        await updateDisplayName(session.idToken, displayName.trim());
      } catch (_) {}
    }
    try {
      await sendVerificationEmail(session.idToken);
    } catch (_) {}

    await saveSession(session);
    return session;
  }

  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse(
      '${FirebaseConfig.identityToolkitBase}/accounts:signInWithPassword?key=${FirebaseConfig.apiKey}',
    );
    final res = await _postJson(uri, {
      'email': email.trim(),
      'password': password,
      'returnSecureToken': true,
    });
    final body = _safeJson(res.body);
    if (res.statusCode != 200) {
      final errCode = (body['error']?['message'] ?? 'SIGN_IN_FAILED').toString();
      throw AuthException(_mapAuthError(errCode));
    }

    final expiresIn = int.tryParse('${body['expiresIn']}') ?? 3600;
    final idToken = '${body['idToken']}';
    bool verified = false;
    String dispName = '${body['displayName'] ?? ''}';
    try {
      final lookup = await lookupAccount(idToken);
      verified = lookup['emailVerified'] == true;
      if (dispName.isEmpty) dispName = '${lookup['displayName'] ?? ''}';
    } catch (_) {}

    final session = AuthSession(
      uid: '${body['localId']}',
      email: '${body['email'] ?? email.trim()}',
      displayName: dispName.isEmpty ? email.trim().split('@').first : dispName,
      idToken: idToken,
      refreshToken: '${body['refreshToken']}',
      expiresAt: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
      emailVerified: verified,
      provider: 'email',
    );
    await saveSession(session);
    return session;
  }

  Future<void> sendVerificationEmail(String idToken) async {
    final uri = Uri.parse(
      '${FirebaseConfig.identityToolkitBase}/accounts:sendOobCode?key=${FirebaseConfig.apiKey}',
    );
    final res = await _postJson(uri, {
      'requestType': 'VERIFY_EMAIL',
      'idToken': idToken,
    });
    if (res.statusCode != 200) {
      final body = _safeJson(res.body);
      throw AuthException(
        _mapAuthError('${body['error']?['message'] ?? 'Failed to send verification email.'}'),
      );
    }
  }

  Future<void> sendPasswordReset(String email) async {
    final uri = Uri.parse(
      '${FirebaseConfig.identityToolkitBase}/accounts:sendOobCode?key=${FirebaseConfig.apiKey}',
    );
    final res = await _postJson(uri, {
      'requestType': 'PASSWORD_RESET',
      'email': email.trim(),
    });
    if (res.statusCode != 200) {
      final body = _safeJson(res.body);
      throw AuthException(
        _mapAuthError('${body['error']?['message'] ?? 'Could not send reset email.'}'),
      );
    }
  }

  Future<Map<String, dynamic>> lookupAccount(String idToken) async {
    final uri = Uri.parse(
      '${FirebaseConfig.identityToolkitBase}/accounts:lookup?key=${FirebaseConfig.apiKey}',
    );
    final res = await _postJson(uri, {'idToken': idToken});
    if (res.statusCode != 200) {
      throw const AuthException('Could not refresh account verification status.');
    }
    final body = _safeJson(res.body);
    final users = body['users'] as List?;
    if (users == null || users.isEmpty) {
      throw const AuthException('Account not found.');
    }
    return Map<String, dynamic>.from(users.first as Map);
  }

  Future<void> updateDisplayName(String idToken, String displayName) async {
    final uri = Uri.parse(
      '${FirebaseConfig.identityToolkitBase}/accounts:update?key=${FirebaseConfig.apiKey}',
    );
    await _postJson(uri, {
      'idToken': idToken,
      'displayName': displayName,
      'returnSecureToken': false,
    });
  }

  Future<AuthSession> refreshSession(AuthSession session) async {
    final uri = Uri.parse(
      '${FirebaseConfig.secureTokenBase}/token?key=${FirebaseConfig.apiKey}',
    );
    final http.Response res;
    try {
      res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'grant_type': 'refresh_token',
              'refresh_token': session.refreshToken,
            },
          )
          .timeout(_timeout);
    } catch (_) {
      throw const AuthException('Unable to refresh session. Please check your internet connection.');
    }
    if (res.statusCode != 200) {
      throw const AuthException('Session expired. Please sign in again.');
    }
    final body = _safeJson(res.body);
    final expiresIn = int.tryParse('${body['expires_in']}') ?? 3600;
    final updated = session.copyWith(
      idToken: '${body['id_token']}',
      refreshToken: '${body['refresh_token'] ?? session.refreshToken}',
      expiresAt: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
    );
    await saveSession(updated);
    return updated;
  }
}
