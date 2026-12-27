package com.bdboom.app.player

import android.content.Context
import android.graphics.Color
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.annotation.OptIn
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackException
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.common.TrackSelectionOverride
import androidx.media3.common.Tracks
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.DefaultLoadControl
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.exoplayer.trackselection.DefaultTrackSelector
import androidx.media3.ui.AspectRatioFrameLayout
import androidx.media3.ui.PlayerView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView

@OptIn(UnstableApi::class)
class Media3PlatformView(
    private val context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
    creationParams: Map<String, Any?>?
) : PlatformView, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val container: FrameLayout = FrameLayout(context).apply {
        setBackgroundColor(Color.BLACK)
        layoutParams = ViewGroup.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT
        )
    }

    private val playerView: PlayerView = PlayerView(context).apply {
        useController = false
        resizeMode = AspectRatioFrameLayout.RESIZE_MODE_FIT
        setBackgroundColor(Color.BLACK)
        keepScreenOn = true
    }

    private val trackSelector = DefaultTrackSelector(context).apply {
        setParameters(
            buildUponParameters()
                .setAllowVideoMixedMimeTypeAdaptiveness(true)
                .setAllowAudioMixedMimeTypeAdaptiveness(true)
        )
    }

    private val loadControl = DefaultLoadControl.Builder()
        .setBufferDurationsMs(
            15_000,
            50_000,
            2_500,
            5_000
        )
        .setPrioritizeTimeOverSizeThresholds(true)
        .build()

    private val httpDataSourceFactory = DefaultHttpDataSource.Factory()
        .setConnectTimeoutMs(15_000)
        .setReadTimeoutMs(20_000)
        .setAllowCrossProtocolRedirects(true)
        .setUserAgent("BDBoom/1.0.0 (Android; Media3)")

    private val dataSourceFactory = DefaultDataSource.Factory(context, httpDataSourceFactory)
    private val mediaSourceFactory = DefaultMediaSourceFactory(dataSourceFactory)

    private var exoPlayer: ExoPlayer? = null
    private val methodChannel = MethodChannel(messenger, "com.bdboom.app/media3_player_$viewId")
    private val eventChannel = EventChannel(messenger, "com.bdboom.app/media3_player_events_$viewId")
    private var eventSink: EventChannel.EventSink? = null

    private val mainHandler = Handler(Looper.getMainLooper())
    private var isLiveStream: Boolean = false
    private var lastUrl: String? = null
    private var lastHeaders: Map<String, String> = emptyMap()
    private var lastStartPositionMs: Long = 0L
    private var isDisposed = false

    private val positionTicker = object : Runnable {
        override fun run() {
            if (isDisposed) return
            emitProgressEvent()
            mainHandler.postDelayed(this, 500L)
        }
    }

    private val playerListener = object : Player.Listener {
        override fun onPlaybackStateChanged(playbackState: Int) {
            val stateName = when (playbackState) {
                Player.STATE_IDLE -> "idle"
                Player.STATE_BUFFERING -> "buffering"
                Player.STATE_READY -> "ready"
                Player.STATE_ENDED -> "ended"
                else -> "unknown"
            }
            emitEvent(
                mapOf(
                    "event" to "state",
                    "state" to stateName,
                    "isPlaying" to (exoPlayer?.isPlaying ?: false),
                    "isSeekable" to (exoPlayer?.isCurrentMediaItemSeekable ?: false)
                )
            )
        }

        override fun onIsPlayingChanged(isPlaying: Boolean) {
            emitEvent(
                mapOf(
                    "event" to "playing",
                    "isPlaying" to isPlaying
                )
            )
        }

        override fun onTracksChanged(tracks: Tracks) {
            emitTracks(tracks)
        }

        override fun onPlayerError(error: PlaybackException) {
            emitEvent(
                mapOf(
                    "event" to "error",
                    "code" to error.errorCodeName,
                    "message" to (error.localizedMessage ?: "Playback failed. Please retry.")
                )
            )
        }
    }

    init {
        container.addView(
            playerView,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        )

        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
        initPlayer()

        val initialUrl = creationParams?.get("url") as? String
        if (!initialUrl.isNullOrBlank()) {
            @Suppress("UNCHECKED_CAST")
            val headers = (creationParams["headers"] as? Map<String, String>) ?: emptyMap()
            val isLive = (creationParams["isLive"] as? Boolean) ?: false
            val startPos = (creationParams["startPositionMs"] as? Number)?.toLong() ?: 0L
            loadMedia(initialUrl, headers, isLive, startPos)
        }
    }

    private fun initPlayer() {
        val audioAttributes = AudioAttributes.Builder()
            .setUsage(C.USAGE_MEDIA)
            .setContentType(C.AUDIO_CONTENT_TYPE_MOVIE)
            .build()

        exoPlayer = ExoPlayer.Builder(context)
            .setTrackSelector(trackSelector)
            .setLoadControl(loadControl)
            .setMediaSourceFactory(mediaSourceFactory)
            .setAudioAttributes(audioAttributes, true)
            .setHandleAudioBecomingNoisy(true)
            .build().apply {
                addListener(playerListener)
                playWhenReady = true
            }

        playerView.player = exoPlayer
        mainHandler.post(positionTicker)
    }

    private fun loadMedia(
        url: String,
        headers: Map<String, String>,
        isLive: Boolean,
        startPositionMs: Long
    ) {
        val player = exoPlayer ?: return
        lastUrl = url
        lastHeaders = headers
        isLiveStream = isLive
        lastStartPositionMs = startPositionMs

        if (headers.isNotEmpty()) {
            httpDataSourceFactory.setDefaultRequestProperties(headers)
        } else {
            httpDataSourceFactory.setDefaultRequestProperties(emptyMap())
        }

        val uri = Uri.parse(url)
        val lower = url.lowercase()
        val mimeType = when {
            lower.contains(".m3u8") -> MimeTypes.APPLICATION_M3U8
            lower.contains(".mpd") -> MimeTypes.APPLICATION_MPD
            lower.contains(".mp4") -> MimeTypes.VIDEO_MP4
            else -> null
        }

        val builder = MediaItem.Builder()
            .setUri(uri)
            .setMediaId(url)

        if (mimeType != null) {
            builder.setMimeType(mimeType)
        }

        if (isLive) {
            builder.setLiveConfiguration(
                MediaItem.LiveConfiguration.Builder()
                    .setMaxPlaybackSpeed(1.02f)
                    .build()
            )
        }

        player.setMediaItem(builder.build())
        if (!isLive && startPositionMs > 0L) {
            player.seekTo(startPositionMs)
        }
        player.prepare()
        player.play()
    }

    private fun emitProgressEvent() {
        val player = exoPlayer ?: return
        if (player.playbackState == Player.STATE_IDLE) return
        val duration = if (player.duration == C.TIME_UNSET) 0L else player.duration
        val position = player.currentPosition.coerceAtLeast(0L)
        val buffered = player.bufferedPosition.coerceAtLeast(0L)
        emitEvent(
            mapOf(
                "event" to "progress",
                "positionMs" to position,
                "durationMs" to duration,
                "bufferedMs" to buffered,
                "isSeekable" to player.isCurrentMediaItemSeekable
            )
        )
    }

    private fun emitTracks(tracks: Tracks) {
        val audioTracks = mutableListOf<Map<String, Any>>()
        val subtitleTracks = mutableListOf<Map<String, Any>>()

        tracks.groups.forEachIndexed { groupIndex, group ->
            val trackType = group.type
            for (i in 0 until group.length) {
                if (!group.isTrackSupported(i)) continue
                val format = group.getTrackFormat(i)
                val label = format.label
                    ?: format.language
                    ?: if (trackType == C.TRACK_TYPE_AUDIO) "Audio ${audioTracks.size + 1}" else "Subtitle ${subtitleTracks.size + 1}"
                val info = mapOf(
                    "groupIndex" to groupIndex,
                    "trackIndex" to i,
                    "label" to label,
                    "language" to (format.language ?: "und"),
                    "selected" to group.isTrackSelected(i)
                )
                if (trackType == C.TRACK_TYPE_AUDIO) {
                    audioTracks.add(info)
                } else if (trackType == C.TRACK_TYPE_TEXT) {
                    subtitleTracks.add(info)
                }
            }
        }

        emitEvent(
            mapOf(
                "event" to "tracks",
                "audioTracks" to audioTracks,
                "subtitleTracks" to subtitleTracks
            )
        )
    }

    private fun emitEvent(payload: Map<String, Any?>) {
        mainHandler.post {
            if (!isDisposed) {
                eventSink?.success(payload)
            }
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val player = exoPlayer
        when (call.method) {
            "load" -> {
                val url = call.argument<String>("url")
                if (url.isNullOrBlank()) {
                    result.error("INVALID_URL", "Stream URL cannot be empty", null)
                    return
                }
                @Suppress("UNCHECKED_CAST")
                val headers = call.argument<Map<String, String>>("headers") ?: emptyMap()
                val isLive = call.argument<Boolean>("isLive") ?: false
                val startPos = (call.argument<Number>("startPositionMs"))?.toLong() ?: 0L
                loadMedia(url, headers, isLive, startPos)
                result.success(true)
            }
            "play" -> {
                player?.play()
                result.success(true)
            }
            "pause" -> {
                player?.pause()
                result.success(true)
            }
            "seekTo" -> {
                val positionMs = (call.argument<Number>("positionMs"))?.toLong() ?: 0L
                if (player != null && (!isLiveStream || player.isCurrentMediaItemSeekable)) {
                    player.seekTo(positionMs.coerceAtLeast(0L))
                }
                result.success(true)
            }
            "setPlaybackSpeed" -> {
                val speed = (call.argument<Number>("speed"))?.toFloat() ?: 1.0f
                if (player != null && !isLiveStream) {
                    player.playbackParameters = PlaybackParameters(speed.coerceIn(0.5f, 2.0f))
                }
                result.success(true)
            }
            "setVolume" -> {
                val volume = (call.argument<Number>("volume"))?.toFloat() ?: 1.0f
                player?.volume = volume.coerceIn(0.0f, 1.0f)
                result.success(true)
            }
            "setResizeMode" -> {
                val mode = call.argument<String>("mode") ?: "fit"
                playerView.resizeMode = when (mode) {
                    "fill" -> AspectRatioFrameLayout.RESIZE_MODE_FILL
                    "zoom" -> AspectRatioFrameLayout.RESIZE_MODE_ZOOM
                    else -> AspectRatioFrameLayout.RESIZE_MODE_FIT
                }
                result.success(true)
            }
            "selectAudioTrack" -> {
                val groupIdx = call.argument<Int>("groupIndex") ?: -1
                val trackIdx = call.argument<Int>("trackIndex") ?: -1
                val currentTracks = player?.currentTracks
                if (currentTracks != null && groupIdx in 0 until currentTracks.groups.size) {
                    val mediaTrackGroup = currentTracks.groups[groupIdx].mediaTrackGroup
                    trackSelector.parameters = trackSelector.buildUponParameters()
                        .setOverrideForType(TrackSelectionOverride(mediaTrackGroup, trackIdx))
                        .build()
                }
                result.success(true)
            }
            "selectSubtitleTrack" -> {
                val groupIdx = call.argument<Int>("groupIndex") ?: -1
                val trackIdx = call.argument<Int>("trackIndex") ?: -1
                if (groupIdx < 0 || trackIdx < 0) {
                    trackSelector.parameters = trackSelector.buildUponParameters()
                        .setTrackTypeDisabled(C.TRACK_TYPE_TEXT, true)
                        .build()
                } else {
                    val currentTracks = player?.currentTracks
                    if (currentTracks != null && groupIdx in 0 until currentTracks.groups.size) {
                        val mediaTrackGroup = currentTracks.groups[groupIdx].mediaTrackGroup
                        trackSelector.parameters = trackSelector.buildUponParameters()
                            .setTrackTypeDisabled(C.TRACK_TYPE_TEXT, false)
                            .setOverrideForType(TrackSelectionOverride(mediaTrackGroup, trackIdx))
                            .build()
                    }
                }
                result.success(true)
            }
            "retry" -> {
                val url = lastUrl
                if (url != null) {
                    val resumePos = if (isLiveStream) 0L else (player?.currentPosition ?: lastStartPositionMs)
                    loadMedia(url, lastHeaders, isLiveStream, resumePos)
                }
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun getView(): View = container

    override fun dispose() {
        isDisposed = true
        mainHandler.removeCallbacks(positionTicker)
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        playerView.player = null
        exoPlayer?.removeListener(playerListener)
        exoPlayer?.release()
        exoPlayer = null
    }
}
