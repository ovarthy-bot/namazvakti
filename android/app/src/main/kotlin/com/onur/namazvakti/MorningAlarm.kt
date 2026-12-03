package com.onur.namazvakti

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import org.json.JSONArray

/**
 * Schedules a notification for the next İmsak (sabah namazı) time only.
 *
 * Reads the schedule that Flutter stores (same key the widget uses), so it
 * works while the app is closed. The receiver reschedules for the next day.
 */
object MorningAlarm {
    const val ACTION = "com.onur.namazvakti.MORNING_ALARM"
    const val EXTRA_TIME_MS = "time_ms"

    private const val PREFS_NAME = "HomeWidgetPreferences"
    private const val KEY_IMSAK_SCHEDULE = "imsak_schedule"
    private const val REQUEST_CODE = 4301

    fun schedule(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val next = nextFajr(context, System.currentTimeMillis())
        if (next == null) {
            alarms.cancel(pendingIntent(context, 0L))
            return
        }
        // Inexact alarm: a few minutes of slack is fine for a notification and
        // needs no exact-alarm permission. It never fires before its time.
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pendingIntent(context, next))
    }

    /** Epoch ms of the next İmsak strictly after [now], or null if none is stored. */
    fun nextFajr(context: Context, now: Long): Long? {
        val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_IMSAK_SCHEDULE, null) ?: return null
        return try {
            val array = JSONArray(raw)
            (0 until array.length())
                .map { array.getLong(it) }
                .filter { it > now }
                .minOrNull()
        } catch (e: Exception) {
            null
        }
    }

    fun pendingIntent(context: Context, timeMs: Long): PendingIntent {
        val intent = Intent(context, MorningAlarmReceiver::class.java)
            .setAction(ACTION)
            .putExtra(EXTRA_TIME_MS, timeMs)
        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
