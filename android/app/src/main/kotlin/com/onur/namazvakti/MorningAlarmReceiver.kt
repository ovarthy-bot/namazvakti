package com.onur.namazvakti

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.random.Random

/** Fires at İmsak, shows the sabah namazı notification, then schedules the next one. */
class MorningAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        // Alarms are cleared on reboot; re-arm from the stored schedule.
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            MorningAlarm.schedule(context)
            return
        }
        if (intent.action != MorningAlarm.ACTION) return

        val timeMs = intent.getLongExtra(MorningAlarm.EXTRA_TIME_MS, System.currentTimeMillis())
        showNotification(context, timeMs)
        MorningAlarm.schedule(context)
    }

    private fun showNotification(context: Context, timeMs: Long) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val clock = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(timeMs))

        val builder: Notification.Builder
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // A channel's sound cannot change after creation, so each sound has
            // its own channel. One is picked at random for each day's alarm.
            val index = Random.nextInt(SOUND_RES.size)
            val channelId = "$CHANNEL_PREFIX$index"
            for (i in SOUND_RES.indices) {
                if (i != index) manager.deleteNotificationChannel("$CHANNEL_PREFIX$i")
            }
            manager.deleteNotificationChannel(OLD_CHANNEL_ID)

            val sound = Uri.parse("android.resource://${context.packageName}/${SOUND_RES[index]}")
            val attributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            manager.createNotificationChannel(
                NotificationChannel(
                    channelId,
                    "Sabah namazı",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "İmsak vaktinde bildirim"
                    setSound(sound, attributes)
                }
            )
            builder = Notification.Builder(context, channelId)
        } else {
            @Suppress("DEPRECATION")
            builder = Notification.Builder(context)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Sabah namazı vakti girdi")
            .setContentText("İmsak: $clock")
            .setAutoCancel(true)
            .build()

        manager.notify(NOTIFICATION_ID, notification)
    }

    companion object {
        private const val CHANNEL_PREFIX = "morning_prayer_bird_"
        private const val OLD_CHANNEL_ID = "morning_prayer"
        private const val NOTIFICATION_ID = 4401

        /** The five parts of the bird sound (res/raw/bird_sound_1..5.mp3). */
        private val SOUND_RES = listOf(
            R.raw.bird_sound_1,
            R.raw.bird_sound_2,
            R.raw.bird_sound_3,
            R.raw.bird_sound_4,
            R.raw.bird_sound_5,
        )
    }
}
