import 'dart:async';
import 'dart:convert';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/googleapis_auth.dart' as gapis;
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/auth_user.dart';

/// Contract for authentication operations in Vidha.
abstract class AuthService {
  /// Initializes the authentication subsystem.
  Future<void> initialize();

  /// Returns the cached authenticated user, if any.
  AuthUser? get currentUser;

  /// Checks for an existing active session without prompting the user.
  Future<AuthUser?> checkCurrentUser();

  /// Starts an interactive Google sign-in flow.
  Future<AuthUser> signInWithGoogle();

  /// Signs the user out from Google and Firebase.
  Future<void> signOut();

  /// Obtains an authenticated [gapis.AuthClient] scoped for Google Drive AppData.
  Future<gapis.AuthClient?> getDriveAuthClient();
}

/// Production implementation of [AuthService] using `google_sign_in` and `firebase_auth`.
class GoogleAuthService implements AuthService {
  final GoogleSignIn _googleSignIn;
  AuthUser? _currentUser;
  GoogleSignInAccount? _googleAccount;
  bool _initialized = false;

  /// The scopes required for Vidha: AppData private cloud sync and user identity.
  static const List<String> driveScopes = [
    drive.DriveApi.driveAppdataScope,
  ];

  /// Web Client ID from google-services.json for CredentialManager on Android.
  static const String serverClientId =
      '392990192143-sm1jn93dcf5ul4t2hutqs66ptb4la69l.apps.googleusercontent.com';

  GoogleAuthService({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await _googleSignIn.initialize(
        serverClientId: serverClientId,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('GoogleAuthService initialization notice: $e');
    }
  }

  static const String _userPrefKey = 'auth_persisted_user_v1';

  Future<void> _saveUserToPrefs(AuthUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userPrefKey, jsonEncode(user.toJson()));
    } catch (e) {
      debugPrint('Failed to save user session to preferences: $e');
    }
  }

  Future<void> _clearUserFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userPrefKey);
    } catch (e) {
      debugPrint('Failed to clear user session from preferences: $e');
    }
  }

  @override
  Future<AuthUser?> checkCurrentUser() async {
    if (_currentUser != null) return _currentUser;

    // 1. SharedPreferences cached user session checked FIRST for instant startup persistence
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_userPrefKey);
      if (raw != null && raw.trim().isNotEmpty) {
        _currentUser = AuthUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        unawaited(_silentBackgroundRefresh());
        return _currentUser;
      }
    } catch (e) {
      debugPrint('Prefs session restore notice: $e');
    }

    // 2. Persistent Firebase Auth check
    try {
      if (Firebase.apps.isNotEmpty) {
        final fbUser = fb.FirebaseAuth.instance.currentUser;
        if (fbUser != null) {
          _currentUser = AuthUser(
            id: fbUser.uid,
            email: fbUser.email ?? '',
            displayName: fbUser.displayName,
            photoUrl: fbUser.photoURL,
          );
          await _saveUserToPrefs(_currentUser!);
          unawaited(_silentBackgroundRefresh());
          return _currentUser;
        }
      }
    } catch (e) {
      debugPrint('Firebase Auth check notice: $e');
    }

    // 3. Silent Google Credential Manager check
    await initialize();
    try {
      final attemptFuture = _googleSignIn.attemptLightweightAuthentication();
      final account = attemptFuture != null ? await attemptFuture : null;
      if (account != null) {
        _googleAccount = account;
        _currentUser = _mapAccount(account);
        await _saveUserToPrefs(_currentUser!);
        return _currentUser;
      }
    } catch (e) {
      debugPrint('Silent Google sign-in check failed: $e');
    }

    return null;
  }

  Future<void> _silentBackgroundRefresh() async {
    try {
      await initialize();
      final attemptFuture = _googleSignIn.attemptLightweightAuthentication();
      final account = attemptFuture != null ? await attemptFuture : null;
      if (account != null) {
        _googleAccount = account;
        _currentUser = _mapAccount(account);
        await _saveUserToPrefs(_currentUser!);
      }
    } catch (e) {
      debugPrint('Silent background auth refresh notice: $e');
    }
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    await initialize();

    try {
      if (!_googleSignIn.supportsAuthenticate()) {
        throw UnsupportedError('Google Sign-In is not supported on this platform.');
      }

      GoogleSignInAccount account;
      try {
        account = await _googleSignIn.authenticate(
          scopeHint: driveScopes,
        );
      } catch (authError) {
        debugPrint('authenticate with scopeHint notice: $authError. Retrying without scopeHint...');
        account = await _googleSignIn.authenticate();
      }
      _googleAccount = account;
      _currentUser = _mapAccount(account);
      await _saveUserToPrefs(_currentUser!);

      // Link with Firebase Auth if Firebase is initialized
      if (Firebase.apps.isNotEmpty) {
        try {
          final authTokens = account.authentication;
          final idToken = authTokens.idToken;
          if (idToken != null) {
            final credential = fb.GoogleAuthProvider.credential(idToken: idToken);
            await fb.FirebaseAuth.instance.signInWithCredential(credential);
          }
        } catch (fbErr) {
          debugPrint('Firebase Auth link notice: $fbErr');
        }
      }

      return _currentUser!;
    } catch (e) {
      debugPrint('Interactive Google sign-in error: $e');
      throw Exception('Google sign-in failed: $e');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint('Google sign-out notice: $e');
    }

    if (Firebase.apps.isNotEmpty) {
      try {
        await fb.FirebaseAuth.instance.signOut();
      } catch (e) {
        debugPrint('Firebase sign-out notice: $e');
      }
    }

    await _clearUserFromPrefs();
    _googleAccount = null;
    _currentUser = null;
  }

  @override
  Future<gapis.AuthClient?> getDriveAuthClient() async {
    if (_googleAccount == null) {
      await checkCurrentUser();
    }
    if (_googleAccount == null) {
      throw StateError('No Google user currently authenticated.');
    }

    try {
      // Check existing authorization or request scopes if needed
      GoogleSignInClientAuthorization? authz =
          await _googleAccount!.authorizationClient.authorizationForScopes(driveScopes);
      authz ??= await _googleAccount!.authorizationClient.authorizeScopes(driveScopes);

      return authz.authClient(scopes: driveScopes);
    } catch (e) {
      debugPrint('Error getting Google Drive auth client: $e');
      throw Exception('Failed to obtain Google Drive authorization: $e');
    }
  }

  AuthUser _mapAccount(GoogleSignInAccount account) {
    return AuthUser(
      id: account.id,
      email: account.email,
      displayName: account.displayName,
      photoUrl: account.photoUrl,
    );
  }
}
