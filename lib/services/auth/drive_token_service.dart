import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../logging/app_logger.dart';

/// Thrown when a stored Google Drive refresh token is missing, expired, or revoked,
/// and an interactive user sign-in / re-authorization is required.
class DriveReauthRequiredException implements Exception {
  final String message;

  const DriveReauthRequiredException(this.message);

  @override
  String toString() => message;
}

/// Abstract key-value store for OAuth tokens so tests can inject an in-memory fake.
abstract class SecureTokenStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Production [SecureTokenStore] backed by [FlutterSecureStorage] (Android Keystore).
class FlutterSecureTokenStore implements SecureTokenStore {
  final FlutterSecureStorage _storage;

  const FlutterSecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Cached OAuth access token paired with its UTC expiration timestamp.
class DriveAccessToken {
  final String accessToken;
  final DateTime expiryUtc;

  const DriveAccessToken({
    required this.accessToken,
    required this.expiryUtc,
  });

  /// Considers the token valid if it has at least 2 minutes of lifetime remaining.
  bool get isUsable =>
      DateTime.now().toUtc().add(const Duration(minutes: 2)).isBefore(expiryUtc);
}

/// Manages Google Drive OAuth refresh & access tokens via stateless Firebase Cloud Functions
/// and encrypted device storage ([FlutterSecureStorage]).
class DriveTokenService {
  static const String defaultFunctionsBaseUrl = String.fromEnvironment(
    'CLOUD_FUNCTIONS_BASE_URL',
    defaultValue: 'https://us-central1-vidha-bc947.cloudfunctions.net',
  );

  static const String _keyRefreshToken = 'drive_oauth_refresh_token_v1';
  static const String _keyAccessToken = 'drive_oauth_access_token_v1';
  static const String _keyAccessExpiry = 'drive_oauth_access_expiry_v1';

  final SecureTokenStore _store;
  final http.Client _httpClient;
  final String _functionsBaseUrl;

  DriveTokenService({
    SecureTokenStore? tokenStore,
    http.Client? httpClient,
    String? functionsBaseUrl,
  })  : _store = tokenStore ?? const FlutterSecureTokenStore(),
        _httpClient = httpClient ?? http.Client(),
        _functionsBaseUrl = (functionsBaseUrl ?? defaultFunctionsBaseUrl).replaceAll(
          RegExp(r'/+$'),
          '',
        );

  /// Returns `true` if an OAuth refresh token is currently stored on device.
  Future<bool> hasRefreshToken() async {
    final token = await _store.read(_keyRefreshToken);
    return token != null && token.trim().isNotEmpty;
  }

  /// Returns a cached access token if it is still valid (with a 2-minute safety margin).
  Future<DriveAccessToken?> getCachedAccessToken() async {
    try {
      final token = await _store.read(_keyAccessToken);
      final expiryRaw = await _store.read(_keyAccessExpiry);
      if (token == null || token.isEmpty || expiryRaw == null) return null;

      final expiry = DateTime.tryParse(expiryRaw)?.toUtc();
      if (expiry == null) return null;

      final candidate = DriveAccessToken(accessToken: token, expiryUtc: expiry);
      return candidate.isUsable ? candidate : null;
    } catch (e, st) {
      AppLogger.warn('DriveTokenService', 'Failed reading cached Drive access token: $e');
      AppLogger.debug('DriveTokenService', st.toString().split('\n').take(4).join(' | '));
      return null;
    }
  }

  /// Caches a short-lived Drive access token locally.
  Future<void> saveAccessToken({
    required String accessToken,
    required int expiresInSeconds,
  }) async {
    final expiryUtc = DateTime.now().toUtc().add(Duration(seconds: expiresInSeconds));
    await _store.write(_keyAccessToken, accessToken);
    await _store.write(_keyAccessExpiry, expiryUtc.toIso8601String());
  }

  /// Exchanges a one-time Google `serverAuthCode` via the Firebase Cloud Function
  /// for a long-lived `refreshToken` and initial `accessToken`, persisting both securely.
  Future<DriveAccessToken> exchangeServerAuthCode({
    required String firebaseIdToken,
    required String serverAuthCode,
  }) async {
    final uri = Uri.parse('$_functionsBaseUrl/exchangeDriveAuthCode');
    final response = await _httpClient
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $firebaseIdToken',
          },
          body: jsonEncode({'serverAuthCode': serverAuthCode}),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = _decodeJsonMap(response.body);
    if (response.statusCode != 200) {
      final errMsg = decoded['message'] as String? ??
          'Failed to exchange Google Drive authorization code (HTTP ${response.statusCode}).';
      throw Exception(errMsg);
    }

    final accessToken = decoded['accessToken'] as String?;
    final refreshToken = decoded['refreshToken'] as String?;
    final expiresIn = (decoded['expiresIn'] as num?)?.toInt() ?? 3600;

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Cloud Function returned no Drive access token.');
    }

    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _store.write(_keyRefreshToken, refreshToken);
    }
    await saveAccessToken(accessToken: accessToken, expiresInSeconds: expiresIn);

    return DriveAccessToken(
      accessToken: accessToken,
      expiryUtc: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
    );
  }

  /// Obtains a usable Drive access token silently—using the cached token if valid,
  /// or calling the Firebase Cloud Function (`refreshDriveAccessToken`) using the stored
  /// `refreshToken`.
  ///
  /// Throws [DriveReauthRequiredException] if no refresh token exists or Google
  /// rejected/revoked the grant (`invalid_grant`).
  Future<DriveAccessToken> getOrRefreshAccessToken({
    required Future<String?> Function() getFirebaseIdToken,
  }) async {
    final cached = await getCachedAccessToken();
    if (cached != null) return cached;

    final refreshToken = await _store.read(_keyRefreshToken);
    if (refreshToken == null || refreshToken.trim().isEmpty) {
      throw const DriveReauthRequiredException(
        'Google Drive background token is not configured yet. Please sign in once to connect Drive.',
      );
    }

    final firebaseIdToken = await getFirebaseIdToken();
    if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
      throw const DriveReauthRequiredException(
        'Firebase session expired. Please sign in again.',
      );
    }

    final uri = Uri.parse('$_functionsBaseUrl/refreshDriveAccessToken');
    final response = await _httpClient
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $firebaseIdToken',
          },
          body: jsonEncode({'refreshToken': refreshToken}),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = _decodeJsonMap(response.body);
    if (response.statusCode == 401) {
      final errCode = decoded['error'] as String?;
      if (errCode == 'invalid_grant') {
        await clearTokens();
        throw const DriveReauthRequiredException(
          'Google Drive access expired or was revoked. Please sign in again.',
        );
      }
      throw DriveReauthRequiredException(
        decoded['message'] as String? ?? 'Authentication rejected by Cloud Function.',
      );
    }

    if (response.statusCode != 200) {
      throw Exception(
        decoded['message'] as String? ??
            'Failed to refresh Google Drive access token (HTTP ${response.statusCode}).',
      );
    }

    final accessToken = decoded['accessToken'] as String?;
    final expiresIn = (decoded['expiresIn'] as num?)?.toInt() ?? 3600;
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Cloud Function returned an empty Drive access token.');
    }

    await saveAccessToken(accessToken: accessToken, expiresInSeconds: expiresIn);
    return DriveAccessToken(
      accessToken: accessToken,
      expiryUtc: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
    );
  }

  /// Clears all cached Drive OAuth tokens from secure storage.
  Future<void> clearTokens() async {
    await Future.wait([
      _store.delete(_keyRefreshToken),
      _store.delete(_keyAccessToken),
      _store.delete(_keyAccessExpiry),
    ]);
  }

  Map<String, dynamic> _decodeJsonMap(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return const {};
  }
}
