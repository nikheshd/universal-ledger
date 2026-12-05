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
        showHeatmapConfigDialog(appWidgetManager)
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
