import 'dart:async';
import 'dart:convert';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/googleapis_auth.dart' as gapis;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/auth_user.dart';
import '../logging/app_logger.dart';
import 'drive_token_service.dart';

/// Contract for authentication operations in Vidha.
abstract class AuthService {
  /// Initializes the authentication subsystem.
  Future<void> initialize();

  /// Returns the cached authenticated user, if any.
  AuthUser? get currentUser;

  /// Checks for an existing active session without prompting the user.
  Future<AuthUser?> checkCurrentUser();

  /// Starts an interactive Google sign-in flow and exchanges server auth code
  /// for a background-capable Drive refresh token.
  Future<AuthUser> signInWithGoogle();

  /// Signs the user out from Google, Firebase, and clears stored Drive tokens.
  Future<void> signOut();

  /// Obtains an authenticated [gapis.AuthClient] scoped for Google Drive AppData.
  ///
  /// When [allowInteractive] is `false` (default, used for startup & background sync),
  /// this never triggers any Google Sign-In or consent popup.
  Future<gapis.AuthClient?> getDriveAuthClient({bool allowInteractive = false});
}

/// Production implementation of [AuthService] using `google_sign_in`, `firebase_auth`,
/// and [DriveTokenService] (Firebase Cloud Functions + [FlutterSecureStorage]).
class GoogleAuthService implements AuthService {
  final GoogleSignIn _googleSignIn;
  final DriveTokenService _tokenService;
  AuthUser? _currentUser;
  GoogleSignInAccount? _googleAccount;
  bool _initialized = false;

  /// The scopes required for Vidha: AppData private cloud sync.
  static const List<String> driveScopes = [
    drive.DriveApi.driveAppdataScope,
  ];

  /// Web Client ID from google-services.json for CredentialManager and OAuth code exchange.
  static const String serverClientId =
      '392990192143-sm1jn93dcf5ul4t2hutqs66ptb4la69l.apps.googleusercontent.com';

  static const String _userPrefKey = 'auth_persisted_user_v1';

  GoogleAuthService({
    GoogleSignIn? googleSignIn,
    DriveTokenService? tokenService,
  })  : _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
        _tokenService = tokenService ?? DriveTokenService();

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
      AppLogger.warn('GoogleAuthService', 'GoogleAuthService initialization notice', e);
    }
  }

  Future<void> _saveUserToPrefs(AuthUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userPrefKey, jsonEncode(user.toJson()));
    } catch (e) {
      AppLogger.warn('GoogleAuthService', 'Failed to save user session to preferences', e);
    }
  }

  Future<void> _clearUserFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userPrefKey);
    } catch (e) {
      AppLogger.warn('GoogleAuthService', 'Failed to clear user session from preferences', e);
    }
  }

  /// Checks for a persisted session without invoking `attemptLightweightAuthentication()`,
  /// preventing Android Credential Manager from showing a popup on every app launch.
  @override
  Future<AuthUser?> checkCurrentUser() async {
    if (_currentUser != null) return _currentUser;

    // 1. SharedPreferences cached user session
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_userPrefKey);
      if (raw != null && raw.trim().isNotEmpty) {
        _currentUser = AuthUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        return _currentUser;
      }
    } catch (e) {
      AppLogger.warn('GoogleAuthService', 'Prefs session restore notice', e);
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
          return _currentUser;
        }
      }
    } catch (e) {
      AppLogger.warn('GoogleAuthService', 'Firebase Auth check notice', e);
    }

    return null;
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
      } on GoogleSignInException catch (authError) {
        if (authError.code == GoogleSignInExceptionCode.canceled) {
          rethrow;
        }
        AppLogger.warn('GoogleAuthService', 'authenticate with scopeHint notice: $authError. Retrying without scopeHint...');
        account = await _googleSignIn.authenticate();
      } catch (authError) {
        AppLogger.warn('GoogleAuthService', 'authenticate with scopeHint notice: $authError. Retrying without scopeHint...');
        account = await _googleSignIn.authenticate();
      }
      _googleAccount = account;
      _currentUser = _mapAccount(account);
      await _saveUserToPrefs(_currentUser!);

      // Link with Firebase Auth so Cloud Functions can verify Firebase ID tokens
      String? firebaseIdToken;
      if (Firebase.apps.isNotEmpty) {
        try {
          final authTokens = account.authentication;
          final idToken = authTokens.idToken;
          if (idToken != null) {
            final credential = fb.GoogleAuthProvider.credential(idToken: idToken);
            final userCred = await fb.FirebaseAuth.instance.signInWithCredential(credential);
            firebaseIdToken = await userCred.user?.getIdToken();
          }
        } catch (fbErr) {
          AppLogger.warn('GoogleAuthService', 'Firebase Auth link notice', fbErr);
        }
      }

      // Request serverAuthCode and exchange for long-lived refresh_token via Cloud Function
      await _obtainAndExchangeServerAuthCode(account, firebaseIdToken: firebaseIdToken);

      return _currentUser!;
    } catch (e) {
      AppLogger.warn('GoogleAuthService', 'Interactive Google sign-in error', e);
      throw Exception('Google sign-in failed: $e');
    }
  }

  Future<void> _obtainAndExchangeServerAuthCode(
    GoogleSignInAccount account, {
    String? firebaseIdToken,
  }) async {
    try {
      final serverAuth = await account.authorizationClient.authorizeServer(driveScopes);
      final serverAuthCode = serverAuth?.serverAuthCode;
      final idToken = firebaseIdToken ?? await _getFirebaseIdToken();

      if (serverAuthCode != null && serverAuthCode.isNotEmpty && idToken != null) {
        await _tokenService.exchangeServerAuthCode(
          firebaseIdToken: idToken,
          serverAuthCode: serverAuthCode,
        );
        return;
      }
    } catch (e) {
      AppLogger.warn('GoogleAuthService', 'Cloud Function serverAuthCode exchange notice', e);
    }

    // Fallback: ensure foreground Drive scope token is cached for immediate use
    try {
      GoogleSignInClientAuthorization? authz =
          await account.authorizationClient.authorizationForScopes(driveScopes);
      authz ??= await account.authorizationClient.authorizeScopes(driveScopes);
      await _tokenService.saveAccessToken(
        accessToken: authz.accessToken,
        expiresInSeconds: 3300,
      );
    } catch (fallbackErr) {
      AppLogger.warn('GoogleAuthService', 'Drive client scope authorization notice', fallbackErr);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await initialize();
      await _googleSignIn.signOut();
    } catch (e) {
      AppLogger.warn('GoogleAuthService', 'Google sign-out notice', e);
    }

    if (Firebase.apps.isNotEmpty) {
      try {
        await fb.FirebaseAuth.instance.signOut();
      } catch (e) {
        AppLogger.warn('GoogleAuthService', 'Firebase sign-out notice', e);
      }
    }

    await _tokenService.clearTokens();
    await _clearUserFromPrefs();
    _googleAccount = null;
    _currentUser = null;
  }

  @override
  Future<gapis.AuthClient?> getDriveAuthClient({bool allowInteractive = false}) async {
    final user = _currentUser ?? await checkCurrentUser();
    if (user == null) {
      throw StateError('No Google user currently authenticated.');
    }

    // 1. Try cached access token or Cloud Function refresh using stored refresh_token.
    //    This works in both foreground and closed-app WorkManager isolates with zero UI.
    try {
      final token = await _tokenService.getOrRefreshAccessToken(
        getFirebaseIdToken: _getFirebaseIdToken,
      );
      final credentials = gapis.AccessCredentials(
        gapis.AccessToken('Bearer', token.accessToken, token.expiryUtc),
        null,
        driveScopes,
      );
      return gapis.authenticatedClient(
        http.Client(),
        credentials,
        closeUnderlyingClient: true,
      );
    } on DriveReauthRequiredException catch (reauthErr) {
      if (!allowInteractive) {
        // Check if an in-memory GoogleSignInAccount already has non-interactive authz
        if (_googleAccount != null) {
          final silentAuthz =
              await _googleAccount!.authorizationClient.authorizationForScopes(driveScopes);
          if (silentAuthz != null) {
            return silentAuthz.authClient(scopes: driveScopes);
          }
        }
        rethrow;
      }
      AppLogger.warn('GoogleAuthService', 'Drive re-auth triggered by user action', reauthErr);
    } catch (e) {
      if (!allowInteractive) rethrow;
      AppLogger.warn('GoogleAuthService', 'Silent Drive token refresh failed, attempting interactive fallback', e);
    }

    // 2. Interactive fallback (ONLY when allowInteractive == true, e.g. user tapped Backup/Restore)
    await initialize();
    if (_googleAccount == null) {
      await signInWithGoogle();
      // Re-try token store first after fresh signInWithGoogle()
      final cached = await _tokenService.getCachedAccessToken();
      if (cached != null) {
        final credentials = gapis.AccessCredentials(
          gapis.AccessToken('Bearer', cached.accessToken, cached.expiryUtc),
          null,
          driveScopes,
        );
        return gapis.authenticatedClient(
          http.Client(),
          credentials,
          closeUnderlyingClient: true,
        );
      }
    }

    if (_googleAccount == null) {
      throw StateError('No Google user currently authenticated.');
    }

    GoogleSignInClientAuthorization? authz =
        await _googleAccount!.authorizationClient.authorizationForScopes(driveScopes);
    authz ??= await _googleAccount!.authorizationClient.authorizeScopes(driveScopes);
    await _tokenService.saveAccessToken(
      accessToken: authz.accessToken,
      expiresInSeconds: 3300,
    );
    return authz.authClient(scopes: driveScopes);
  }

  Future<String?> _getFirebaseIdToken() async {
    try {
      if (Firebase.apps.isEmpty) return null;
      final fbUser = fb.FirebaseAuth.instance.currentUser;
      if (fbUser == null) return null;
      return await fbUser.getIdToken();
    } catch (e) {
      AppLogger.warn('GoogleAuthService', 'Failed to get Firebase ID token', e);
      return null;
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
