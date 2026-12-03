package com.vidha

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

class HeatmapWidgetProvider : HomeWidgetProvider() {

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

            val rawJson = widgetData.getString("heatmap_data_$selectedTemplateId", null)
                ?: widgetData.getString("heatmap_data_all", null)

            if (rawJson.isNullOrEmpty()) {
                views.setTextViewText(R.id.heatmap_month_title, "Activity")
                views.setTextViewText(R.id.heatmap_category_chip, "All")
                views.setTextViewText(R.id.heatmap_logs_pill, "0 logs")
                views.setTextViewText(R.id.heatmap_summary, "0 active days this month")
                views.setTextViewText(R.id.heatmap_updated_at, "Not synced")
                views.setViewVisibility(R.id.heatmap_image, View.GONE)
                views.setViewVisibility(R.id.heatmap_legend_image, View.GONE)
                views.setViewVisibility(R.id.heatmap_empty_text, View.VISIBLE)
            } else {
                try {
                    val json = JSONObject(rawJson)
                    val monthLabel = json.optString("monthLabel", "Activity")
                    val categoryName = json.optString("categoryName", "All")
                    val totalLogs = json.optInt("totalLogs", 0)
                    val activeDays = json.optInt("activeDays", 0)
                    val updatedAtMillis = json.optLong("updatedAtMillis", 0L)
                    val accentColor = json.optInt(
                        "accentColor",
                        ContextCompat.getColor(context, R.color.widget_accent),
                    )
                    val dayHeadersArr = json.optJSONArray("dayHeaders")
                    val cellsArr = json.optJSONArray("cells")

                    views.setTextViewText(R.id.heatmap_month_title, monthLabel)
                    views.setTextViewText(R.id.heatmap_category_chip, categoryName)
                    val logWord = if (totalLogs == 1) "log" else "logs"
                    views.setTextViewText(R.id.heatmap_logs_pill, "$totalLogs $logWord")
                    views.setTextColor(R.id.heatmap_logs_pill, accentColor)
                    val dayWord = if (activeDays == 1) "day" else "days"
                    views.setTextViewText(
                        R.id.heatmap_summary,
                        "$activeDays active $dayWord this month",
                    )
                    views.setTextViewText(
                        R.id.heatmap_updated_at,
                        formatUpdatedAt(updatedAtMillis),
                    )

                    if (cellsArr != null && cellsArr.length() > 0) {
                        val bitmap = renderHeatmapBitmap(
                            context = context,
                            dayHeadersArr = dayHeadersArr,
                            cellsArr = cellsArr,
                            accentColor = accentColor,
                        )
                        views.setImageViewBitmap(R.id.heatmap_image, bitmap)
                        views.setViewVisibility(R.id.heatmap_image, View.VISIBLE)
                        views.setViewVisibility(R.id.heatmap_empty_text, View.GONE)

                        val legendBitmap = renderLegendBitmap(
                            context = context,
                            accentColor = accentColor,
                        )
                        views.setImageViewBitmap(R.id.heatmap_legend_image, legendBitmap)
                        views.setViewVisibility(R.id.heatmap_legend_image, View.VISIBLE)
                    } else {
                        views.setViewVisibility(R.id.heatmap_image, View.GONE)
                        views.setViewVisibility(R.id.heatmap_legend_image, View.GONE)
                        views.setViewVisibility(R.id.heatmap_empty_text, View.VISIBLE)
                    }
                } catch (_: Exception) {
                    views.setViewVisibility(R.id.heatmap_image, View.GONE)
                    views.setViewVisibility(R.id.heatmap_legend_image, View.GONE)
                    views.setViewVisibility(R.id.heatmap_empty_text, View.VISIBLE)
                }
            }

            val launchUri = Uri.parse("vidha://heatmap?templateId=$selectedTemplateId")
            val launchIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                launchUri,
            )
            views.setOnClickPendingIntent(R.id.widget_heatmap_root, launchIntent)

            val reloadIntent = HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("vidha://refresh_heatmap"),
            )
            views.setOnClickPendingIntent(R.id.heatmap_reload_button, reloadIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun formatUpdatedAt(millis: Long): String {
        if (millis <= 0L) return "Updated just now"
        val updatedCal = Calendar.getInstance().apply { timeInMillis = millis }
        val nowCal = Calendar.getInstance()
        val timeStr = SimpleDateFormat("h:mma", Locale.getDefault())
            .format(Date(millis))
            .lowercase(Locale.getDefault())

        val sameDay = updatedCal.get(Calendar.YEAR) == nowCal.get(Calendar.YEAR) &&
            updatedCal.get(Calendar.DAY_OF_YEAR) == nowCal.get(Calendar.DAY_OF_YEAR)
        if (sameDay) {
            return "today, $timeStr"
        }

        val yesterdayCal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) }
        val isYesterday = updatedCal.get(Calendar.YEAR) == yesterdayCal.get(Calendar.YEAR) &&
            updatedCal.get(Calendar.DAY_OF_YEAR) == yesterdayCal.get(Calendar.DAY_OF_YEAR)
        if (isYesterday) {
            return "yesterday, $timeStr"
        }

        val dateStr = SimpleDateFormat("MMM d", Locale.getDefault()).format(Date(millis))
        return "$dateStr, $timeStr"
    }

    private fun cellBackgroundColor(context: Context, level: Int, accentColor: Int): Int {
        val emptyColor = ContextCompat.getColor(context, R.color.widget_cell_empty)
        val r = Color.red(accentColor)
        val g = Color.green(accentColor)
        val b = Color.blue(accentColor)
        return when (level) {
            0 -> emptyColor
            1 -> Color.argb(64, r, g, b)   // 25%
            2 -> Color.argb(128, r, g, b)  // 50%
            3 -> Color.argb(191, r, g, b)  // 75%
            else -> Color.argb(255, r, g, b) // 100%
        }
    }

    private fun renderHeatmapBitmap(
        context: Context,
        dayHeadersArr: org.json.JSONArray?,
        cellsArr: org.json.JSONArray,
        accentColor: Int,
    ): Bitmap {
        val totalCells = cellsArr.length()
        val cols = 7
        val rows = ((totalCells + cols - 1) / cols).coerceAtLeast(1)

        val width = 700
        val headerHeight = 42
        val cellGap = 12f
        val cellSize = (width - (cols - 1) * cellGap) / cols
        val height = (headerHeight + rows * cellSize + (rows - 1) * cellGap + 6).toInt()

        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val textPrimary = ContextCompat.getColor(context, R.color.widget_text_primary)
        val headerTextColor = ContextCompat.getColor(context, R.color.widget_text_secondary)

        val headerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = headerTextColor
            textSize = 26f
            textAlign = Paint.Align.CENTER
            isFakeBoldText = true
        }

        val defaultHeaders = listOf("M", "T", "W", "T", "F", "S", "S")
        for (c in 0 until cols) {
            val label = dayHeadersArr?.optString(c) ?: defaultHeaders[c]
            val cx = c * (cellSize + cellGap) + cellSize / 2f
            canvas.drawText(label, cx, 26f, headerPaint)
        }

        val cellPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 4.5f
        }
        val dayTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 26f
            textAlign = Paint.Align.CENTER
        }

        val r = Color.red(accentColor)
        val g = Color.green(accentColor)
        val b = Color.blue(accentColor)
        val opaqueAccent = Color.rgb(r, g, b)

        for (i in 0 until totalCells) {
            val cell = cellsArr.optJSONObject(i) ?: continue
            val inMonth = cell.optBoolean("inMonth", false)
            if (!inMonth) continue

            val day = cell.optInt("day", 0)
            val level = cell.optInt("level", 0).coerceIn(0, 4)
            val isToday = cell.optBoolean("isToday", false)

            val row = i / cols
            val col = i % cols
            val left = col * (cellSize + cellGap)
            val top = headerHeight + row * (cellSize + cellGap)
            val rect = RectF(left, top, left + cellSize, top + cellSize)
            val radius = 14f

            cellPaint.color = cellBackgroundColor(context, level, accentColor)
            canvas.drawRoundRect(rect, radius, radius, cellPaint)

            if (isToday) {
                borderPaint.color = if (level >= 3) Color.WHITE else opaqueAccent
                val insetRect = RectF(left + 2.25f, top + 2.25f, left + cellSize - 2.25f, top + cellSize - 2.25f)
                canvas.drawRoundRect(insetRect, radius, radius, borderPaint)
            }

            if (day > 0) {
                dayTextPaint.color = if (level >= 3) Color.WHITE else textPrimary
                dayTextPaint.isFakeBoldText = isToday || level > 1
                val cx = left + cellSize / 2f
                val fm = dayTextPaint.fontMetrics
                val cy = top + cellSize / 2f - (fm.ascent + fm.descent) / 2f
                canvas.drawText(day.toString(), cx, cy, dayTextPaint)
            }
        }

        return bitmap
    }

    private fun renderLegendBitmap(
        context: Context,
        accentColor: Int,
    ): Bitmap {
        val textColor = ContextCompat.getColor(context, R.color.widget_text_secondary)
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

        var x = lessWidth + sideGap
        val boxTop = (height - boxSize) / 2f
        val boxPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        for (lvl in 0..4) {
            boxPaint.color = cellBackgroundColor(context, lvl, accentColor)
            val rect = RectF(x, boxTop, x + boxSize, boxTop + boxSize)
            canvas.drawRoundRect(rect, 5f, 5f, boxPaint)
            x += boxSize + boxGap
        }

        canvas.drawText("More", x - boxGap + sideGap, baseline, textPaint)
        return bitmap
    }
}
