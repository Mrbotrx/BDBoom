import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../models/media_item.dart';
import '../providers/app_provider.dart';
import '../providers/playlist_provider.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.item,
    this.playlistContext = const [],
    this.localFilePath,
  });

  final MediaItem item;
  final List<MediaItem> playlistContext;
  final String? localFilePath;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late MediaItem _currentItem;
  late PlaylistProvider _playlistProvider;
  MethodChannel? _methodChannel;
  StreamSubscription<dynamic>? _eventSubscription;

  bool _isBuffering = true;
  bool _isPlaying = true;
  bool _isSeekable = false;
  bool _isFullscreen = false;
  bool _showControls = true;
  String? _errorMessage;

  int _positionMs = 0;
  int _durationMs = 0;
  double _playbackSpeed = 1.0;
  double _volume = 1.0;
  List<Map<String, dynamic>> _audioTracks = [];
  List<Map<String, dynamic>> _subtitleTracks = [];

  Timer? _hideControlsTimer;

  @override
  void initState() {
    super.initState();
    _currentItem = widget.item;
    _playlistProvider = context.read<PlaylistProvider>();
    _playlistProvider.recordRecentlyWatched(_currentItem);

    final preferLandscape = context.read<AppProvider>().preferLandscape;
    if (preferLandscape) {
      _setFullscreen(true);
    }
    _scheduleHideControls();
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _persistVodPosition();
    _eventSubscription?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  void _persistVodPosition() {
    if (!_currentItem.isLive && _durationMs > 0 && _positionMs > 0) {
      _playlistProvider.saveContinueWatchingProgress(
        _currentItem,
        _positionMs,
        _durationMs,
      );
    }
  }

  void _onPlatformViewCreated(int viewId) {
    _methodChannel = MethodChannel('com.bdboom.app/media3_player_$viewId');
    final eventChannel =
        EventChannel('com.bdboom.app/media3_player_events_$viewId');
    _eventSubscription = eventChannel.receiveBroadcastStream().listen(
      _handlePlayerEvent,
      onError: (_) {
        if (mounted) {
          setState(() {
            _isBuffering = false;
            _errorMessage = 'Player event stream interrupted.';
          });
        }
      },
    );
  }

  void _handlePlayerEvent(dynamic rawEvent) {
    if (!mounted || rawEvent is! Map) return;
    final event = Map<String, dynamic>.from(rawEvent);
    final type = event['event'] as String?;

    switch (type) {
      case 'state':
        final state = event['state'] as String?;
        setState(() {
          _isBuffering = state == 'buffering';
          _isPlaying = (event['isPlaying'] as bool?) ?? _isPlaying;
          _isSeekable = (event['isSeekable'] as bool?) ?? _isSeekable;
          if (state == 'ready') _errorMessage = null;
        });
        break;
      case 'playing':
        setState(() {
          _isPlaying = (event['isPlaying'] as bool?) ?? false;
        });
        break;
      case 'progress':
        setState(() {
          _positionMs = (event['positionMs'] as num?)?.toInt() ?? 0;
          _durationMs = (event['durationMs'] as num?)?.toInt() ?? 0;
          _isSeekable = (event['isSeekable'] as bool?) ?? _isSeekable;
        });
        break;
      case 'tracks':
        final audio = (event['audioTracks'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        final subs = (event['subtitleTracks'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        setState(() {
          _audioTracks = audio;
          _subtitleTracks = subs;
        });
        break;
      case 'error':
        setState(() {
          _isBuffering = false;
          _errorMessage =
              (event['message'] as String?) ?? 'Stream playback error.';
        });
        break;
    }
  }

  Future<void> _setFullscreen(bool enabled) async {
    _isFullscreen = enabled;
    if (enabled) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
    }
    if (mounted) setState(() {});
  }

  void _scheduleHideControls() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isPlaying) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _scheduleHideControls();
  }

  Future<void> _switchChannel(MediaItem nextItem) async {
    _persistVodPosition();
    setState(() {
      _currentItem = nextItem;
      _isBuffering = true;
      _errorMessage = null;
      _positionMs = 0;
      _durationMs = 0;
    });
    _playlistProvider.recordRecentlyWatched(nextItem);
    final startPos =
        nextItem.isLive ? 0 : _playlistProvider.getSavedPositionMs(nextItem.id);
    await _methodChannel?.invokeMethod('load', {
      'url': nextItem.streamUrl,
      'headers': nextItem.headers,
      'isLive': nextItem.isLive,
      'startPositionMs': startPos,
    });
  }

  String _formatDuration(int ms) {
    final totalSeconds = (ms / 1000).floor();
    final hours = totalSeconds ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    final secs = totalSeconds % 60;
    if (hours > 0) {
      return '$hours:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final startPosMs = _currentItem.isLive || widget.localFilePath != null
        ? 0
        : _playlistProvider.getSavedPositionMs(_currentItem.id);
    final mediaUrl = widget.localFilePath != null
        ? Uri.file(widget.localFilePath!).toString()
        : _currentItem.streamUrl;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        top: !_isFullscreen,
        bottom: !_isFullscreen,
        child: Column(
          children: [
            Expanded(
              flex: _isFullscreen ? 1 : 0,
              child: AspectRatio(
                aspectRatio: _isFullscreen
                    ? MediaQuery.of(context).size.aspectRatio
                    : 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (defaultTargetPlatform == TargetPlatform.android)
                      AndroidView(
                        viewType: 'com.bdboom.app/media3_player',
                        creationParams: {
                          'url': mediaUrl,
                          'headers': _currentItem.headers,
                          'isLive': _currentItem.isLive,
                          'startPositionMs': startPosMs,
                        },
                        creationParamsCodec: const StandardMessageCodec(),
                        onPlatformViewCreated: _onPlatformViewCreated,
                      )
                    else
                      const Center(
                        child: Text(
                          'Media3 ExoPlayer is available on Android.',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: _toggleControls,
                    ),
                    if (_isBuffering && _errorMessage == null)
                      const Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.accentRed,
                        ),
                      ),
                    if (_errorMessage != null)
                      Container(
                        color: Colors.black87,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppTheme.accentRed,
                              size: 42,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _errorMessage = null;
                                  _isBuffering = true;
                                });
                                _methodChannel?.invokeMethod('retry');
                              },
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    if (_showControls && _errorMessage == null)
                      _buildControlsOverlay(context),
                  ],
                ),
              ),
            ),
            if (!_isFullscreen)
              Expanded(
                child: _buildChannelAndDetailsList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsOverlay(BuildContext context) {
    final canSeek = !_currentItem.isLive && _isSeekable && _durationMs > 0;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withAlpha(190),
            Colors.transparent,
            Colors.black.withAlpha(210),
          ],
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Text(
                  _currentItem.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              if (_currentItem.isLive)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentRed,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              IconButton(
                tooltip: 'Audio & Subtitles',
                icon: const Icon(Icons.subtitles_rounded, color: Colors.white),
                onPressed: _showTracksDialog,
              ),
              IconButton(
                tooltip: 'Volume & Speed',
                icon: const Icon(Icons.tune_rounded, color: Colors.white),
                onPressed: _showSettingsDialog,
              ),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (canSeek)
                IconButton(
                  iconSize: 34,
                  color: Colors.white,
                  icon: const Icon(Icons.replay_10_rounded),
                  onPressed: () {
                    final target = (_positionMs - 10000).clamp(0, _durationMs);
                    _methodChannel?.invokeMethod('seekTo', {'positionMs': target});
                  },
                ),
              const SizedBox(width: 14),
              IconButton(
                iconSize: 48,
                color: Colors.white,
                icon: Icon(
                  _isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_filled_rounded,
                ),
                onPressed: () {
                  _methodChannel?.invokeMethod(_isPlaying ? 'pause' : 'play');
                  _scheduleHideControls();
                },
              ),
              const SizedBox(width: 14),
              if (canSeek)
                IconButton(
                  iconSize: 34,
                  color: Colors.white,
                  icon: const Icon(Icons.forward_10_rounded),
                  onPressed: () {
                    final target = (_positionMs + 10000).clamp(0, _durationMs);
                    _methodChannel?.invokeMethod('seekTo', {'positionMs': target});
                  },
                ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              if (canSeek) ...[
                Text(
                  _formatDuration(_positionMs),
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
                Expanded(
                  child: Slider(
                    activeColor: AppTheme.accentRed,
                    inactiveColor: Colors.white24,
                    value: _positionMs.clamp(0, _durationMs).toDouble(),
                    max: _durationMs.toDouble(),
                    onChanged: (val) {
                      setState(() => _positionMs = val.toInt());
                    },
                    onChangeEnd: (val) {
                      _methodChannel?.invokeMethod(
                        'seekTo',
                        {'positionMs': val.toInt()},
                      );
                      _scheduleHideControls();
                    },
                  ),
                ),
                Text(
                  _formatDuration(_durationMs),
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ] else
                const Expanded(
                  child: Text(
                    'Live Broadcast',
                    style: TextStyle(color: AppTheme.secondaryText, fontSize: 12),
                  ),
                ),
              IconButton(
                icon: Icon(
                  _isFullscreen
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                  color: Colors.white,
                ),
                onPressed: () => _setFullscreen(!_isFullscreen),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showTracksDialog() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.secondaryBackground,
      builder: (ctx) {
        return ListView(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          children: [
            const Text(
              'Audio Tracks',
              style: TextStyle(
                color: AppTheme.accentRed,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_audioTracks.isEmpty)
              const ListTile(title: Text('Default Audio Track')),
            ..._audioTracks.map((t) => ListTile(
                  title: Text('${t['label']} (${t['language']})'),
                  trailing: (t['selected'] == true)
                      ? const Icon(Icons.check_rounded, color: AppTheme.accentRed)
                      : null,
                  onTap: () {
                    _methodChannel?.invokeMethod('selectAudioTrack', {
                      'groupIndex': t['groupIndex'],
                      'trackIndex': t['trackIndex'],
                    });
                    Navigator.of(ctx).pop();
                  },
                )),
            const Divider(),
            const Text(
              'Subtitles',
              style: TextStyle(
                color: AppTheme.accentRed,
                fontWeight: FontWeight.w700,
              ),
            ),
            ListTile(
              title: const Text('Off'),
              onTap: () {
                _methodChannel?.invokeMethod('selectSubtitleTrack', {
                  'groupIndex': -1,
                  'trackIndex': -1,
                });
                Navigator.of(ctx).pop();
              },
            ),
            ..._subtitleTracks.map((t) => ListTile(
                  title: Text('${t['label']} (${t['language']})'),
                  trailing: (t['selected'] == true)
                      ? const Icon(Icons.check_rounded, color: AppTheme.accentRed)
                      : null,
                  onTap: () {
                    _methodChannel?.invokeMethod('selectSubtitleTrack', {
                      'groupIndex': t['groupIndex'],
                      'trackIndex': t['trackIndex'],
                    });
                    Navigator.of(ctx).pop();
                  },
                )),
          ],
        );
      },
    );
  }

  void _showSettingsDialog() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.secondaryBackground,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (_, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Volume: ${(_volume * 100).round()}%'),
                  Slider(
                    value: _volume,
                    activeColor: AppTheme.accentRed,
                    onChanged: (v) {
                      setSheetState(() => _volume = v);
                      setState(() => _volume = v);
                      _methodChannel?.invokeMethod('setVolume', {'volume': v});
                    },
                  ),
                  if (!_currentItem.isLive) ...[
                    const SizedBox(height: 10),
                    const Text('Playback Speed'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [0.75, 1.0, 1.25, 1.5, 2.0].map((speed) {
                        return ChoiceChip(
                          label: Text('${speed}x'),
                          selected: _playbackSpeed == speed,
                          onSelected: (_) {
                            setSheetState(() => _playbackSpeed = speed);
                            setState(() => _playbackSpeed = speed);
                            _methodChannel?.invokeMethod(
                              'setPlaybackSpeed',
                              {'speed': speed},
                            );
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildChannelAndDetailsList() {
    final others = widget.playlistContext
        .where((e) => e.id != _currentItem.id)
        .take(30)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          _currentItem.title,
          style: const TextStyle(
            color: AppTheme.primaryText,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${_currentItem.type.name.toUpperCase()} • ${_currentItem.category}',
          style: const TextStyle(color: AppTheme.secondaryText, fontSize: 12),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            _currentItem.isLive ? 'Switch Channel' : 'Up Next',
            style: const TextStyle(
              color: AppTheme.primaryText,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),
          ...others.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  tileColor: AppTheme.cardBackground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  title: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    item.category,
                    style: const TextStyle(
                      color: AppTheme.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.play_arrow_rounded,
                    color: AppTheme.accentRed,
                  ),
                  onTap: () => _switchChannel(item),
                ),
              )),
        ],
      ],
    );
  }
}
