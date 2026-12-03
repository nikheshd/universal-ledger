import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/app_haptics.dart';
import '../../widgets/app_notification.dart';
import '../logging/app_logger.dart';

/// Shared helper for copying large text safely, saving `.txt` exports via the OS picker,
/// and sharing `.txt` files directly to AI or other apps.
class TextExportHelper {
  static const MethodChannel _diagnosticsChannel = MethodChannel('com.vidha/diagnostics');

  /// Conservative character threshold below Android's 1 MB Binder clipboard limit.
  static const int clipboardWarnThresholdChars = 150000;

  /// Copies [text] to the clipboard and warns briefly on Android if it may be truncated.
  static void copyWithWarning(
    BuildContext context,
    String text, {
    required String defaultSuccessMessage,
  }) {
    Clipboard.setData(ClipboardData(text: text));
    AppHaptics.tap();
    if (Platform.isAndroid && text.length > clipboardWarnThresholdChars) {
      AppNotification.show(context, 'Copied (long text may be truncated)');
    } else {
      AppNotification.show(context, defaultSuccessMessage);
    }
  }

  /// Opens the system save dialog so the user can save [content] as a `.txt` file anywhere.
  static Future<void> saveTxtFile(
    BuildContext context, {
    required String content,
    required String defaultFileName,
  }) async {
    try {
      final bytes = Uint8List.fromList(utf8.encode(content));
      final savedUri = await FilePicker.saveFile(
        fileName: defaultFileName,
        bytes: bytes,
        dialogTitle: 'Save .txt Export',
      );
      if (savedUri != null && context.mounted) {
        AppHaptics.tap();
        AppNotification.show(context, 'Saved $defaultFileName');
      }
    } catch (e, st) {
      AppLogger.error('TextExportHelper', 'Failed to save .txt export', e, st);
      if (context.mounted) {
        AppNotification.showError(context, 'Could not save .txt file');
      }
    }
  }

  /// Shares [content] as a `.txt` file using Android's native share sheet (or saves on desktop).
  static Future<void> shareTxtFile(
    BuildContext context, {
    required String content,
    required String fileName,
    String title = 'Share Export',
  }) async {
    if (!Platform.isAndroid) {
      await saveTxtFile(context, content: content, defaultFileName: fileName);
      return;
    }

    try {
      await _diagnosticsChannel.invokeMethod<bool>('shareTextFile', {
        'content': content,
        'fileName': fileName,
        'title': title,
      });
      AppHaptics.tap();
    } catch (e, st) {
      AppLogger.error('TextExportHelper', 'Failed to share .txt export', e, st);
      if (context.mounted) {
        AppNotification.showError(context, 'Could not share .txt file');
      }
    }
  }
}
