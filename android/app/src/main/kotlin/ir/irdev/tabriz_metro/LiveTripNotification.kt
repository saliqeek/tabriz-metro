package ir.irdev.tabriz_metro

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build

/**
 * Builds the progress-centric live update (Android 16+) for an active trip:
 * a journey bar with walk, wait and ride segments, station points, a train
 * tracker icon, and a short critical text for the status bar and lock screen.
 */
object LiveTripNotification {
    const val CHANNEL_ID = "trip_active"
    const val ID = 500

    /** Android 16 (API 36) is the first version with Notification.ProgressStyle. */
    fun isSupported(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA

    fun show(
        context: Context,
        channelName: String,
        channelDescription: String,
        title: String,
        text: String,
        shortText: String,
        progress: Int,
        progressMax: Int,
        color: Int,
        segments: List<IntArray>,
        points: List<IntArray>,
    ) {
        if (!isSupported()) return
        val manager = context.getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            CHANNEL_ID,
            channelName,
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = channelDescription
            setShowBadge(false)
            enableVibration(false)
            setSound(null, null)
        }
        manager.createNotificationChannel(channel)

        val builder = Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_metro)
            .setContentTitle(title)
            .setContentText(text)
            .setSubText(channelName)
            .setShortCriticalText(shortText.take(7))
            .setColor(color)
            .setColorized(true)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_NAVIGATION)
            .setContentIntent(openAppIntent(context))

        val style = Notification.ProgressStyle()
            .setStyledByProgress(true)
            .setProgress(progress.coerceIn(0, progressMax))
            .setProgressTrackerIcon(Icon.createWithResource(context, R.drawable.ic_stat_metro))
        for (s in segments) {
            if (s[0] > 0) style.addProgressSegment(Notification.ProgressStyle.Segment(s[0]).setColor(s[1]))
        }
        for (p in points) {
            style.addProgressPoint(Notification.ProgressStyle.Point(p[0]).setColor(p[1]))
        }
        builder.setStyle(style)

        manager.notify(ID, builder.build())
    }

    fun cancel(context: Context) {
        if (!isSupported()) return
        context.getSystemService(NotificationManager::class.java).cancel(ID)
    }

    private fun openAppIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
