import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:media_kit_video/media_kit_video.dart';

import 'texts.dart';
import 'theme.dart';
import 'track_panel.dart';
import 'types.dart';

// The web kit's timings (`shared.ts`), so both players feel the same.
const _hideControls = Duration(milliseconds: 2500);
const _doubleTap = Duration(milliseconds: 300);
const _doubleTapSeek = 10;
const _holdRate = 2.0;
const _flashTime = Duration(milliseconds: 700);
const _levelTime = Duration(milliseconds: 800);
const _brightnessMin = 0.2;
const _brightnessMax = 1.5;
const _levelDragFraction = 0.7;

/// The player of the Android apps: the web player's phone layout on media_kit (libmpv, so MKV and
/// every audio track inside it). The time over the progress bar, the play button in the middle of
/// the bottom row, the track menu and full screen on its right; a tap shows or hides the bar, a
/// double tap on a side moves 10 s (more taps add up), a held finger plays at double speed, and in
/// landscape a vertical drag sets the brightness (left) or the volume (right).
class KitPlayer extends StatefulWidget {
  const KitPlayer({
    super.key,
    required this.source,
    this.language = PlayerLanguage.es,
    this.theme = const PlayerKitTheme(),
    this.title,
    this.caption,
    this.startAt,
    this.subtitles,
    this.preferredSubtitle,
    this.onProgress,
    this.onEnded,
    this.onError,
    this.onBack,
  });

  final PlayerSource source;
  final PlayerLanguage language;
  final PlayerKitTheme theme;

  /// Over the top of the video while the bar shows: the title, and a line under it.
  final String? title;
  final String? caption;

  /// Where to start, or null for the beginning.
  final Duration? startAt;

  /// The OpenSubtitles search, when the account may use it.
  final SubtitleService? subtitles;

  /// A language (`es`) whose subtitle file beside the video is shown at once, when there is one.
  final String? preferredSubtitle;

  /// About once a second while it plays, with the position and the length.
  final void Function(Duration position, Duration duration)? onProgress;
  final VoidCallback? onEnded;
  final void Function(String message)? onError;

  /// The back arrow of the top bar; none when null.
  final VoidCallback? onBack;

  @override
  State<KitPlayer> createState() => _KitPlayerState();
}

/// What a double tap or a held finger shows.
class _Flash {
  const _Flash.seek(this.side, this.seconds) : speed = false;
  const _Flash.speed()
      : side = 0,
        seconds = 0,
        speed = true;

  /// -1 left, 1 right.
  final int side;
  final int seconds;
  final bool speed;
}

class _KitPlayerState extends State<KitPlayer> {
  late final mk.Player _player = mk.Player();
  late final VideoController _video = VideoController(_player);

  /// The video view, to move its subtitles: media_kit reads their padding only once, when it is
  /// built, so a later change goes through `setSubtitleViewPadding`.
  final _videoKey = GlobalKey<VideoState>();
  EdgeInsets? _subtitlePadding;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  late Translate _t = translator(widget.language);

  bool _playing = false;
  bool _buffering = true;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _error;
  DateTime _lastProgress = DateTime.fromMillisecondsSinceEpoch(0);

  bool _controls = true;
  Timer? _hideTimer;
  bool _panelOpen = false;
  double? _scrub;

  DateTime _lastTap = DateTime.fromMillisecondsSinceEpoch(0);
  _Flash? _flash;
  Timer? _flashTimer;
  bool _holding = false;

  double _brightness = 1;
  ({bool brightness, int percent})? _level;
  Timer? _levelTimer;
  ({bool brightness, double startY, double startValue})? _drag;

  MediaTracks? _serverTracks;

  /// The subtitle showing: `file:<id>` (from the server), `mpv:<id>` (inside the file) or null.
  String? _subtitle;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void didUpdateWidget(covariant KitPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.language != widget.language) _t = translator(widget.language);
  }

  Future<void> _open() async {
    final s = _player.stream;
    _subscriptions.addAll([
      s.playing.listen((value) {
        setState(() => _playing = value);
        _scheduleHide();
      }),
      s.buffering.listen((value) => setState(() => _buffering = value)),
      s.duration.listen((value) => setState(() => _duration = value)),
      s.position.listen((value) {
        setState(() => _position = value);
        final now = DateTime.now();
        if (now.difference(_lastProgress) >= const Duration(seconds: 1)) {
          _lastProgress = now;
          widget.onProgress?.call(value, _duration);
        }
      }),
      s.completed.listen((done) {
        if (done) widget.onEnded?.call();
      }),
      s.error.listen((message) {
        if (message.isEmpty || !mounted) return;
        // libmpv reports some recoverable trouble too: only a file that never started is an error.
        if (_duration == Duration.zero) setState(() => _error = message);
        widget.onError?.call(message);
      }),
      s.width.listen((_) => setState(() {})),
      s.height.listen((_) => setState(() {})),
      s.tracks.listen((_) => setState(() {})),
      s.track.listen((_) => setState(() {})),
    ]);
    try {
      await _player.open(mk.Media(widget.source.url, start: widget.startAt));
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
      return;
    }
    unawaited(_loadServerTracks(choose: true));
  }

  /// The server's list of tracks; with `choose`, the preferred subtitle file beside the video shows.
  Future<void> _loadServerTracks({bool choose = false, Set<String>? before}) async {
    final load = widget.source.loadTracks;
    if (load == null) return;
    try {
      final tracks = await load();
      if (!mounted) return;
      setState(() => _serverTracks = tracks);
      final files = tracks.subtitles.where((track) => track.source == 'file').toList();
      SubtitleTrackInfo? pick;
      if (before != null) {
        // A subtitle was just saved: the new one shows at once, as on the web.
        pick = tracks.subtitles.where((track) => !before.contains(track.id)).firstOrNull;
      } else if (choose && widget.preferredSubtitle != null) {
        pick = files.where((track) => track.language.startsWith(widget.preferredSubtitle!)).firstOrNull;
      }
      if (pick != null) await _chooseServerSubtitle(pick);
    } catch (_) {
      // Without the list the menu shows what is inside the file.
    }
  }

  Future<void> _chooseServerSubtitle(SubtitleTrackInfo track) async {
    final url = widget.source.subtitleUrl?.call(track.id);
    if (url == null) return;
    await _player.setSubtitleTrack(mk.SubtitleTrack.uri(url, title: track.title ?? track.language, language: track.language));
    if (mounted) setState(() => _subtitle = 'file:${track.id}');
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _hideTimer?.cancel();
    _flashTimer?.cancel();
    _levelTimer?.cancel();
    _player.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([]);
    super.dispose();
  }

  // ---- The bar ----------------------------------------------------------------------------------

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (!_playing || _panelOpen || _scrub != null) return;
    _hideTimer = Timer(_hideControls, () {
      if (mounted) setState(() => _controls = false);
    });
  }

  void _showControls() {
    setState(() => _controls = true);
    _scheduleHide();
  }

  void _togglePlay() {
    _player.playOrPause();
    _showControls();
  }

  bool get _landscape {
    final size = MediaQuery.sizeOf(context);
    return size.width > size.height;
  }

  Future<void> _toggleFullscreen() async {
    if (_landscape) {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      // Back to free rotation once it is upright.
      Future.delayed(const Duration(seconds: 1), () => SystemChrome.setPreferredOrientations([]));
    } else {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    _showControls();
  }

  void _setPanel(bool open) {
    setState(() => _panelOpen = open);
    if (open) {
      _hideTimer?.cancel();
    } else {
      _scheduleHide();
    }
  }

  // ---- Gestures ---------------------------------------------------------------------------------

  void _onTap(TapUpDetails details) {
    final width = context.size?.width ?? 1;
    final side = details.localPosition.dx < width / 2 ? -1 : 1;
    final now = DateTime.now();
    final flash = _flash;
    final seeking = flash != null && !flash.speed && flash.side == side;
    final paired = now.difference(_lastTap) < _doubleTap;
    if (paired || seeking) {
      _lastTap = DateTime.fromMillisecondsSinceEpoch(0);
      final total = (seeking ? flash.seconds : 0) + side * _doubleTapSeek;
      final target = _position + Duration(seconds: side * _doubleTapSeek);
      _player.seek(target < Duration.zero ? Duration.zero : (target > _duration ? _duration : target));
      _showFlash(_Flash.seek(side, total));
      // The first tap of a pair showed or hid the bar: put it back as it was.
      if (paired) {
        setState(() => _controls = !_controls);
        _scheduleHide();
      }
      return;
    }
    _lastTap = now;
    if (_controls) {
      setState(() => _controls = false);
    } else {
      _showControls();
    }
  }

  void _showFlash(_Flash flash) {
    _flashTimer?.cancel();
    setState(() => _flash = flash);
    if (!flash.speed) {
      _flashTimer = Timer(_flashTime, () {
        if (mounted) setState(() => _flash = null);
      });
    }
  }

  void _onHoldStart(LongPressStartDetails _) {
    _holding = true;
    _player.setRate(_holdRate);
    _showFlash(const _Flash.speed());
  }

  void _onHoldEnd() {
    if (!_holding) return;
    _holding = false;
    _player.setRate(1);
    setState(() => _flash = null);
  }

  void _onDragStart(DragStartDetails details) {
    if (!_landscape) return;
    final width = context.size?.width ?? 1;
    final brightness = details.localPosition.dx < width / 2;
    _levelTimer?.cancel();
    _drag = (
      brightness: brightness,
      startY: details.localPosition.dy,
      startValue: brightness ? _brightness : _player.state.volume / 100,
    );
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final drag = _drag;
    if (drag == null) return;
    final height = context.size?.height ?? 1;
    final change = (drag.startY - details.localPosition.dy) / (height * _levelDragFraction);
    if (drag.brightness) {
      final next = (drag.startValue + change * (_brightnessMax - _brightnessMin)).clamp(_brightnessMin, _brightnessMax);
      setState(() {
        _brightness = next;
        _level = (brightness: true, percent: (next * 100).round());
      });
    } else {
      final next = (drag.startValue + change).clamp(0.0, 1.0);
      _player.setVolume(next * 100);
      setState(() => _level = (brightness: false, percent: (next * 100).round()));
    }
  }

  void _onDragEnd() {
    if (_drag == null) return;
    _drag = null;
    _levelTimer = Timer(_levelTime, () {
      if (mounted) setState(() => _level = null);
    });
  }

  // ---- Tracks -----------------------------------------------------------------------------------

  List<TrackChoice> _audioChoices() {
    final mpv = _player.state.tracks.audio.where((track) => track.id != 'auto' && track.id != 'no').toList();
    final server = _serverTracks?.audio ?? const [];
    final current = _player.state.track.audio.id;
    return [
      for (var i = 0; i < mpv.length; i++)
        TrackChoice(
          key: 'mpv:${mpv[i].id}',
          label: i < server.length ? audioLabel(server[i], _t) : trackName(mpv[i].title, mpv[i].language ?? 'und', i + 1, _t),
          selected: mpv[i].id == current,
          choose: () => _player.setAudioTrack(mpv[i]),
        ),
    ];
  }

  List<TrackChoice> _subtitleChoices() {
    final server = _serverTracks;
    if (server != null && widget.source.subtitleUrl != null) {
      return [
        for (var i = 0; i < server.subtitles.length; i++)
          TrackChoice(
            key: 'file:${server.subtitles[i].id}',
            label: subtitleLabel(server.subtitles[i], i, _t),
            selected: _subtitle == 'file:${server.subtitles[i].id}',
            choose: () => _chooseServerSubtitle(server.subtitles[i]),
          ),
      ];
    }
    final mpv = _player.state.tracks.subtitle.where((track) => track.id != 'auto' && track.id != 'no').toList();
    final current = _player.state.track.subtitle.id;
    return [
      for (var i = 0; i < mpv.length; i++)
        TrackChoice(
          key: 'mpv:${mpv[i].id}',
          label: trackName(mpv[i].title, mpv[i].language ?? 'und', i + 1, _t),
          selected: mpv[i].id == current,
          choose: () async {
            await _player.setSubtitleTrack(mpv[i]);
            if (mounted) setState(() => _subtitle = 'mpv:${mpv[i].id}');
          },
        ),
    ];
  }

  bool get _subtitlesOff {
    if (_serverTracks != null && widget.source.subtitleUrl != null) return _subtitle == null;
    final id = _player.state.track.subtitle.id;
    return id == 'no' || id == 'auto' && _player.state.tracks.subtitle.length <= 2;
  }

  Future<void> _subtitlesNone() async {
    await _player.setSubtitleTrack(mk.SubtitleTrack.no());
    if (mounted) setState(() => _subtitle = null);
  }

  // ---- Layout -----------------------------------------------------------------------------------

  /// Where the subtitles sit in a view of `size`: just above the picture's bottom edge (not the
  /// view's, which in portrait is far below a wide video), and above the bar while it shows. A
  /// change reaches media_kit after this frame.
  EdgeInsets _subtitlePaddingFor(Size size, bool shown) {
    final width = _player.state.width;
    final height = _player.state.height;
    var below = 0.0;
    if (width != null && height != null && width > 0 && height > 0 && size.width.isFinite && size.height.isFinite) {
      final pictureHeight = size.width * height / width;
      if (pictureHeight < size.height) below = (size.height - pictureHeight) / 2;
    }
    final bottom = [below + 16, shown ? 96.0 : 20.0].reduce((a, b) => a > b ? a : b);
    final padding = EdgeInsets.fromLTRB(24, 0, 24, bottom);
    if (padding != _subtitlePadding) {
      _subtitlePadding = padding;
      WidgetsBinding.instance.addPostFrameCallback((_) => _videoKey.currentState?.setSubtitleViewPadding(padding));
    }
    return padding;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final landscape = _landscape;
    final shown = _controls || !_playing;
    final current = _scrub != null ? Duration(milliseconds: (_scrub! * _duration.inMilliseconds).round()) : _position;
    final progress = _duration.inMilliseconds > 0 ? (current.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0) : 0.0;
    final b = _brightness;
    return DefaultTextStyle(
      style: TextStyle(color: Colors.white, fontFamily: theme.fontFamily, fontSize: 14),
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final padding = _subtitlePaddingFor(box.biggest, shown);
                return ColorFiltered(
                  colorFilter: ColorFilter.matrix([b, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, 1, 0]),
                  child: Video(
                    key: _videoKey,
                    controller: _video,
                    controls: NoVideoControls,
                    fill: Colors.black,
                    subtitleViewConfiguration: SubtitleViewConfiguration(
                      style: TextStyle(
                        fontFamily: theme.fontFamily,
                        fontSize: landscape ? 24 : 18,
                        height: 1.3,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        shadows: const [
                          Shadow(blurRadius: 3, color: Colors.black),
                          Shadow(offset: Offset(1, 1), blurRadius: 1, color: Colors.black),
                          Shadow(offset: Offset(-1, -1), blurRadius: 1, color: Colors.black),
                        ],
                      ),
                      // media_kit shrinks the text by the view's size against 1920×1080 (×0.37 on a
                      // phone); the sizes above are the ones shown.
                      textScaler: TextScaler.noScaling,
                      padding: padding,
                    ),
                  ),
                );
              },
            ),
            // Every gesture of the video, under the bar: only the bar's buttons take their taps.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: _onTap,
              onLongPressStart: _onHoldStart,
              onLongPressEnd: (_) => _onHoldEnd(),
              onLongPressCancel: _onHoldEnd,
              onVerticalDragStart: landscape ? _onDragStart : null,
              onVerticalDragUpdate: landscape ? _onDragUpdate : null,
              onVerticalDragEnd: landscape ? (_) => _onDragEnd() : null,
            ),
            if (_buffering && _error == null)
              Center(child: SizedBox(width: 44, height: 44, child: CircularProgressIndicator(strokeWidth: 3, color: theme.accent))),
            if (_error != null) _ErrorView(text: _t('player.cannotPlay'), detail: _error!, theme: theme),
            _flashView(),
            _levelView(),
            IgnorePointer(
              ignoring: !shown,
              child: AnimatedOpacity(
                opacity: shown ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Color(0xBF000000), Color(0x66000000), Color(0x00000000), Color(0x00000000), Color(0x80000000)],
                            stops: [0, 0.22, 0.42, 0.8, 1],
                          ),
                        ),
                      ),
                    ),
                    _topBar(theme),
                    _bottomBar(theme, current, progress),
                  ],
                ),
              ),
            ),
            if (_panelOpen) ...[
              Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _setPanel(false))),
              Positioned(
                right: 12,
                bottom: 64 + MediaQuery.paddingOf(context).bottom,
                child: TrackPanel(
                  t: _t,
                  theme: theme,
                  audio: _audioChoices(),
                  subtitles: _subtitleChoices(),
                  subtitlesOff: _subtitlesOff,
                  onSubtitlesOff: _subtitlesNone,
                  service: widget.subtitles,
                  language: widget.language,
                  maxHeight: MediaQuery.sizeOf(context).height * 0.6,
                  onClose: () => _setPanel(false),
                  onSaved: () => _loadServerTracks(before: {for (final track in _serverTracks?.subtitles ?? const <SubtitleTrackInfo>[]) track.id}),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _topBar(PlayerKitTheme theme) {
    final padding = MediaQuery.paddingOf(context);
    if (widget.title == null && widget.onBack == null) return const SizedBox.shrink();
    return Positioned(
      top: padding.top + 4,
      left: padding.left + 4,
      right: padding.right + 12,
      child: Row(
        children: [
          if (widget.onBack != null)
            IconButton(
              tooltip: _t('player.back'),
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.title != null)
                  Text(widget.title!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: theme.titleFontFamily ?? theme.fontFamily, fontSize: 16, fontWeight: FontWeight.w600)),
                if (widget.caption != null)
                  Text(widget.caption!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.75))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(PlayerKitTheme theme, Duration current, double progress) {
    final padding = MediaQuery.paddingOf(context);
    final time = '${formatTime(current).isEmpty ? '0:00' : formatTime(current)} / ${formatTime(_duration).isEmpty ? '0:00' : formatTime(_duration)}';
    return Positioned(
      left: padding.left + 14,
      right: padding.right + 14,
      bottom: padding.bottom + 12,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(time, style: const TextStyle(fontSize: 13, fontFeatures: [FontFeature.tabularFigures()])),
          ),
          SizedBox(
            height: 22,
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                activeTrackColor: theme.accent,
                inactiveTrackColor: Colors.white.withValues(alpha: 0.35),
                thumbColor: theme.accent,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                overlayShape: SliderComponentShape.noOverlay,
                trackShape: const RectangularSliderTrackShape(),
              ),
              child: Slider(
                value: progress,
                semanticFormatterCallback: (_) => time,
                onChangeStart: (value) {
                  _hideTimer?.cancel();
                  setState(() => _scrub = value);
                },
                onChanged: (value) => setState(() => _scrub = value),
                onChangeEnd: (value) {
                  _player.seek(Duration(milliseconds: (value * _duration.inMilliseconds).round()));
                  setState(() => _scrub = null);
                  _scheduleHide();
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  tooltip: _playing ? _t('player.pause') : _t('player.play'),
                  onPressed: _togglePlay,
                  iconSize: 30,
                  icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, shadows: const [Shadow(blurRadius: 2, color: Color(0x66000000))]),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: _t('player.tracks'),
                        onPressed: () => _setPanel(!_panelOpen),
                        style: IconButton.styleFrom(backgroundColor: _panelOpen ? Colors.white.withValues(alpha: 0.14) : null),
                        icon: const Icon(Icons.closed_caption_outlined, color: Colors.white),
                      ),
                      IconButton(
                        tooltip: _landscape ? _t('player.exitFullscreen') : _t('player.fullscreen'),
                        onPressed: _toggleFullscreen,
                        icon: Icon(_landscape ? Icons.fullscreen_exit : Icons.fullscreen, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _flashView() {
    final flash = _flash;
    if (flash == null) return const SizedBox.shrink();
    final Widget pill;
    if (flash.speed) {
      pill = _Pill(
        small: true,
        children: [const Icon(Icons.fast_forward_rounded, size: 16, color: Colors.white), Text('${_holdRate.toStringAsFixed(0)}x')],
      );
      return Positioned(top: MediaQuery.paddingOf(context).top + 14, left: 0, right: 0, child: IgnorePointer(child: Center(child: pill)));
    }
    pill = _Pill(
      key: ValueKey('seek-${flash.seconds}'),
      children: [
        Icon(flash.seconds > 0 ? Icons.fast_forward_rounded : Icons.fast_rewind_rounded, size: 20, color: Colors.white),
        Text(flash.seconds > 0 ? '+${flash.seconds} s' : '${flash.seconds} s'),
      ],
    );
    return IgnorePointer(child: Align(alignment: Alignment(flash.side < 0 ? -0.5 : 0.5, 0), child: pill));
  }

  Widget _levelView() {
    final level = _level;
    if (level == null) return const SizedBox.shrink();
    final volume = _player.state.volume;
    return IgnorePointer(
      child: Align(
        alignment: Alignment(level.brightness ? -0.5 : 0.5, 0),
        child: _Pill(children: [
          Icon(
            level.brightness ? Icons.wb_sunny_outlined : (volume <= 0 ? Icons.volume_off : (volume < 50 ? Icons.volume_down : Icons.volume_up)),
            size: 20,
            color: Colors.white,
          ),
          Text('${level.percent}%'),
        ]),
      ),
    );
  }
}

/// The feedback pill of a gesture: an icon and a text on a dark round box, popping in.
class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.children, this.small = false});

  final List<Widget> children;
  final bool small;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
        child: Container(
          padding: small ? const EdgeInsets.fromLTRB(10, 4, 12, 4) : const EdgeInsets.fromLTRB(12, 6, 16, 6),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: small ? 0.5 : 0.55), borderRadius: BorderRadius.circular(999)),
          child: DefaultTextStyle.merge(
            style: TextStyle(fontSize: small ? 13 : 16, fontWeight: FontWeight.w600),
            child: Row(mainAxisSize: MainAxisSize.min, spacing: small ? 6 : 8, children: children),
          ),
        ),
      );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.text, required this.detail, required this.theme});

  final String text;
  final String detail;
  final PlayerKitTheme theme;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 44, color: theme.danger),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(detail, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: theme.muted)),
            ],
          ),
        ),
      );
}
