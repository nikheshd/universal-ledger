import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Local, privacy-preserving rotating file logger for Vidha diagnostics.
///
/// Disabled by default. When enabled by the user in About Vidha, logs are
/// written to a size-capped rotating file in the app support directory and can
/// be exported or attached to a support email.
class AppLogger {
  AppLogger._();

  static final AppLogger instance = AppLogger._();

  static const String _fallbackAppVersion = '1.0.0+20';
  static String _resolvedAppVersion = _fallbackAppVersion;

  /// Current app version resolved from platform package info, with a fallback.
  static String get appVersion => _resolvedAppVersion;

  /// Support email address for user bug reports.
  static const String supportEmail = 'nikheshtheguy@gmail.com';

  static const String _logFileName = 'vidha_debug.log';
  static const String _prevLogFileName = 'vidha_debug.prev.log';
  static const int _maxFileSizeBytes = 1500 * 1024; // 1.5 MB per file
  static const MethodChannel _diagnosticsChannel = MethodChannel('com.vidha/diagnostics');

  bool _enabled = false;
  Directory? _logDir;
  Future<void> _writeQueue = Future<void>.value();

  /// Whether persistent debug logging is currently enabled.
  bool get isEnabled => _enabled;

  /// Initializes the logger with the persisted [enabled] preference.
  Future<void> init({required bool enabled}) async {
    _enabled = enabled;
    await _resolveAppVersion();
    if (_enabled) {
      await _ensureLogDir();
      _enqueueWrite(_formatLine('INFO', 'AppLogger', 'Session started (v$appVersion, ${Platform.operatingSystem})'));
    }
  }

  Future<void> _resolveAppVersion() async {
    if (!Platform.isAndroid) return;
    try {
      final version = await _diagnosticsChannel.invokeMethod<String>('getAppVersion');
      if (version != null && version.trim().isNotEmpty) {
        _resolvedAppVersion = version.trim();
      }
    } catch (_) {
      // Keep fallback version when running on platforms/tests without the channel.
    }
  }

  /// Toggles persistent debug logging on or off at runtime.
  Future<void> setEnabled(bool enabled) async {
    if (_enabled == enabled) return;
    if (!enabled) {
      _enqueueWrite(_formatLine('INFO', 'AppLogger', 'Debug logging disabled by user'));
      await _writeQueue;
      _enabled = false;
      return;
    }

    _enabled = true;
    await _ensureLogDir();
    _enqueueWrite(_formatLine('INFO', 'AppLogger', 'Debug logging enabled by user (v$appVersion, ${Platform.operatingSystem})'));
    await _writeQueue;
  }

  /// Logs a verbose/debug diagnostic message.
  static void debug(String tag, String message) {
    instance._log('DEBUG', tag, message);
  }

  /// Logs a standard lifecycle or operational message.
  static void info(String tag, String message) {
    instance._log('INFO', tag, message);
  }

  /// Logs a recoverable warning condition.
  static void warn(String tag, String message, [Object? error]) {
    final full = error != null ? '$message | error=$error' : message;
    instance._log('WARN', tag, full);
  }

  /// Logs an error with optional exception and stack trace.
  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    final buffer = StringBuffer(message);
    if (error != null) {
      buffer.write(' | error=$error');
    }
    if (stackTrace != null) {
      final trimmedStack = _trimStackTrace(stackTrace.toString(), maxLines: 14);
      buffer.write('\n$trimmedStack');
    }
    instance._log('ERROR', tag, buffer.toString());
  }

  void _log(String level, String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$level][$tag] $message');
    }
    if (!_enabled) return;
    _enqueueWrite(_formatLine(level, tag, message));
  }

  String _formatLine(String level, String tag, String message) {
    final ts = DateTime.now().toIso8601String();
    return '$ts [$level][$tag] $message\n';
  }

  static String _trimStackTrace(String raw, {int maxLines = 14}) {
    final lines = raw.split('\n').where((l) => l.trim().isNotEmpty).take(maxLines);
    return lines.map((l) => '  $l').join('\n');
  }

  Future<Directory?> _ensureLogDir() async {
    if (_logDir != null) return _logDir;
    try {
      final supportDir = await getApplicationSupportDirectory();
      final dir = Directory(p.join(supportDir.path, 'logs'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _logDir = dir;
      return _logDir;
    } catch (_) {
      // Fallback for test environments where path_provider channels are unavailable.
      return null;
    }
  }

  void _enqueueWrite(String line) {
    _writeQueue = _writeQueue.then((_) => _writeLineToDisk(line)).catchError((_) {});
  }

  Future<void> _writeLineToDisk(String line) async {
    final dir = await _ensureLogDir();
    if (dir == null) return;

    final file = File(p.join(dir.path, _logFileName));
    if (await file.exists()) {
      final length = await file.length();
      if (length >= _maxFileSizeBytes) {
        final prevFile = File(p.join(dir.path, _prevLogFileName));
        if (await prevFile.exists()) {
          await prevFile.delete();
        }
        await file.rename(prevFile.path);
      }
    }

    await file.writeAsString(line, mode: FileMode.append, flush: true);
  }

  /// Returns the combined byte size of stored debug log files.
  Future<int> getLogSizeBytes() async {
    await _writeQueue;
    final dir = await _ensureLogDir();
    if (dir == null) return 0;

    int total = 0;
    for (final name in [_logFileName, _prevLogFileName]) {
      final file = File(p.join(dir.path, name));
      if (await file.exists()) {
        total += await file.length();
      }
    }
    return total;
  }

  /// Deletes all stored debug log files from disk so size resets to zero.
  Future<void> clearLogs() async {
    await _writeQueue;
    final dir = await _ensureLogDir();
    if (dir == null) return;

    for (final name in [_logFileName, _prevLogFileName]) {
      final file = File(p.join(dir.path, name));
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  /// Builds a formatted diagnostic report with device metadata and recent log lines.
  Future<String> buildDiagnosticReport({int maxLines = 800}) async {
    await _writeQueue;
    final buffer = StringBuffer()
      ..writeln('=== Vidha Diagnostic Report ===')
      ..writeln('Generated: ${DateTime.now().toIso8601String()}')
      ..writeln('App Version: $appVersion')
      ..writeln('OS: ${Platform.operatingSystem} (${Platform.operatingSystemVersion})')
      ..writeln('Locale: ${Platform.localeName}')
      ..writeln('Processors: ${Platform.numberOfProcessors}')
      ..writeln('Debug Logging Enabled: $_enabled')
      ..writeln('==============================')
      ..writeln();

    final dir = await _ensureLogDir();
    if (dir == null) {
      buffer.writeln('(Log directory unavailable)');
      return buffer.toString();
    }

    final lines = <String>[];
    for (final name in [_prevLogFileName, _logFileName]) {
      final file = File(p.join(dir.path, name));
      if (await file.exists()) {
        final content = await file.readAsString();
        lines.addAll(content.split('\n').where((l) => l.isNotEmpty));
      }
    }

    if (lines.isEmpty) {
      buffer.writeln('(No debug logs recorded yet. Enable Debug Logging in About Vidha and reproduce the issue.)');
    } else {
      final start = lines.length > maxLines ? lines.length - maxLines : 0;
      for (final line in lines.sublist(start)) {
        buffer.writeln(line);
      }
    }

    return buffer.toString();
  }

  /// Builds the subject line for support bug reports.
  String buildSupportEmailSubject() {
    return '[Vidha Bug Report] v$appVersion (${Platform.operatingSystem})';
  }

  /// Builds the pre-filled draft description for support bug reports.
  String buildSupportEmailBody() {
    final logNote = _enabled
        ? 'Debug logs are attached to this email.'
        : 'Debug logging was disabled when this report was created.';
    return '''Hi Vidha Support,

I encountered an issue in Vidha. Here are the details:

--- What happened? ---
[Please describe the bug or unexpected behavior here]

--- Steps to reproduce ---
1. 
2. 
3. 

--- Expected behavior ---
[What you expected to happen]

--- Device & App Info ---
App: Vidha v$appVersion
OS: ${Platform.operatingSystem} (${Platform.operatingSystemVersion})
Locale: ${Platform.localeName}
Debug Logging: ${_enabled ? 'Enabled' : 'Disabled'}

--- Debug Logs ---
$logNote
''';
  }

  /// Builds the pre-filled `mailto:` URI for sending bug reports to support.
  Uri buildSupportEmailUri() {
    return Uri(
      scheme: 'mailto',
      path: supportEmail,
      query: _encodeQueryParameters({
        'subject': buildSupportEmailSubject(),
        'body': buildSupportEmailBody(),
      }),
    );
  }

  /// Opens the user's email client with pre-filled recipient, subject, and draft body.
  ///
  /// On Android, when debug logging is enabled, the diagnostic log file is also
  /// attached automatically via FileProvider; when disabled, no file is attached.
  Future<bool> launchSupportEmail() async {
    try {
      if (Platform.isAndroid) {
        final attachmentContent = _enabled ? await buildDiagnosticReport() : null;
        final launched = await _diagnosticsChannel.invokeMethod<bool>('sendBugReport', {
          'recipient': supportEmail,
          'subject': buildSupportEmailSubject(),
          'body': buildSupportEmailBody(),
          'attachmentContent': attachmentContent,
          'attachmentFileName': 'vidha_debug_logs.txt',
        });
        if (launched == true) return true;
      }

      final uri = buildSupportEmailUri();
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        warn('AppLogger', 'launchUrl returned false for support mailto URI');
      }
      return launched;
    } catch (e, st) {
      error('AppLogger', 'Failed to launch support email client', e, st);
      return false;
    }
  }

  /// Encodes query parameters using `%20` instead of `+` for mailto compatibility.
  static String _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }
}
