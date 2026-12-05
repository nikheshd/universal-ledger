package com.vidha

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject

class WeekHourlyWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return WeekHourlyFactory(applicationContext, intent)
    }
}

private class WeekHourlyFactory(
    private val context: Context,
    intent: Intent,
) : RemoteViewsService.RemoteViewsFactory {

    private val appWidgetId: Int = intent.getIntExtra(
        AppWidgetManager.EXTRA_APPWIDGET_ID,
        AppWidgetManager.INVALID_APPWIDGET_ID,
    )

    private var weekDays: JSONArray = JSONArray()
    private var accentColor: Int = Color.parseColor("#A8D5A8")
    private var onPrimaryColor: Int = Color.parseColor("#0F3813")
    private var surfaceHighestColor: Int = Color.parseColor("#2C2E2C")
    private var currentHour: Int = -1
    private var selectedTemplateId: String = "all"

    override fun onCreate() {
        loadData()
    }

    override fun onDataSetChanged() {
        loadData()
    }

    private fun loadData() {
        val prefs = HomeWidgetPlugin.getData(context)
        selectedTemplateId =
            prefs.getString("widget_heatmap_template_$appWidgetId", "all") ?: "all"
        val rawJson = prefs.getString("widget_heatmap_payload_$appWidgetId", null)
            ?: prefs.getString("heatmap_data_$selectedTemplateId", null)
            ?: prefs.getString("heatmap_data_all", null)

        accentColor = ContextCompat.getColor(context, R.color.widget_accent)
        onPrimaryColor = ContextCompat.getColor(context, R.color.widget_accent_on)
        surfaceHighestColor = ContextCompat.getColor(context, R.color.widget_cell_empty)
        currentHour = java.util.Calendar.getInstance().get(java.util.Calendar.HOUR_OF_DAY)
        weekDays = JSONArray()

        if (!rawJson.isNullOrEmpty()) {
            try {
                val json = JSONObject(rawJson)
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
                currentHour = json.optInt("currentHour", currentHour)
                weekDays = json.optJSONArray("weekDays") ?: JSONArray()
            } catch (_: Exception) {
            }
        }
    }

    override fun onDestroy() {}

    override fun getCount(): Int = 24

    override fun getViewAt(position: Int): RemoteViews {
        val rowViews = RemoteViews(context.packageName, R.layout.widget_week_hour_row)
        val hourLabel = String.format("%02d:00", position)
        rowViews.setTextViewText(R.id.week_hour_label, hourLabel)

        val cellIds = intArrayOf(
            R.id.week_hour_cell_0, R.id.week_hour_cell_1, R.id.week_hour_cell_2,
            R.id.week_hour_cell_3, R.id.week_hour_cell_4, R.id.week_hour_cell_5, R.id.week_hour_cell_6,
        )
        val bgIds = intArrayOf(
            R.id.week_hour_bg_0, R.id.week_hour_bg_1, R.id.week_hour_bg_2,
            R.id.week_hour_bg_3, R.id.week_hour_bg_4, R.id.week_hour_bg_5, R.id.week_hour_bg_6,
        )
        val borderIds = intArrayOf(
            R.id.week_hour_border_0, R.id.week_hour_border_1, R.id.week_hour_border_2,
            R.id.week_hour_border_3, R.id.week_hour_border_4, R.id.week_hour_border_5, R.id.week_hour_border_6,
        )
        val countIds = intArrayOf(
            R.id.week_hour_count_0, R.id.week_hour_count_1, R.id.week_hour_count_2,
            R.id.week_hour_count_3, R.id.week_hour_count_4, R.id.week_hour_count_5, R.id.week_hour_count_6,
        )

        val r = Color.red(accentColor)
        val g = Color.green(accentColor)
        val b = Color.blue(accentColor)
        val opaqueEmpty = Color.rgb(
            Color.red(surfaceHighestColor),
            Color.green(surfaceHighestColor),
            Color.blue(surfaceHighestColor),
        )
        val textPrimary = ContextCompat.getColor(context, R.color.widget_text_primary)
        val opaqueAccent = Color.rgb(r, g, b)

        for (dayIdx in 0 until 7) {
            val dayObj = weekDays.optJSONObject(dayIdx)
            val levels = dayObj?.optJSONArray("hourlyLevels")
            val counts = dayObj?.optJSONArray("hourlyCounts")
            val level = levels?.optInt(position, 0)?.coerceIn(0, 4) ?: 0
            val count = counts?.optInt(position, 0) ?: 0
            val isToday = dayObj?.optBoolean("isToday", false) ?: false
            val dateStr = dayObj?.optString("date", "") ?: ""

            val bgRgb = if (level == 0) opaqueEmpty else opaqueAccent
            val bgAlpha = when (level) {
                0 -> 64
                1 -> 64
                2 -> 128
                3 -> 191
                else -> 255
            }
            rowViews.setInt(bgIds[dayIdx], "setColorFilter", bgRgb)
            rowViews.setInt(bgIds[dayIdx], "setImageAlpha", bgAlpha)

            if (count > 0) {
                rowViews.setTextViewText(countIds[dayIdx], count.toString())
                rowViews.setTextColor(
                    countIds[dayIdx],
                    if (level >= 3) onPrimaryColor else textPrimary,
                )
            } else {
                rowViews.setTextViewText(countIds[dayIdx], "")
            }

            if (isToday && position == currentHour) {
                rowViews.setViewVisibility(borderIds[dayIdx], View.VISIBLE)
                rowViews.setInt(
                    borderIds[dayIdx],
                    "setColorFilter",
                    if (level >= 3) onPrimaryColor else opaqueAccent,
                )
            } else {
                rowViews.setViewVisibility(borderIds[dayIdx], View.GONE)
            }

            if (dateStr.isNotEmpty()) {
                val fillInIntent = Intent().apply {
                    data = Uri.parse(
                        "vidha://day?date=$dateStr&hour=$position&templateId=$selectedTemplateId",
                    )
                }
                rowViews.setOnClickFillInIntent(cellIds[dayIdx], fillInIntent)
            }
        }

        return rowViews
    }

    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount(): Int = 1
    override fun getItemId(position: Int): Long = position.toLong()
    override fun hasStableIds(): Boolean = true
}
