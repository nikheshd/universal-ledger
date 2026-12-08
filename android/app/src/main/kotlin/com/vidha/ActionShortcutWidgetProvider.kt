package com.vidha

import android.app.ActivityOptions
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.net.Uri
import android.os.Build
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject

open class ActionShortcutWidgetProvider : HomeWidgetProvider() {

    protected open val actionUri: String get() = "vidha://home"
    protected open val iconRes: Int get() = R.drawable.ic_widget_add
    protected open val labelText: String get() = "Quick Log"
    protected open val requestCodeBase: Int get() = 9000

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val isDeviceDark = (context.resources.configuration.uiMode and
            Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val themeJsonStr = widgetData.getString("widget_theme_colors", null)
        val themeJson = try {
            if (!themeJsonStr.isNullOrEmpty()) JSONObject(themeJsonStr) else null
        } catch (_: Exception) {
            null
        }
        val fallbackAccent = ContextCompat.getColor(context, R.color.widget_accent)
        val accentColor = if (themeJson != null) {
            if (isDeviceDark) {
                themeJson.optInt("darkPrimary", fallbackAccent)
            } else {
                themeJson.optInt("lightPrimary", fallbackAccent)
            }
        } else {
            fallbackAccent
        }

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_shortcut)
            views.setImageViewResource(R.id.widget_shortcut_icon, iconRes)
            views.setInt(R.id.widget_shortcut_icon, "setColorFilter", accentColor)
            views.setTextViewText(R.id.widget_shortcut_label, labelText)
            views.setOnClickPendingIntent(
                R.id.widget_shortcut_root,
                createLaunchPendingIntent(
                    context = context,
                    uri = Uri.parse(actionUri),
                    requestCode = requestCodeBase + appWidgetId,
                ),
            )
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun createLaunchPendingIntent(
        context: Context,
        uri: Uri,
        requestCode: Int,
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            data = uri
            action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        if (Build.VERSION.SDK_INT < 34) {
            return PendingIntent.getActivity(context, requestCode, intent, flags)
        }
        val options = ActivityOptions.makeBasic()
        if (Build.VERSION.SDK_INT >= 35) {
            options.setPendingIntentCreatorBackgroundActivityStartMode(
                ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED,
            )
        } else {
            options.pendingIntentBackgroundActivityStartMode =
                ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED
        }
        return PendingIntent.getActivity(context, requestCode, intent, flags, options.toBundle())
    }
}
