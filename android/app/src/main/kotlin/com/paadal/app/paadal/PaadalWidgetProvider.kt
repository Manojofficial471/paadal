package com.paadal.app.paadal

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.support.v4.media.session.PlaybackStateCompat
import android.widget.RemoteViews
import androidx.media.session.MediaButtonReceiver
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Renders the home-screen widget from state Dart pushes into
 * [HomeWidgetProvider]'s shared prefs (see `PlayerController._syncWidget`).
 *
 * Button taps don't call back into Dart at all — Paadal never plays audio
 * itself (playback happens inside the real Spotify app via App Remote), so
 * instead of reconnecting App Remote from a headless isolate, these buttons
 * send standard Android media-button broadcasts. `audio_service` already
 * runs a foreground MediaSession and registers
 * `com.ryanheise.audioservice.MediaButtonReceiver` for exactly this in
 * AndroidManifest.xml — the same path a Bluetooth headset button uses,
 * which is already wired to PlayerController via PaadalAudioHandler.
 */
class PaadalWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.paadal_widget).apply {
                bindContent(context, this, widgetData)
                bindControls(context, this, widgetData)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun bindContent(context: Context, views: RemoteViews, data: SharedPreferences) {
        val hasTrack = data.getBoolean("widget_has_track", false)
        val title = data.getString("widget_title", null)
        val artist = data.getString("widget_artist", null)
        val artPath = data.getString("widget_art_path", null)

        views.setTextViewText(
            R.id.widget_title,
            if (hasTrack && title != null) title else "Paadal",
        )
        views.setTextViewText(
            R.id.widget_artist,
            if (hasTrack && artist != null) artist else "Open the app to start playing",
        )

        val bitmap = artPath?.let { BitmapFactory.decodeFile(it) }
        if (bitmap != null) {
            views.setImageViewBitmap(R.id.widget_art, bitmap)
        } else {
            views.setImageViewResource(R.id.widget_art, 0)
        }

        val launchIntent = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
        views.setOnClickPendingIntent(R.id.widget_root, launchIntent)
    }

    private fun bindControls(context: Context, views: RemoteViews, data: SharedPreferences) {
        val isPaused = data.getBoolean("widget_is_paused", true)
        views.setImageViewResource(
            R.id.widget_play_pause,
            if (isPaused) R.drawable.ic_widget_play else R.drawable.ic_widget_pause,
        )

        views.setOnClickPendingIntent(
            R.id.widget_prev,
            MediaButtonReceiver.buildMediaButtonPendingIntent(
                context,
                PlaybackStateCompat.ACTION_SKIP_TO_PREVIOUS,
            ),
        )
        views.setOnClickPendingIntent(
            R.id.widget_play_pause,
            MediaButtonReceiver.buildMediaButtonPendingIntent(
                context,
                PlaybackStateCompat.ACTION_PLAY_PAUSE,
            ),
        )
        views.setOnClickPendingIntent(
            R.id.widget_next,
            MediaButtonReceiver.buildMediaButtonPendingIntent(
                context,
                PlaybackStateCompat.ACTION_SKIP_TO_NEXT,
            ),
        )
    }
}
