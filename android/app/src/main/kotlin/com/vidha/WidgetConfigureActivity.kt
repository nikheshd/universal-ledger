package com.vidha

import android.app.Activity
import android.app.AlertDialog
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray

class WidgetConfigureActivity : Activity() {

    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)

        appWidgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID

        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }

        val appWidgetManager = AppWidgetManager.getInstance(this)
        val providerClassName = appWidgetManager.getAppWidgetInfo(appWidgetId)?.provider?.className ?: ""

        if (providerClassName.contains("CustomSummaryWidgetProvider")) {
            showGoalSummaryConfigDialog(
                appWidgetManager,
                targetVariant = "customSummary",
                dialogTitle = "Select Custom Summary",
                emptyMessage = "Open Vidha and create a Custom Summary dashboard first.",
                provider = CustomSummaryWidgetProvider(),
            )
        } else if (providerClassName.contains("GoalCompactWidgetProvider")) {
            showGoalSummaryConfigDialog(
                appWidgetManager,
                targetVariant = "ultraCompact",
                dialogTitle = "Select Goal Compact",
                emptyMessage = "Open Vidha and create a goal first.",
                provider = GoalCompactWidgetProvider(),
            )
        } else if (providerClassName.contains("GoalWidgetProvider")) {
            showGoalSummaryConfigDialog(
                appWidgetManager,
                targetVariant = "currentProgress",
                dialogTitle = "Select Goal Progress",
                emptyMessage = "Open Vidha and create a goal first.",
                provider = GoalWidgetProvider(),
            )
        } else {
            showHeatmapConfigDialog(appWidgetManager)
        }
    }

    private fun showGoalSummaryConfigDialog(
        appWidgetManager: AppWidgetManager,
        targetVariant: String,
        dialogTitle: String,
        emptyMessage: String,
        provider: GoalWidgetProvider,
    ) {
        val prefs = HomeWidgetPlugin.getData(this)
        val listStr = prefs.getString("summary_widgets_list", null)

        val labels = mutableListOf<String>()
        val ids = mutableListOf<String>()

        if (!listStr.isNullOrEmpty()) {
            try {
                val arr = JSONArray(listStr)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    if (obj.optString("variant", "currentProgress") != targetVariant) continue
                    val id = obj.optString("id")
                    val title = obj.optString("title")
                    val categoryName = obj.optString("categoryName")
                    if (id.isNotEmpty() && title.isNotEmpty()) {
                        ids.add(id)
                        labels.add(
                            if (categoryName.isNotEmpty()) "$title ($categoryName)" else title,
                        )
                    }
                }
            } catch (_: Exception) {
            }
        }

        if (ids.isEmpty()) {
            AlertDialog.Builder(this)
                .setTitle("None Available")
                .setMessage(emptyMessage)
                .setPositiveButton("OK") { _, _ -> finish() }
                .setOnCancelListener { finish() }
                .show()
            return
        }

        AlertDialog.Builder(this)
            .setTitle(dialogTitle)
            .setItems(labels.toTypedArray()) { _, which ->
                val selectedId = ids[which]
                prefs.edit().putString("widget_summary_id_$appWidgetId", selectedId).apply()
                provider.onUpdate(
                    this,
                    appWidgetManager,
                    intArrayOf(appWidgetId),
                    prefs,
                )
                val resultValue = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                setResult(RESULT_OK, resultValue)
                finish()
            }
            .setOnCancelListener { finish() }
            .show()
    }

    private fun showHeatmapConfigDialog(appWidgetManager: AppWidgetManager) {
        val prefs = HomeWidgetPlugin.getData(this)
        val templatesStr = prefs.getString("templates_list", null)

        val labels = mutableListOf("All Categories")
        val ids = mutableListOf("all")

        if (!templatesStr.isNullOrEmpty()) {
            try {
                val arr = JSONArray(templatesStr)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val id = obj.optString("id")
                    val name = obj.optString("name")
                    if (id.isNotEmpty() && name.isNotEmpty()) {
                        ids.add(id)
                        labels.add(name)
                    }
                }
            } catch (_: Exception) {
            }
        }

        AlertDialog.Builder(this)
            .setTitle("Heatmap Category")
            .setItems(labels.toTypedArray()) { _, which ->
                val selectedId = ids[which]
                prefs.edit()
                    .putString("widget_heatmap_template_$appWidgetId", selectedId)
                    .remove("widget_heatmap_payload_$appWidgetId")
                    .apply()

                val cal = java.util.Calendar.getInstance()
                val year = prefs.getInt("widget_heatmap_year_$appWidgetId", cal.get(java.util.Calendar.YEAR))
                val month = prefs.getInt("widget_heatmap_month_$appWidgetId", cal.get(java.util.Calendar.MONTH) + 1)
                val day = prefs.getInt("widget_heatmap_day_$appWidgetId", cal.get(java.util.Calendar.DAY_OF_MONTH))

                val provider = HeatmapWidgetProvider()
                provider.resolveFromCache(this, prefs, appWidgetId, selectedId, year, month, day)
                provider.onUpdate(
                    this,
                    appWidgetManager,
                    intArrayOf(appWidgetId),
                    prefs,
                )
                val resultValue = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                setResult(RESULT_OK, resultValue)
                finish()
            }
            .setOnCancelListener {
                finish()
            }
            .show()
    }
}
