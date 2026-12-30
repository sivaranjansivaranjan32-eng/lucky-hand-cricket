import 'dart:convert';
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

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: FirebaseConfig.googleServerClientId,
  );

  String _mapAuthError(String code) {
    switch (code) {
      case 'EMAIL_EXISTS':
        return 'This email is already registered. Please sign in instead.';
      case 'EMAIL_NOT_FOUND':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Invalid email or password. Please check and try again.';
      case 'INVALID_PASSWORD':
        return 'Incorrect password. Please try again or reset your password.';
      case 'INVALID_EMAIL':
        return 'Please enter a valid email address.';
      case 'WEAK_PASSWORD':
        return 'Password must be at least 6 characters long.';
      case 'USER_DISABLED':
        return 'This account has been disabled.';
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'OPERATION_NOT_ALLOWED':
        return 'This sign-in method is not enabled in Firebase Authentication.';
      default:
        if (code.startsWith('WEAK_PASSWORD')) {
          return 'Password must be at least 6 characters long.';
        }
        return code.replaceAll('_', ' ');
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
      await _googleSignIn.signOut();
      final account = await _googleSignIn.signIn();
      if (account == null) {
        throw const AuthException('Google account selection was cancelled.');
      }
      final auth = await account.authentication;
      if ((auth.idToken == null || auth.idToken!.isEmpty) &&
          (auth.accessToken == null || auth.accessToken!.isEmpty)) {
        throw const AuthException(
          'Google returned no authentication token. Please ensure this app\'s SHA-1 fingerprint is registered in Firebase/Google Cloud Console.',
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
    } catch (e) {
      throw AuthException(
        'Google Sign-In could not complete on this device. '
        'If using a test APK, register the device/build SHA-1 in Google Cloud Console (see BACKEND_SETUP.md), '
        'or continue with Email Sign-In. Details: $e',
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

    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'postBody': postBody,
        'requestUri': 'http://localhost',
        'returnIdpCredential': true,
        'returnSecureToken': true,
      }),
    );

    final body = jsonDecode(res.body) as Map<String, dynamic>;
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
      emailVerified: body['emailVerified'] == true || true,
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
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      }),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      final errCode = (body['error']?['message'] ?? 'SIGN_UP_FAILED').toString();
      throw AuthException(_mapAuthError(errCode));
    }

    final expiresIn = int.tryParse('${body['expiresIn']}') ?? 3600;
    var session = AuthSession(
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
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      }),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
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
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'requestType': 'VERIFY_EMAIL',
        'idToken': idToken,
      }),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw AuthException(_mapAuthError('${body['error']?['message'] ?? 'Failed to send verification email.'}'));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    final uri = Uri.parse(
      '${FirebaseConfig.identityToolkitBase}/accounts:sendOobCode?key=${FirebaseConfig.apiKey}',
    );
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'requestType': 'PASSWORD_RESET',
        'email': email.trim(),
      }),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw AuthException(_mapAuthError('${body['error']?['message'] ?? 'Could not send reset email.'}'));
    }
  }

  Future<Map<String, dynamic>> lookupAccount(String idToken) async {
    final uri = Uri.parse(
      '${FirebaseConfig.identityToolkitBase}/accounts:lookup?key=${FirebaseConfig.apiKey}',
    );
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'idToken': idToken}),
    );
    if (res.statusCode != 200) {
      throw const AuthException('Could not refresh account verification status.');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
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
    await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'idToken': idToken,
        'displayName': displayName,
        'returnSecureToken': false,
      }),
    );
  }

  Future<AuthSession> refreshSession(AuthSession session) async {
    final uri = Uri.parse(
      '${FirebaseConfig.secureTokenBase}/token?key=${FirebaseConfig.apiKey}',
    );
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'refresh_token',
        'refresh_token': session.refreshToken,
      },
    );
    if (res.statusCode != 200) {
      throw const AuthException('Session expired. Please sign in again.');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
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
