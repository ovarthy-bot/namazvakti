package com.onur.namazvakti

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Bundle
import android.util.TypedValue
import android.widget.RemoteViews
import org.json.JSONArray

/**
 * Home-screen widget showing minutes left (HH:MM) until the next prayer.
 *
 * Flutter writes the schedule (home_widget). The widget recomputes the label
 * once per minute, and at each prayer time, using an alarm, so it works while
 * the app is closed. Font size scales with the widget size.
 */
class PrayerWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) {
            render(context, manager, id)
        }
        scheduleNextAlarm(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        render(context, manager, appWidgetId)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH) {
            refreshAll(context)
        }
    }

    override fun onDisabled(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarms.cancel(refreshIntent(context))
    }

    companion object {
        /** Name used by the home_widget plugin for its SharedPreferences file. */
        private const val PREFS_NAME = "HomeWidgetPreferences"
        private const val KEY_SCHEDULE = "prayer_schedule"
        private const val ACTION_REFRESH = "com.onur.namazvakti.ACTION_REFRESH"
        private const val REQUEST_REFRESH = 4201
        private const val MINUTE_MS = 60_000L

        /** Redraws every placed widget. Called from the alarm receiver. */
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, PrayerWidgetProvider::class.java)
            )
            for (id in ids) {
                render(context, manager, id)
            }
            scheduleNextAlarm(context)
        }

        private fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val views = RemoteViews(context.packageName, R.layout.prayer_widget)

            val now = System.currentTimeMillis()
            val next = nextPrayer(readSchedule(context), now)

            val labelText: String
            val bigText: String
            val unitText: String
            val clockLabelText: String
            val clockTimeText: String
            if (next == null) {
                labelText = "Vakit yok"
                bigText = "--"
                unitText = ""
                clockLabelText = ""
                clockTimeText = ""
            } else {
                val minutes = minutesUntil(next.epochMillis, now)
                labelText = "${dative(next.label)} kalan süre"
                bigText = if (minutes < 60) "$minutes" else "${minutes / 60}"
                unitText = if (minutes < 60) {
                    "dk"
                } else {
                    "sa ${(minutes % 60).toString().padStart(2, '0')} dk"
                }
                clockLabelText = "${next.label} Vakti:"
                clockTimeText = clockTime(next.epochMillis)
            }

            // Size all texts in dp (COMPLEX_UNIT_DIP) from the widget's dp bounds
            // so system font_scale cannot overflow or clip the widget box.
            val options = manager.getAppWidgetOptions(id)
            val widthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 110).toFloat()
            val heightDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110).toFloat()
            val usableW = (widthDp - 24f).coerceAtLeast(60f)
            val usableH = (heightDp - 16f).coerceAtLeast(60f)

            val labelDp = minOf(usableH * 0.14f, usableW / 11.0f).coerceIn(12f, 34f)
            val bigDigits = bigText.length.coerceAtLeast(1)
            val unitEm = when {
                unitText.isEmpty() -> 0f
                unitText == "dk" -> 1.5f
                else -> 4.8f
            }
            val bigDp = if (unitEm == 0f) {
                minOf(usableH * 0.45f, usableW / (bigDigits * 0.65f)).coerceIn(28f, 160f)
            } else {
                minOf(
                    usableH * 0.45f,
                    (usableW - 8f) / (bigDigits * 0.62f + unitEm * 0.46f)
                ).coerceIn(24f, 160f)
            }
            val unitDp = if (unitEm == 0f) {
                labelDp
            } else {
                minOf(
                    bigDp * 0.46f,
                    (usableW - 8f - bigDp * bigDigits * 0.62f) / unitEm
                ).coerceIn(12f, 72f)
            }
            val clockLabelDp = labelDp
            val clockLabelWidth = clockLabelText.length * 0.56f * clockLabelDp
            val clockTimeDp = minOf(
                usableH * 0.21f,
                ((usableW - 8f - clockLabelWidth).coerceAtLeast(36f)) / 3.0f
            ).coerceIn(14f, 48f)

            views.setTextViewTextSize(R.id.label_text, TypedValue.COMPLEX_UNIT_DIP, labelDp)
            views.setTextViewTextSize(R.id.big_number, TypedValue.COMPLEX_UNIT_DIP, bigDp)
            views.setTextViewTextSize(R.id.unit_text, TypedValue.COMPLEX_UNIT_DIP, unitDp)
            views.setTextViewTextSize(R.id.clock_label, TypedValue.COMPLEX_UNIT_DIP, clockLabelDp)
            views.setTextViewTextSize(R.id.clock_time, TypedValue.COMPLEX_UNIT_DIP, clockTimeDp)

            views.setTextViewText(R.id.label_text, labelText)
            views.setTextViewText(R.id.big_number, bigText)
            views.setTextViewText(R.id.unit_text, unitText)
            views.setTextViewText(R.id.clock_label, clockLabelText)
            views.setTextViewText(R.id.clock_time, clockTimeText)

            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launch != null) {
                val pending = PendingIntent.getActivity(
                    context,
                    0,
                    launch,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.root, pending)
            }

            manager.updateAppWidget(id, views)
        }

        /**
         * Schedules the next refresh: the next minute boundary, or the next
         * prayer time if that comes first. Inexact alarms are fine here because
         * Doze already limits them.
         */
        private fun scheduleNextAlarm(context: Context) {
            val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()
            val next = nextPrayer(readSchedule(context), now)
            if (next == null) {
                alarms.cancel(refreshIntent(context))
                return
            }
            val nextMinute = (now / MINUTE_MS + 1) * MINUTE_MS + 500L
            val prayerMoment = next.epochMillis + 1000L
            val trigger = if (prayerMoment < nextMinute) prayerMoment else nextMinute
            alarms.setAndAllowWhileIdle(AlarmManager.RTC, trigger, refreshIntent(context))
        }

        private fun refreshIntent(context: Context): PendingIntent {
            val intent = Intent(context, PrayerWidgetProvider::class.java)
                .setAction(ACTION_REFRESH)
            return PendingIntent.getBroadcast(
                context,
                REQUEST_REFRESH,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        /** Whole minutes until [targetMs], rounded up (00:00 only at the moment). */
        private fun minutesUntil(targetMs: Long, nowMs: Long): Long {
            val ms = targetMs - nowMs
            return if (ms <= 0) 0 else (ms + MINUTE_MS - 1) / MINUTE_MS
        }

        /** Dative form used in "Güneş'e kalan süre". Matches PrayerKindLabel in Dart. */
        private fun dative(label: String): String = when (label) {
            "Güneş" -> "Güneş'e"
            "İmsak" -> "İmsak'a"
            "Öğle" -> "Öğle'ye"
            "İkindi" -> "İkindi'ye"
            "Akşam" -> "Akşam'a"
            "Yatsı" -> "Yatsı'ya"
            else -> label
        }

        private fun clockTime(epochMillis: Long): String =
            java.text.SimpleDateFormat("HH:mm", java.util.Locale.getDefault())
                .format(java.util.Date(epochMillis))

        private data class Upcoming(val label: String, val epochMillis: Long)

        private fun readSchedule(context: Context): List<Upcoming> {
            val prefs: SharedPreferences =
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_SCHEDULE, null) ?: return emptyList()
            return try {
                val array = JSONArray(raw)
                (0 until array.length()).map { i ->
                    val item = array.getJSONObject(i)
                    Upcoming(item.getString("n"), item.getLong("t"))
                }
            } catch (e: Exception) {
                emptyList()
            }
        }

        private fun nextPrayer(schedule: List<Upcoming>, now: Long): Upcoming? =
            schedule.firstOrNull { it.epochMillis > now }
    }
}
