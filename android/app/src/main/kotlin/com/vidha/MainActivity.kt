package com.vidha

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    companion object {
        private const val NOTIFICATION_CHANNEL = "com.vidha/notifications"
        private const val DIAGNOSTICS_CHANNEL = "com.vidha/diagnostics"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIFICATION_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openChannelSettings" -> {
                        val channelId = call.argument<String>("channelId")
                        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && channelId != null) {
                            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
                            }
                        } else {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            }
                        }
                        startActivity(intent)
                        result.success(true)
                    }
                    "openAppNotificationSettings" -> {
                        val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                            putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        }
                        startActivity(intent)
                        result.success(true)
                    }
                    "getLocalTimezone" -> {
                        result.success(TimeZone.getDefault().id)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DIAGNOSTICS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sendBugReport" -> {
                        val recipient = call.argument<String>("recipient") ?: ""
                        val subject = call.argument<String>("subject") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        val attachmentContent = call.argument<String>("attachmentContent")
                        val attachmentFileName = call.argument<String>("attachmentFileName") ?: "vidha_debug_logs.txt"

                        try {
                            val mailtoQuery = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:"))
                            val emailPackages = packageManager
                                .queryIntentActivities(mailtoQuery, PackageManager.MATCH_DEFAULT_ONLY)
                                .map { it.activityInfo.packageName }
                                .distinct()

                            if (emailPackages.isEmpty()) {
                                result.success(false)
                                return@setMethodCallHandler
                            }

                            var attachmentUri: Uri? = null
                            if (attachmentContent != null) {
                                val diagDir = File(cacheDir, "diagnostics").apply {
                                    if (!exists()) mkdirs()
                                }
                                val logFile = File(diagDir, attachmentFileName)
                                logFile.writeText(attachmentContent)
                                attachmentUri = FileProvider.getUriForFile(
                                    this,
                                    "$packageName.fileprovider",
                                    logFile
                                )
                            }

                            fun buildEmailIntentForPackage(pkg: String): Intent {
                                return if (attachmentUri != null) {
                                    Intent(Intent.ACTION_SEND).apply {
                                        setPackage(pkg)
                                        type = "message/rfc822"
                                        putExtra(Intent.EXTRA_EMAIL, arrayOf(recipient))
                                        putExtra(Intent.EXTRA_SUBJECT, subject)
                                        putExtra(Intent.EXTRA_TEXT, body)
                                        putExtra(Intent.EXTRA_STREAM, attachmentUri)
                                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    }
                                } else {
                                    Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:")).apply {
                                        setPackage(pkg)
                                        putExtra(Intent.EXTRA_EMAIL, arrayOf(recipient))
                                        putExtra(Intent.EXTRA_SUBJECT, subject)
                                        putExtra(Intent.EXTRA_TEXT, body)
                                    }
                                }
                            }

                            val targetedIntents = emailPackages
                                .map { buildEmailIntentForPackage(it) }
                                .filter { it.resolveActivity(packageManager) != null }
                                .toMutableList()

                            if (targetedIntents.isEmpty()) {
                                result.success(false)
                                return@setMethodCallHandler
                            }

                            if (targetedIntents.size == 1) {
                                startActivity(targetedIntents.first())
                            } else {
                                val first = targetedIntents.removeAt(0)
                                val chooser = Intent.createChooser(first, "Send Bug Report").apply {
                                    putExtra(Intent.EXTRA_INITIAL_INTENTS, targetedIntents.toTypedArray())
                                }
                                startActivity(chooser)
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("EMAIL_LAUNCH_ERROR", e.message, null)
                        }
                    }
                    "shareTextFile" -> {
                        val content = call.argument<String>("content") ?: ""
                        val fileName = call.argument<String>("fileName") ?: "vidha_export.txt"
                        val title = call.argument<String>("title") ?: "Share Export"

                        try {
                            val exportDir = File(cacheDir, "diagnostics").apply {
                                if (!exists()) mkdirs()
                            }
                            val exportFile = File(exportDir, fileName)
                            exportFile.writeText(content)
                            val uri = FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                exportFile
                            )
                            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_STREAM, uri)
                                clipData = android.content.ClipData.newRawUri("", uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            val chooser = Intent.createChooser(sendIntent, title).apply {
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(chooser)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SHARE_ERROR", e.message, null)
                        }
                    }
                    "getAppVersion" -> {
                        try {
                            val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                packageManager.getPackageInfo(
                                    packageName,
                                    PackageManager.PackageInfoFlags.of(0)
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getPackageInfo(packageName, 0)
                            }
                            val versionName = packageInfo.versionName ?: ""
                            val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                packageInfo.longVersionCode
                            } else {
                                @Suppress("DEPRECATION")
                                packageInfo.versionCode.toLong()
                            }
                            val formatted = if (versionName.isNotEmpty()) "$versionName+$versionCode" else null
                            result.success(formatted)
                        } catch (e: Exception) {
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
