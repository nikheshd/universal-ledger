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
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetBackgroundReceiver
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

class HeatmapWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_WIDGET_CONTROL = "com.vidha.ACTION_WIDGET_CONTROL"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_WIDGET_CONTROL) {
            val uri = intent.data
            val action = uri?.getQueryParameter("action")
            val widgetId = uri?.getQueryParameter("widgetId")?.toIntOrNull()
            if (action != null && widgetId != null) {
                val prefs = HomeWidgetPlugin.getData(context)
                val editor = prefs.edit()
                val cal = Calendar.getInstance()
                val curYear = prefs.getInt("widget_heatmap_year_$widgetId", cal.get(Calendar.YEAR))
                val curMonth = prefs.getInt("widget_heatmap_month_$widgetId", cal.get(Calendar.MONTH) + 1)
                val curDay = prefs.getInt("widget_heatmap_day_$widgetId", cal.get(Calendar.DAY_OF_MONTH))
                var mode = prefs.getString("widget_heatmap_mode_$widgetId", "month") ?: "month"

                var targetYear = curYear
                var targetMonth = curMonth
                var targetDay = curDay

                when (action) {
                    "mode_week" -> {
                        mode = "week"
                        editor.putString("widget_heatmap_mode_$widgetId", "week")
                    }
                    "mode_month" -> {
                        mode = "month"
                        editor.putString("widget_heatmap_mode_$widgetId", "month")
                    }
                    "refresh" -> {
                        targetYear = cal.get(Calendar.YEAR)
                        targetMonth = cal.get(Calendar.MONTH) + 1
                        targetDay = cal.get(Calendar.DAY_OF_MONTH)
                        editor.putInt("widget_heatmap_year_$widgetId", targetYear)
                        editor.putInt("widget_heatmap_month_$widgetId", targetMonth)
                        editor.putInt("widget_heatmap_day_$widgetId", targetDay)
                    }
                    "prev" -> {
                        val c = Calendar.getInstance().apply { set(curYear, curMonth - 1, curDay) }
                        if (mode == "week") c.add(Calendar.DAY_OF_MONTH, -7) else c.add(Calendar.MONTH, -1)
                        targetYear = c.get(Calendar.YEAR)
                        targetMonth = c.get(Calendar.MONTH) + 1
                        targetDay = c.get(Calendar.DAY_OF_MONTH)
                        editor.putInt("widget_heatmap_year_$widgetId", targetYear)
                        editor.putInt("widget_heatmap_month_$widgetId", targetMonth)
                        editor.putInt("widget_heatmap_day_$widgetId", targetDay)
                    }
                    "next" -> {
                        val c = Calendar.getInstance().apply { set(curYear, curMonth - 1, curDay) }
                        if (mode == "week") c.add(Calendar.DAY_OF_MONTH, 7) else c.add(Calendar.MONTH, 1)
                        targetYear = c.get(Calendar.YEAR)
                        targetMonth = c.get(Calendar.MONTH) + 1
                        targetDay = c.get(Calendar.DAY_OF_MONTH)
                        editor.putInt("widget_heatmap_year_$widgetId", targetYear)
                        editor.putInt("widget_heatmap_month_$widgetId", targetMonth)
                        editor.putInt("widget_heatmap_day_$widgetId", targetDay)
                    }
                }
                editor.apply()

                val selectedTemplateId =
                    prefs.getString("widget_heatmap_template_$widgetId", "all") ?: "all"
                val cacheHit = tryResolveFromCache(
                    context = context,
                    prefs = prefs,
                    widgetId = widgetId,
                    templateId = selectedTemplateId,
                    year = targetYear,
                    month = targetMonth,
                    day = targetDay,
                )

                val mgr = AppWidgetManager.getInstance(context)
                onUpdate(context, mgr, intArrayOf(widgetId), prefs)

                // Only explicit Refresh invokes the Dart background worker; nav stays 100% cache-bound.
                if (action == "refresh") {
                    val bgIntent = Intent(context, HomeWidgetBackgroundReceiver::class.java).apply {
                        data = uri
                        this.action = "es.antonborri.home_widget.action.BACKGROUND"
                    }
                    HomeWidgetBackgroundReceiver().onReceive(context, bgIntent)
                }
            }
            return
        }
        super.onReceive(context, intent)
    }

    fun resolveFromCache(
        context: Context,
        prefs: SharedPreferences,
        widgetId: Int,
        templateId: String,
        year: Int,
        month: Int,
        day: Int,
    ): Boolean = tryResolveFromCache(context, prefs, widgetId, templateId, year, month, day)

    private fun tryResolveFromCache(
        context: Context,
        prefs: SharedPreferences,
        widgetId: Int,
        templateId: String,
        year: Int,
        month: Int,
        day: Int,
    ): Boolean {
        val cacheFile = File(File(context.filesDir, "home_widget_cache"), "heatmap_cache_$templateId.json")
        val cacheStr = if (cacheFile.exists()) {
            try {
                cacheFile.readText()
            } catch (_: Exception) {
                null
            }
        } else {
            prefs.getString("heatmap_cache_$templateId", null)
        } ?: return false
        return try {
            val cache = JSONObject(cacheStr)
            val mKey = String.format(Locale.US, "%04d-%02d", year, month)
            val months = cache.optJSONObject("months")
            val monthObj = months?.optJSONObject(mKey) ?: return false

            val prevCal = Calendar.getInstance().apply {
                set(year, month - 1, 1)
                add(Calendar.MONTH, -1)
            }
            val nextCal = Calendar.getInstance().apply {
                set(year, month - 1, 1)
                add(Calendar.MONTH, 1)
            }
            val prevMonthKey = String.format(Locale.US, "%04d-%02d", prevCal.get(Calendar.YEAR), prevCal.get(Calendar.MONTH) + 1)
            val nextMonthKey = String.format(Locale.US, "%04d-%02d", nextCal.get(Calendar.YEAR), nextCal.get(Calendar.MONTH) + 1)
            val hasPrevMonth = months.has(prevMonthKey)
            val hasNextMonth = months.has(nextMonthKey)

            val weeks = cache.optJSONObject("weeks")
            var matchedWeekObj: JSONObject? = null
            var matchedWeekKey: String? = null
            if (weeks != null) {
                val targetCal = Calendar.getInstance().apply { set(year, month - 1, day) }
                val targetKey = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(targetCal.time)
                val keys = weeks.keys()
                while (keys.hasNext()) {
                    val wkKey = keys.next()
                    val wkObj = weeks.optJSONObject(wkKey) ?: continue
                    val days = wkObj.optJSONArray("weekDays") ?: continue
                    for (i in 0 until days.length()) {
                        if (days.optJSONObject(i)?.optString("date") == targetKey) {
                            matchedWeekObj = wkObj
                            matchedWeekKey = wkKey
                            break
                        }
                    }
                    if (matchedWeekObj != null) break
                }
            }

            if (matchedWeekObj == null) return false

            var hasPrevWeek = true
            var hasNextWeek = true
            if (weeks != null && matchedWeekKey != null) {
                val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
                val wkDate = fmt.parse(matchedWeekKey)
                if (wkDate != null) {
                    val pWk = Calendar.getInstance().apply { time = wkDate; add(Calendar.DAY_OF_MONTH, -7) }
                    val nWk = Calendar.getInstance().apply { time = wkDate; add(Calendar.DAY_OF_MONTH, 7) }
                    hasPrevWeek = weeks.has(fmt.format(pWk.time))
                    hasNextWeek = weeks.has(fmt.format(nWk.time))
                }
            }

            val merged = JSONObject().apply {
                put("categoryName", cache.optString("categoryName", "All"))
                put("lightAccentColor", cache.optInt("lightAccentColor"))
                put("lightOnPrimaryColor", cache.optInt("lightOnPrimaryColor"))
                put("lightSurfaceHighestColor", cache.optInt("lightSurfaceHighestColor"))
                put("darkAccentColor", cache.optInt("darkAccentColor"))
                put("darkOnPrimaryColor", cache.optInt("darkOnPrimaryColor"))
                put("darkSurfaceHighestColor", cache.optInt("darkSurfaceHighestColor"))
                put("updatedAtMillis", cache.optLong("updatedAtMillis"))
                put("monthLabel", monthObj.optString("monthLabel"))
                put("dayHeaders", monthObj.optJSONArray("dayHeaders"))
                put("cells", monthObj.optJSONArray("cells"))
                put("weekLabel", matchedWeekObj.optString("weekLabel"))
                put("currentHour", matchedWeekObj.optInt("currentHour"))
                put("weekDays", matchedWeekObj.optJSONArray("weekDays"))
                put("hasPrevMonth", hasPrevMonth)
                put("hasNextMonth", hasNextMonth)
                put("hasPrevWeek", hasPrevWeek)
                put("hasNextWeek", hasNextWeek)
            }
            prefs.edit().putString("widget_heatmap_payload_$widgetId", merged.toString()).apply()
            true
        } catch (_: Exception) {
            false
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_heatmap)
            val selectedTemplateId =
                widgetData.getString("widget_heatmap_template_$appWidgetId", "all") ?: "all"
            val mode = widgetData.getString("widget_heatmap_mode_$appWidgetId", "month") ?: "month"

            val rawJson = widgetData.getString("widget_heatmap_payload_$appWidgetId", null)
                ?: widgetData.getString("heatmap_data_$selectedTemplateId", null)
                ?: widgetData.getString("heatmap_data_all", null)

            var accentColor = ContextCompat.getColor(context, R.color.widget_accent)
            var onPrimaryColor = ContextCompat.getColor(context, R.color.widget_accent_on)
            var surfaceHighestColor = ContextCompat.getColor(context, R.color.widget_cell_empty)
            var hasPrev = true
            var hasNext = true

            if (!rawJson.isNullOrEmpty()) {
                try {
                    val json = JSONObject(rawJson)
                    hasPrev = if (mode == "week") {
                        json.optBoolean("hasPrevWeek", true)
                    } else {
                        json.optBoolean("hasPrevMonth", true)
                    }
                    hasNext = if (mode == "week") {
                        json.optBoolean("hasNextWeek", true)
                    } else {
                        json.optBoolean("hasNextMonth", true)
                    }
                    val categoryName = json.optString("categoryName", "All")
                    val periodLabel = if (mode == "week") {
                        json.optString("weekLabel", json.optString("monthLabel", "Activity"))
                    } else {
                        json.optString("monthLabel", "Activity")
                    }
                    val updatedAtMillis = json.optLong("updatedAtMillis", 0L)
                    val isDeviceDark = (context.resources.configuration.uiMode and
                        Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
                    accentColor = if (isDeviceDark) {
                        json.optInt("darkAccentColor", json.optInt("accentColor", accentColor))
                    } else {
                        json.optInt("lightAccentColor", json.optInt("accentColor", accentColor))
                    }
                    onPrimaryColor = if (isDeviceDark) {
                        json.optInt("darkOnPrimaryColor", json.optInt("onPrimaryColor", onPrimaryColor))
                    } else {
                        json.optInt("lightOnPrimaryColor", json.optInt("onPrimaryColor", onPrimaryColor))
                    }
                    surfaceHighestColor = if (isDeviceDark) {
                        json.optInt("darkSurfaceHighestColor", json.optInt("surfaceHighestColor", surfaceHighestColor))
                    } else {
                        json.optInt("lightSurfaceHighestColor", json.optInt("surfaceHighestColor", surfaceHighestColor))
                    }

                    views.setTextViewText(R.id.heatmap_category_chip, "$categoryName ▾")
                    views.setTextViewText(R.id.heatmap_period_title, periodLabel)
                    views.setTextViewText(R.id.heatmap_updated_at, formatUpdatedAt(updatedAtMillis))

                    if (mode == "week") {
                        views.setViewVisibility(R.id.month_view_container, View.GONE)
                        views.setViewVisibility(R.id.week_view_container, View.VISIBLE)
                        bindWeekView(
                            context = context,
                            views = views,
                            appWidgetManager = appWidgetManager,
                            appWidgetId = appWidgetId,
                            json = json,
                            selectedTemplateId = selectedTemplateId,
                            accentColor = accentColor,
                            onPrimaryColor = onPrimaryColor,
                            surfaceHighestColor = surfaceHighestColor,
                        )
                    } else {
                        views.setViewVisibility(R.id.month_view_container, View.VISIBLE)
                        views.setViewVisibility(R.id.week_view_container, View.GONE)
                        bindMonthView(
                            context = context,
                            views = views,
                            appWidgetId = appWidgetId,
                            json = json,
                            selectedTemplateId = selectedTemplateId,
                            accentColor = accentColor,
                            onPrimaryColor = onPrimaryColor,
                            surfaceHighestColor = surfaceHighestColor,
                        )
                    }
                } catch (_: Exception) {
                }
            }

            // Mode toggle styling
            if (mode == "week") {
                views.setInt(R.id.heatmap_mode_week, "setBackgroundResource", R.drawable.widget_chip_bg)
                views.setTextColor(R.id.heatmap_mode_week, ContextCompat.getColor(context, R.color.widget_text_primary))
                views.setInt(R.id.heatmap_mode_month, "setBackgroundColor", Color.TRANSPARENT)
                views.setTextColor(R.id.heatmap_mode_month, ContextCompat.getColor(context, R.color.widget_text_secondary))
            } else {
                views.setInt(R.id.heatmap_mode_month, "setBackgroundResource", R.drawable.widget_chip_bg)
                views.setTextColor(R.id.heatmap_mode_month, ContextCompat.getColor(context, R.color.widget_text_primary))
                views.setInt(R.id.heatmap_mode_week, "setBackgroundColor", Color.TRANSPARENT)
                views.setTextColor(R.id.heatmap_mode_week, ContextCompat.getColor(context, R.color.widget_text_secondary))
            }

            views.setViewVisibility(R.id.heatmap_prev_btn, if (hasPrev) View.VISIBLE else View.INVISIBLE)
            views.setViewVisibility(R.id.heatmap_next_btn, if (hasNext) View.VISIBLE else View.INVISIBLE)

            val legendBitmap = renderLegendBitmap(context, accentColor, surfaceHighestColor)
            views.setImageViewBitmap(R.id.heatmap_legend_image, legendBitmap)

            val baseReq = appWidgetId * 10
            views.setOnClickPendingIntent(
                R.id.heatmap_prev_btn,
                createBgPendingIntent(context, Uri.parse("vidha://widget_action?action=prev&widgetId=$appWidgetId"), baseReq + 1),
            )
            views.setOnClickPendingIntent(
                R.id.heatmap_next_btn,
                createBgPendingIntent(context, Uri.parse("vidha://widget_action?action=next&widgetId=$appWidgetId"), baseReq + 2),
            )
            views.setOnClickPendingIntent(
                R.id.heatmap_mode_week,
                createBgPendingIntent(context, Uri.parse("vidha://widget_action?action=mode_week&widgetId=$appWidgetId"), baseReq + 4),
            )
            views.setOnClickPendingIntent(
                R.id.heatmap_mode_month,
                createBgPendingIntent(context, Uri.parse("vidha://widget_action?action=mode_month&widgetId=$appWidgetId"), baseReq + 5),
            )
            views.setOnClickPendingIntent(
                R.id.heatmap_reload_button,
                createBgPendingIntent(context, Uri.parse("vidha://widget_action?action=refresh&widgetId=$appWidgetId"), baseReq + 6),
            )

            val configIntent = Intent(context, WidgetConfigureActivity::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            }
            val configPi = PendingIntent.getActivity(
                context,
                baseReq + 7,
                configIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.heatmap_category_chip, configPi)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun bindMonthView(
        context: Context,
        views: RemoteViews,
        appWidgetId: Int,
        json: JSONObject,
        selectedTemplateId: String,
        accentColor: Int,
        onPrimaryColor: Int,
        surfaceHighestColor: Int,
    ) {
        val dayHeadersArr = json.optJSONArray("dayHeaders")
        val hdrIds = intArrayOf(
            R.id.weekday_hdr_0, R.id.weekday_hdr_1, R.id.weekday_hdr_2,
            R.id.weekday_hdr_3, R.id.weekday_hdr_4, R.id.weekday_hdr_5, R.id.weekday_hdr_6,
        )
        val defaultHeaders = arrayOf("M", "T", "W", "T", "F", "S", "S")
        for (i in 0 until 7) {
            views.setTextViewText(hdrIds[i], dayHeadersArr?.optString(i) ?: defaultHeaders[i])
        }

        val cellsArr = json.optJSONArray("cells") ?: return
        val totalCells = cellsArr.length()
        val showRow5 = totalCells > 35
        views.setViewVisibility(R.id.month_row_5, if (showRow5) View.VISIBLE else View.GONE)

        val textPrimary = ContextCompat.getColor(context, R.color.widget_text_primary)
        val r = Color.red(accentColor)
        val g = Color.green(accentColor)
        val b = Color.blue(accentColor)
        val opaqueAccent = Color.rgb(r, g, b)
        val opaqueEmpty = Color.rgb(
            Color.red(surfaceHighestColor),
            Color.green(surfaceHighestColor),
            Color.blue(surfaceHighestColor),
        )

        for (i in 0 until 42) {
            val cellId = context.resources.getIdentifier("day_cell_$i", "id", context.packageName)
            val bgId = context.resources.getIdentifier("day_bg_$i", "id", context.packageName)
            val textId = context.resources.getIdentifier("day_text_$i", "id", context.packageName)
            val dotId = context.resources.getIdentifier("day_dot_$i", "id", context.packageName)

            val cell = if (i < totalCells) cellsArr.optJSONObject(i) else null
            val inMonth = cell?.optBoolean("inMonth", false) ?: false

            if (!inMonth || cell == null) {
                views.setViewVisibility(cellId, View.INVISIBLE)
                continue
            }

            views.setViewVisibility(cellId, View.VISIBLE)
            val day = cell.optInt("day", 0)
            val level = cell.optInt("level", 0).coerceIn(0, 4)
            val isToday = cell.optBoolean("isToday", false)
            val dateStr = cell.optString("date", "")

            val bgRgb = if (level == 0) opaqueEmpty else opaqueAccent
            val bgAlpha = when (level) {
                0 -> 64
                1 -> 64
                2 -> 128
                3 -> 191
                else -> 255
            }
            views.setViewVisibility(bgId, View.VISIBLE)
            views.setInt(bgId, "setColorFilter", bgRgb)
            views.setInt(bgId, "setImageAlpha", bgAlpha)

            views.setTextViewText(textId, day.toString())
            views.setTextColor(textId, if (level >= 3) onPrimaryColor else textPrimary)

            if (isToday) {
                views.setViewVisibility(dotId, View.VISIBLE)
                views.setInt(dotId, "setColorFilter", if (level >= 3) onPrimaryColor else opaqueAccent)
            } else {
                views.setViewVisibility(dotId, View.GONE)
            }

            if (dateStr.isNotEmpty()) {
                val launchUri = Uri.parse("vidha://day?date=$dateStr&templateId=$selectedTemplateId")
                views.setOnClickPendingIntent(
                    cellId,
                    createLaunchPendingIntent(context, launchUri, appWidgetId * 100 + i),
                )
            }
        }
    }

    private fun bindWeekView(
        context: Context,
        views: RemoteViews,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        json: JSONObject,
        selectedTemplateId: String,
        accentColor: Int,
        onPrimaryColor: Int,
        surfaceHighestColor: Int,
    ) {
        val weekDays = json.optJSONArray("weekDays")
        val textPrimary = ContextCompat.getColor(context, R.color.widget_text_primary)
        val textSecondary = ContextCompat.getColor(context, R.color.widget_text_secondary)
        val r = Color.red(accentColor)
        val g = Color.green(accentColor)
        val b = Color.blue(accentColor)
        val opaqueAccent = Color.rgb(r, g, b)
        val opaqueEmpty = Color.rgb(
            Color.red(surfaceHighestColor),
            Color.green(surfaceHighestColor),
            Color.blue(surfaceHighestColor),
        )

        if (weekDays != null) {
            for (d in 0 until 7) {
                val hdrId = context.resources.getIdentifier("week_day_hdr_$d", "id", context.packageName)
                val bgId = context.resources.getIdentifier("week_day_hdr_bg_$d", "id", context.packageName)
                val nameId = context.resources.getIdentifier("week_day_hdr_name_$d", "id", context.packageName)
                val numId = context.resources.getIdentifier("week_day_hdr_num_$d", "id", context.packageName)
                val dotId = context.resources.getIdentifier("week_day_hdr_dot_$d", "id", context.packageName)

                val dayObj = weekDays.optJSONObject(d) ?: continue
                val weekdayName = dayObj.optString("weekday", "Mon")
                val dayNum = dayObj.optInt("day", 1)
                val level = dayObj.optInt("level", 0).coerceIn(0, 4)
                val isToday = dayObj.optBoolean("isToday", false)
                val dateStr = dayObj.optString("date", "")

                val bgRgb = if (level == 0) opaqueEmpty else opaqueAccent
                val bgAlpha = when (level) {
                    0 -> 64
                    1 -> 64
                    2 -> 128
                    3 -> 191
                    else -> 255
                }
                views.setInt(bgId, "setColorFilter", bgRgb)
                views.setInt(bgId, "setImageAlpha", bgAlpha)
                views.setTextViewText(nameId, weekdayName)
                views.setTextViewText(numId, dayNum.toString())
                views.setTextColor(
                    nameId,
                    if (level >= 3) onPrimaryColor else if (isToday) opaqueAccent else textSecondary,
                )
                views.setTextColor(numId, if (level >= 3) onPrimaryColor else textPrimary)

                if (isToday) {
                    views.setViewVisibility(dotId, View.VISIBLE)
                    views.setInt(dotId, "setColorFilter", if (level >= 3) onPrimaryColor else opaqueAccent)
                } else {
                    views.setViewVisibility(dotId, View.GONE)
                }

                if (dateStr.isNotEmpty()) {
                    val launchUri = Uri.parse("vidha://day?date=$dateStr&templateId=$selectedTemplateId")
                    views.setOnClickPendingIntent(
                        hdrId,
                        createLaunchPendingIntent(context, launchUri, appWidgetId * 100 + 60 + d),
                    )
                }
            }
        }

        val serviceIntent = Intent(context, WeekHourlyWidgetService::class.java).apply {
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
        }
        views.setRemoteAdapter(R.id.week_hourly_list, serviceIntent)

        val templateIntent = Intent(context, MainActivity::class.java).apply {
            action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
        }
        val templatePi = PendingIntent.getActivity(
            context,
            appWidgetId * 100 + 80,
            templateIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
        )
        views.setPendingIntentTemplate(R.id.week_hourly_list, templatePi)
        appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetId, R.id.week_hourly_list)

        val currentHour = json.optInt(
            "currentHour",
            Calendar.getInstance().get(Calendar.HOUR_OF_DAY),
        )
        val focusHour = (currentHour - 2).coerceIn(0, 23)
        views.setScrollPosition(R.id.week_hourly_list, focusHour)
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

    private fun createBgPendingIntent(context: Context, uri: Uri, requestCode: Int): PendingIntent {
        val intent = Intent(context, HeatmapWidgetProvider::class.java).apply {
            data = uri
            action = ACTION_WIDGET_CONTROL
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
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
        if (sameDay) return "Updated today, $timeStr"

        val yesterdayCal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) }
        val isYesterday = updatedCal.get(Calendar.YEAR) == yesterdayCal.get(Calendar.YEAR) &&
            updatedCal.get(Calendar.DAY_OF_YEAR) == yesterdayCal.get(Calendar.DAY_OF_YEAR)
        if (isYesterday) return "Updated yesterday, $timeStr"

        val dateStr = SimpleDateFormat("MMM d", Locale.getDefault()).format(Date(millis))
        return "Updated $dateStr, $timeStr"
    }

    private fun renderLegendBitmap(
        context: Context,
        accentColor: Int,
        surfaceHighestColor: Int,
    ): Bitmap {
        val textColor = ContextCompat.getColor(context, R.color.widget_text_secondary)
        val emptyColor = Color.argb(
            64,
            Color.red(surfaceHighestColor),
            Color.green(surfaceHighestColor),
            Color.blue(surfaceHighestColor),
        )
        val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textColor
            textSize = 22f
        }

        val lessWidth = textPaint.measureText("Less")
        val moreWidth = textPaint.measureText("More")
        val boxSize = 22f
        val boxGap = 5f
        val sideGap = 10f
        val totalWidth = (lessWidth + sideGap + 5 * boxSize + 4 * boxGap + sideGap + moreWidth).toInt()
        val height = 28

        val bitmap = Bitmap.createBitmap(totalWidth, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val fm = textPaint.fontMetrics
        val baseline = height / 2f - (fm.ascent + fm.descent) / 2f
        canvas.drawText("Less", 0f, baseline, textPaint)

        val r = Color.red(accentColor)
        val g = Color.green(accentColor)
        val b = Color.blue(accentColor)

        var x = lessWidth + sideGap
        val boxTop = (height - boxSize) / 2f
        val boxPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        for (lvl in 0..4) {
            boxPaint.color = when (lvl) {
                0 -> emptyColor
                1 -> Color.argb(64, r, g, b)
                2 -> Color.argb(128, r, g, b)
                3 -> Color.argb(191, r, g, b)
                else -> Color.argb(255, r, g, b)
            }
            val rect = RectF(x, boxTop, x + boxSize, boxTop + boxSize)
            canvas.drawRoundRect(rect, 5f, 5f, boxPaint)
            x += boxSize + boxGap
        }

        canvas.drawText("More", x - boxGap + sideGap, baseline, textPaint)
        return bitmap
    }
}
