package com.vidha

import android.app.ActivityOptions
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

open class GoalWidgetProvider : HomeWidgetProvider() {

    protected open val targetVariant: String get() = "currentProgress"

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        val prefs = HomeWidgetPlugin.getData(context)
        onUpdate(context, appWidgetManager, intArrayOf(appWidgetId), prefs)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val listStr = widgetData.getString("summary_widgets_list", null)
        val allItems = try {
            if (!listStr.isNullOrEmpty()) JSONArray(listStr) else JSONArray()
        } catch (_: Exception) {
            JSONArray()
        }

        val items = mutableListOf<JSONObject>()
        for (i in 0 until allItems.length()) {
            val obj = allItems.optJSONObject(i) ?: continue
            if (obj.optString("variant", "currentProgress") == targetVariant) {
                items.add(obj)
            }
        }

        val isDeviceDark = (context.resources.configuration.uiMode and
            Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_goal)
            val configuredId = widgetData.getString("widget_summary_id_$appWidgetId", null)

            var matched: JSONObject? = null
            if (items.isNotEmpty()) {
                if (!configuredId.isNullOrEmpty()) {
                    matched = items.firstOrNull { it.optString("id") == configuredId }
                }
                if (matched == null) {
                    matched = items.first()
                }
            }

            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val minWidthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250)

            val textPrimary = ContextCompat.getColor(context, R.color.widget_text_primary)
            val textSecondary = ContextCompat.getColor(context, R.color.widget_text_secondary)

            if (matched == null) {
                views.setTextViewText(R.id.goal_category_badge, "Vidha")
                views.setViewVisibility(R.id.goal_frequency_badge, View.GONE)
                views.setTextViewText(R.id.goal_status_badge, "No Goals")
                views.setTextViewText(R.id.goal_title, "Create a goal in Vidha")
                views.setTextViewText(R.id.goal_updated_at, "Updated --:--")
                for (i in 0 until 5) {
                    val rowId = context.resources.getIdentifier("metric_row_$i", "id", context.packageName)
                    views.setViewVisibility(rowId, View.GONE)
                }
                views.setOnClickPendingIntent(
                    R.id.widget_goal_root,
                    createLaunchPendingIntent(context, Uri.parse("vidha://home"), appWidgetId * 20),
                )
            } else {
                val kind = matched.optString("kind", "goal")
                val goalId = matched.optString("goalId", "")
                val dashboardId = matched.optString("dashboardId", "")
                val customId = matched.optString("customId", "")
                val title = matched.optString("title", "Goal")
                val categoryName = matched.optString("categoryName", "Vidha")
                val categoryIcon = matched.optString("categoryIcon", "")
                val frequency = matched.optString("frequency", "")
                val statusLabel = matched.optString("statusLabel", "In Progress")
                val statusKind = matched.optString("statusKind", "normal")
                val hideProgressBar = matched.optBoolean("hideProgressBar", targetVariant == "ultraCompact")
                val isMultiMetric = matched.optBoolean("isMultiMetric", false)
                val supportsHalfWidth = matched.optBoolean("supportsHalfWidth", true)
                val updatedAtMillis = matched.optLong("updatedAtMillis", 0L)

                val isCompactHalf = (minWidthDp < 210) && supportsHalfWidth

                val accentColor = if (isDeviceDark) {
                    matched.optInt("darkAccentColor", ContextCompat.getColor(context, R.color.widget_accent))
                } else {
                    matched.optInt("lightAccentColor", ContextCompat.getColor(context, R.color.widget_accent))
                }
                val surfaceHighestColor = if (isDeviceDark) {
                    matched.optInt("darkSurfaceHighestColor", ContextCompat.getColor(context, R.color.widget_cell_empty))
                } else {
                    matched.optInt("lightSurfaceHighestColor", ContextCompat.getColor(context, R.color.widget_cell_empty))
                }
                val errorColor = if (isDeviceDark) {
                    matched.optInt("darkErrorColor", Color.parseColor("#FFB4AB"))
                } else {
                    matched.optInt("lightErrorColor", Color.parseColor("#BA1A1A"))
                }

                val badgeText = if (categoryIcon.isNotEmpty()) "$categoryIcon $categoryName" else categoryName
                views.setTextViewText(R.id.goal_category_badge, badgeText)
                views.setTextColor(R.id.goal_category_badge, accentColor)

                if (isCompactHalf || frequency.isEmpty()) {
                    views.setViewVisibility(R.id.goal_frequency_badge, View.GONE)
                } else {
                    views.setViewVisibility(R.id.goal_frequency_badge, View.VISIBLE)
                    views.setTextViewText(R.id.goal_frequency_badge, frequency)
                }

                views.setTextViewText(R.id.goal_status_badge, statusLabel)
                val statusColor = when (statusKind) {
                    "met" -> accentColor
                    "error" -> errorColor
                    "paused" -> textSecondary
                    else -> textPrimary
                }
                views.setTextColor(R.id.goal_status_badge, statusColor)

                views.setTextViewText(R.id.goal_title, title)
                views.setTextViewText(R.id.goal_updated_at, formatUpdatedAt(updatedAtMillis))

                val metricsArr = matched.optJSONArray("metrics") ?: JSONArray()
                for (i in 0 until 5) {
                    val rowId = context.resources.getIdentifier("metric_row_$i", "id", context.packageName)
                    val nameId = context.resources.getIdentifier("metric_name_$i", "id", context.packageName)
                    val currId = context.resources.getIdentifier("metric_value_curr_$i", "id", context.packageName)
                    val targetId = context.resources.getIdentifier("metric_value_target_$i", "id", context.packageName)
                    val deltaId = context.resources.getIdentifier("metric_delta_$i", "id", context.packageName)
                    val deltaBelowId = context.resources.getIdentifier("metric_delta_below_$i", "id", context.packageName)
                    val barId = context.resources.getIdentifier("metric_bar_$i", "id", context.packageName)

                    val m = if (i < metricsArr.length()) metricsArr.optJSONObject(i) else null
                    if (m == null) {
                        views.setViewVisibility(rowId, View.GONE)
                        continue
                    }

                    views.setViewVisibility(rowId, View.VISIBLE)
                    val mName = m.optString("name", "")
                    val mCurr = m.optString("currentValueText", m.optString("displayValue", "0"))
                    val mTarget = m.optString("targetValueText", "")
                    val mDelta = m.optString("percentDelta", "")
                    val mProgress = m.optDouble("progress", 0.0).toFloat().coerceIn(0f, 1f)
                    val mPace = if (m.has("pace") && !m.isNull("pace")) m.optDouble("pace", -1.0).toFloat() else null
                    val isSegmented = m.optBoolean("isSegmentedCount", false)
                    val curCount = m.optInt("currentCount", 0)
                    val tgtCount = m.optInt("targetCount", 0)
                    val mStatusKind = m.optString("statusKind", "normal")

                    val mColor = when (mStatusKind) {
                        "met", "normal" -> accentColor
                        "error" -> errorColor
                        else -> textSecondary
                    }

                    if (isMultiMetric && mName.isNotEmpty()) {
                        views.setViewVisibility(nameId, View.VISIBLE)
                        views.setTextViewText(nameId, mName)
                    } else {
                        views.setViewVisibility(nameId, View.GONE)
                    }

                    views.setTextViewText(currId, mCurr)
                    views.setTextViewText(targetId, mTarget)
                    if (isCompactHalf) {
                        views.setViewVisibility(deltaId, View.GONE)
                        if (mDelta.isNotEmpty()) {
                            views.setViewVisibility(deltaBelowId, View.VISIBLE)
                            views.setTextViewText(deltaBelowId, mDelta)
                            views.setTextColor(deltaBelowId, mColor)
                        } else {
                            views.setViewVisibility(deltaBelowId, View.GONE)
                        }
                    } else {
                        views.setViewVisibility(deltaBelowId, View.GONE)
                        if (mDelta.isNotEmpty()) {
                            views.setViewVisibility(deltaId, View.VISIBLE)
                            views.setTextViewText(deltaId, mDelta)
                            views.setTextColor(deltaId, mColor)
                        } else {
                            views.setViewVisibility(deltaId, View.GONE)
                        }
                    }

                    if (hideProgressBar) {
                        views.setViewVisibility(barId, View.GONE)
                    } else {
                        views.setViewVisibility(barId, View.VISIBLE)
                        val barBitmap = if (isSegmented && tgtCount in 1..7) {
                            renderSegmentedBitmap(
                                currentCount = curCount,
                                targetCount = tgtCount,
                                fillColor = accentColor,
                                trackColor = surfaceHighestColor,
                            )
                        } else {
                            renderProgressBarBitmap(
                                progress = mProgress,
                                pace = mPace,
                                fillColor = mColor,
                                trackColor = surfaceHighestColor,
                            )
                        }
                        views.setImageViewBitmap(barId, barBitmap)
                    }
                }

                val launchUri = if (kind == "custom" && customId.isNotEmpty()) {
                    Uri.parse("vidha://custom?customId=$customId")
                } else if (goalId.isNotEmpty()) {
                    Uri.parse("vidha://goal?goalId=$goalId&dashboardId=$dashboardId")
                } else {
                    Uri.parse("vidha://home")
                }
                views.setOnClickPendingIntent(
                    R.id.widget_goal_root,
                    createLaunchPendingIntent(context, launchUri, appWidgetId * 20),
                )
            }

            val reloadPi = HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("vidha://refresh_heatmap"),
            )
            views.setOnClickPendingIntent(R.id.goal_reload_button, reloadPi)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun renderProgressBarBitmap(
        progress: Float,
        pace: Float?,
        fillColor: Int,
        trackColor: Int,
    ): Bitmap {
        val width = 700
        val height = 16
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(
                90,
                Color.red(trackColor),
                Color.green(trackColor),
                Color.blue(trackColor),
            )
        }
        val trackRect = RectF(0f, 3f, width.toFloat(), height - 3f)
        canvas.drawRoundRect(trackRect, 5f, 5f, trackPaint)

        if (progress > 0f) {
            val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = fillColor }
            val fillWidth = (width * progress).coerceIn(8f, width.toFloat())
            val fillRect = RectF(0f, 3f, fillWidth, height - 3f)
            canvas.drawRoundRect(fillRect, 5f, 5f, fillPaint)
        }

        if (pace != null && pace in 0f..1f) {
            val paceX = (width * pace).coerceIn(3f, width - 3f)
            val pacePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                strokeWidth = 4f
            }
            canvas.drawLine(paceX, 0f, paceX, height.toFloat(), pacePaint)
        }

        return bitmap
    }

    private fun renderSegmentedBitmap(
        currentCount: Int,
        targetCount: Int,
        fillColor: Int,
        trackColor: Int,
    ): Bitmap {
        val width = 700
        val height = 18
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val gap = 10f
        val segWidth = (width - (targetCount - 1) * gap) / targetCount
        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = fillColor }
        val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(
                90,
                Color.red(trackColor),
                Color.green(trackColor),
                Color.blue(trackColor),
            )
        }

        for (i in 0 until targetCount) {
            val left = i * (segWidth + gap)
            val rect = RectF(left, 1f, left + segWidth, height - 1f)
            canvas.drawRoundRect(rect, 6f, 6f, if (i < currentCount) fillPaint else trackPaint)
        }

        return bitmap
    }

    private fun createLaunchPendingIntent(context: Context, uri: Uri, requestCode: Int): PendingIntent {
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

    private fun formatUpdatedAt(millis: Long): String {
        if (millis <= 0L) return "Updated --:--"
        val updatedCal = Calendar.getInstance().apply { timeInMillis = millis }
        val nowCal = Calendar.getInstance()
        val timeStr = SimpleDateFormat("hh:mm a", Locale.getDefault())
            .format(Date(millis))
            .lowercase(Locale.getDefault())

        val sameDay = updatedCal.get(Calendar.YEAR) == nowCal.get(Calendar.YEAR) &&
            updatedCal.get(Calendar.DAY_OF_YEAR) == nowCal.get(Calendar.DAY_OF_YEAR)
        if (sameDay) return "Updated $timeStr"

        val yesterdayCal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) }
        val isYesterday = updatedCal.get(Calendar.YEAR) == yesterdayCal.get(Calendar.YEAR) &&
            updatedCal.get(Calendar.DAY_OF_YEAR) == yesterdayCal.get(Calendar.DAY_OF_YEAR)
        if (isYesterday) return "Updated yesterday, $timeStr"

        val dateStr = SimpleDateFormat("MMM d", Locale.getDefault()).format(Date(millis))
        return "Updated $dateStr, $timeStr"
    }
}
