package com.mobkitchen.mob_kitchen

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * Native Android receiver for cooking timer alarms.
 *
 * Uses AlarmManager.setAlarmClock + WakeLock + ALARM audio channel +
 * fullScreenIntent so the device reliably wakes the screen, rings, and vibrates
 * even when locked or in Doze mode.
 */
class TimerAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(EXTRA_ID, 0)
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "Timer Finished!"
        val body = intent.getStringExtra(EXTRA_BODY) ?: "Your cooking timer is ready!"

        Log.d(TAG, "onReceive firing alarm id=$id title=$title")

        val powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        var cpuLock: PowerManager.WakeLock? = null

        try {
            // Keep CPU alive long enough to build and post the notification.
            cpuLock = powerManager?.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "$TAG:cpu_$id"
            )?.apply {
                setReferenceCounted(false)
                acquire(8_000L)
            }

            // Explicitly wake the screen so lock-screen alerts appear immediately
            // even on OEM ROMs (Samsung / Xiaomi / Oppo) that delay passive notifications.
            // Uses a timed acquire() so the screen stays lit briefly without leaking.
            if (powerManager?.isInteractive == false) {
                @Suppress("DEPRECATION")
                val wake = powerManager.newWakeLock(
                    PowerManager.SCREEN_BRIGHT_WAKE_LOCK or
                        PowerManager.ACQUIRE_CAUSES_WAKEUP or
                        PowerManager.ON_AFTER_RELEASE,
                    "$TAG:screen_$id"
                )
                wake.setReferenceCounted(false)
                wake.acquire(5_000L)
            }

            showAlarmNotification(context, id, title, body)
        } catch (t: Throwable) {
            Log.e(TAG, "Error handling timer alarm id=$id", t)
        } finally {
            try {
                if (cpuLock?.isHeld == true) cpuLock.release()
            } catch (_: Throwable) {}
        }
    }

    companion object {
        private const val TAG = "TimerAlarmReceiver"
        const val CHANNEL_ID = "cook_timers_alarm_v3"
        const val CHANNEL_NAME = "Cooking Timers"
        const val CHANNEL_DESCRIPTION = "High-priority alerts when a cooking step timer finishes."
        private val LEGACY_CHANNEL_IDS = listOf("cook_timers_channel", "cook_timers_alarm_v2")

        const val ACTION_TIMER_ALARM = "com.mobkitchen.mob_kitchen.ACTION_TIMER_ALARM"
        const val EXTRA_ID = "timer_alarm_id"
        const val EXTRA_TITLE = "timer_alarm_title"
        const val EXTRA_BODY = "timer_alarm_body"
        const val EXTRA_FROM_TIMER_ALARM = "from_timer_alarm"

        private val VIBRATION_PATTERN = longArrayOf(0L, 600L, 250L, 600L, 250L, 600L)

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return

            for (legacyId in LEGACY_CHANNEL_IDS) {
                try {
                    manager.deleteNotificationChannel(legacyId)
                } catch (_: Throwable) {}
            }

            val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)

            val audioAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()

            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = CHANNEL_DESCRIPTION
                enableVibration(true)
                vibrationPattern = VIBRATION_PATTERN
                enableLights(true)
                setShowBadge(true)
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
                setSound(alarmUri, audioAttributes)
            }

            manager.createNotificationChannel(channel)
        }

        fun showAlarmNotification(context: Context, id: Int, title: String, body: String) {
            ensureChannel(context)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(EXTRA_FROM_TIMER_ALARM, true)
                putExtra(EXTRA_ID, id)
            }

            val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val contentPendingIntent = PendingIntent.getActivity(
                context,
                id,
                launchIntent,
                piFlags
            )

            val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)

            val builder = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setSound(alarmUri)
                .setVibrate(VIBRATION_PATTERN)
                .setAutoCancel(true)
                .setOnlyAlertOnce(false)
                .setTicker(title)
                .setWhen(System.currentTimeMillis())
                .setShowWhen(true)
                .setContentIntent(contentPendingIntent)

            // Allow waking the lock screen on Android 10–16 when permitted.
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
                NotificationManagerCompat.from(context).canUseFullScreenIntent()
            ) {
                builder.setFullScreenIntent(contentPendingIntent, true)
            }

            try {
                NotificationManagerCompat.from(context).notify(id, builder.build())
            } catch (sec: SecurityException) {
                Log.e(TAG, "POST_NOTIFICATIONS permission denied for id=$id", sec)
            }
        }

        private fun buildAlarmBroadcastIntent(
            context: Context,
            id: Int,
            title: String,
            body: String
        ): Intent {
            return Intent(context, TimerAlarmReceiver::class.java).apply {
                action = ACTION_TIMER_ALARM
                putExtra(EXTRA_ID, id)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
            }
        }

        fun schedule(
            context: Context,
            id: Int,
            title: String,
            body: String,
            triggerAtMillis: Long
        ): Boolean {
            ensureChannel(context)
            cancel(context, id)

            val alarmManager =
                context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false

            val broadcastPi = PendingIntent.getBroadcast(
                context,
                id,
                buildAlarmBroadcastIntent(context, id, title, body),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val showIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_FROM_TIMER_ALARM, true)
            }
            val showPi = PendingIntent.getActivity(
                context,
                id,
                showIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            return try {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                    alarmManager.canScheduleExactAlarms()
                ) {
                    val info = AlarmManager.AlarmClockInfo(triggerAtMillis, showPi)
                    alarmManager.setAlarmClock(info, broadcastPi)
                    Log.d(TAG, "Scheduled alarmClock id=$id at=$triggerAtMillis")
                    true
                } else {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        broadcastPi
                    )
                    Log.w(TAG, "Exact alarms unavailable; scheduled allowWhileIdle id=$id")
                    true
                }
            } catch (t: Throwable) {
                Log.e(TAG, "setAlarmClock failed for id=$id, falling back", t)
                try {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        broadcastPi
                    )
                    true
                } catch (_: Throwable) {
                    try {
                        alarmManager.setAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtMillis,
                            broadcastPi
                        )
                        true
                    } catch (err: Throwable) {
                        Log.e(TAG, "All AlarmManager strategies failed for id=$id", err)
                        false
                    }
                }
            }
        }

        fun isPending(context: Context, id: Int): Boolean {
            val intent = Intent(context, TimerAlarmReceiver::class.java).apply {
                action = ACTION_TIMER_ALARM
            }
            val existing = PendingIntent.getBroadcast(
                context,
                id,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            return existing != null
        }

        fun cancel(context: Context, id: Int) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            val intent = Intent(context, TimerAlarmReceiver::class.java).apply {
                action = ACTION_TIMER_ALARM
            }
            val existing = PendingIntent.getBroadcast(
                context,
                id,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (existing != null) {
                alarmManager?.cancel(existing)
                existing.cancel()
            }
            try {
                NotificationManagerCompat.from(context).cancel(id)
            } catch (_: Throwable) {}
        }
    }
}
