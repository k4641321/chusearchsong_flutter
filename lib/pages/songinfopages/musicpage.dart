import 'dart:async';
import 'dart:developer';

import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PlayMusic extends StatefulWidget {
  final Map<String, dynamic> song;
  final int songid;
  const PlayMusic({super.key, required this.song, required this.songid});

  @override
  State<PlayMusic> createState() => _PlayMusic();
}

class _PlayMusic extends State<PlayMusic> {
  final _musicplayer = AudioPlayer();
  int playerstate = 0;
  double songvalue = 0;
  double position = 0;
  bool _dragging = false;
  bool _isLoading = true;
  bool _loadFailed = false;
  final List<StreamSubscription> _subscription = [];

  bool get _isPlaying => playerstate == PlayerState.playing.index;

  @override
  void initState() {
    super.initState();
    _loadMusic();
  }

  Future<void> _loadMusic() async {
    try {
      await _musicplayer.setReleaseMode(ReleaseMode.stop);
      await _musicplayer.setSourceUrl(
        'https://assets2.lxns.net/chunithm/music/${widget.songid}.mp3',
      );
      log('加载歌曲');
      if (!mounted) return;
      _listenPlayer();
      final Duration? duration = await _musicplayer.getDuration();
      if (!mounted) return;
      setState(() {
        if (duration != null) {
          songvalue = duration.inMilliseconds.toDouble();
        }
        _isLoading = false;
        _loadFailed = false;
      });
    } catch (e) {
      log('$e', name: 'PlayMusic', level: 1000);
      log('歌曲加载失败');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
      await _showLoadErrorDialog();
    }
  }

  void _listenPlayer() {
    _subscription.add(
      _musicplayer.onDurationChanged.listen((duration) {
        if (!mounted) return;
        setState(() {
          songvalue = duration.inMilliseconds.toDouble();
        });
      }),
    );
    _subscription.add(
      _musicplayer.onPositionChanged.listen((p) {
        if (!mounted || _dragging) return;
        final newPos = p.inMilliseconds.toDouble();
        setState(() {
          position = songvalue > 0 && newPos > songvalue ? songvalue : newPos;
        });
      }),
    );
    _subscription.add(
      _musicplayer.onPlayerStateChanged.listen((state) {
        if (!mounted) return;
        setState(() {
          playerstate = state.index;
        });
      }),
    );
    _subscription.add(
      _musicplayer.onPlayerComplete.listen((_) async {
        await _musicplayer.stop();
        if (!mounted) return;
        setState(() {
          playerstate = PlayerState.stopped.index;
          position = 0;
        });
      }),
    );
  }

  Future<void> _retry() async {
    _cancelSubscriptions();
    setState(() {
      _isLoading = true;
      _loadFailed = false;
      position = 0;
      songvalue = 0;
    });
    await _loadMusic();
  }

  Future<void> _showLoadErrorDialog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.error_outline_rounded),
        title: const Text('歌曲加载失败'),
        content: const Text('请检查网络连接后重试'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('返回'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _retry();
            },
            child: const Text('重试'),
          ),
        ],
      ),
    );
  }

  Future<void> _togglePlay() async {
    try {
      if (_isPlaying) {
        await _musicplayer.pause();
      } else {
        if (songvalue > 0 && position >= songvalue - 200) {
          await _musicplayer.seek(Duration.zero);
          if (mounted) {
            setState(() {
              position = 0;
            });
          }
        }
        await _musicplayer.resume();
      }
    } catch (e) {
      log('$e', name: 'musicpage', level: 1000);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('歌曲播放失败 $e')));
    }
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _stopPlayback() async {
    try {
      await _musicplayer.pause();
      await _musicplayer.seek(Duration.zero);
      if (!mounted) return;
      setState(() {
        position = 0;
        playerstate = PlayerState.stopped.index;
      });
    } catch (e) {
      log('$e', name: 'PlayMusic', level: 1000);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('歌曲停止失败 $e')));
    }
  }

  Future<void> _seekTo(double value) async {
    try {
      await _musicplayer.seek(Duration(milliseconds: value.toInt()));
    } catch (e) {
      log('$e', name: 'musicpage', level: 1000);
    }
    if (!mounted) return;
    setState(() {
      position = value;
      _dragging = false;
    });
  }

  Future<void> _skip(double offset) async {
    final double max = songvalue > 0 ? songvalue : 0;
    final double target = (position + offset).clamp(0.0, max).toDouble();
    await _seekTo(target);
  }

  String _formatTime(double milliseconds) {
    if (milliseconds <= 0) return '--:--';
    final duration = Duration(milliseconds: milliseconds.toInt());
    final String minutes = duration.inMinutes.toString().padLeft(2, '0');
    final String seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _cancelSubscriptions() {
    for (final subscription in _subscription) {
      subscription.cancel();
    }
    _subscription.clear();
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    _musicplayer.dispose();
    _controller.dispose();
    super.dispose();
  }

  final ScrollController _controller = ScrollController();

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String title = '${widget.song['title'] ?? '未知曲目'}';
    final String artist = '${widget.song['artist'] ?? '未知曲师'}';
    final double progress = songvalue > 0
        ? (position / songvalue).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: const Text(
          '歌曲试听',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: '停止播放',
            onPressed: (_loadFailed || _isLoading) ? null : _stopPlayback,
            icon: const Icon(Icons.stop_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              cs.primaryContainer.withValues(alpha: isDark ? 0.35 : 0.55),
              cs.surface.withValues(alpha: 0),
            ],
            stops: const [0, 0.55],
          ),
        ),
        child: SafeArea(
          child: Scrollbar(
            controller: _controller,
            radius: const Radius.circular(6),
            child: SingleChildScrollView(
              controller: _controller,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildJacket(context, cs, isDark),
                      const SizedBox(height: 28),
                      _buildSongInfo(context, cs, title, artist),
                      const SizedBox(height: 18),
                      _buildProgress(context, cs, progress),
                      const SizedBox(height: 20),
                      _buildControls(context, cs),
                      const SizedBox(height: 16),
                      _buildStatusHint(cs),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildJacket(BuildContext context, ColorScheme cs, bool isDark) {
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.94, end: 1),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: cs.primary.withValues(alpha: isDark ? 0.28 : 0.22),
                blurRadius: 34,
                spreadRadius: -4,
                offset: const Offset(0, 16),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  kIsWeb
                      ? Image.network(
                          'https://assets2.lxns.net/chunithm/jacket/${widget.songid}.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _jacketFallback(cs),
                        )
                      : CachedNetworkImage(
                          imageUrl:
                              'https://assets2.lxns.net/chunithm/jacket/${widget.songid}.png',
                          fit: BoxFit.cover,
                          fadeInDuration: const Duration(milliseconds: 260),
                          placeholder: (context, url) => Container(
                            color: cs.surfaceContainerHighest,
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: cs.primary,
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) =>
                              _jacketFallback(cs),
                        ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.28),
                          ],
                          stops: const [0.65, 1],
                        ),
                      ),
                    ),
                  ),
                  if (_isPlaying)
                    Positioned(
                      left: 14,
                      top: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _EqualizerBars(color: Colors.white),
                            const SizedBox(width: 6),
                            const Text(
                              '播放中',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _jacketFallback(ColorScheme cs) {
    return Container(
      color: cs.surfaceContainerHighest,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.music_off_rounded,
              size: 46,
              color: cs.onSurfaceVariant.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 10),
            Text(
              '封面加载失败',
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongInfo(
    BuildContext context,
    ColorScheme cs,
    String title,
    String artist,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 23,
            height: 1.25,
            fontWeight: FontWeight.w800,
            color: cs.onSurface,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.mic_rounded, size: 14, color: cs.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgress(BuildContext context, ColorScheme cs, double progress) {
    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 5,
            activeTrackColor: cs.primary,
            inactiveTrackColor: cs.primary.withValues(alpha: 0.16),
            thumbColor: cs.primary,
            overlayColor: cs.primary.withValues(alpha: 0.14),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
            trackShape: const RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            value: songvalue > 0
                ? position.clamp(0.0, songvalue).toDouble()
                : 0,
            min: 0,
            max: songvalue > 0 ? songvalue : 1,
            onChanged: songvalue > 0
                ? (value) {
                    setState(() {
                      _dragging = true;
                      position = value;
                    });
                  }
                : null,
            onChangeEnd: songvalue > 0 ? _seekTo : null,
            allowedInteraction: SliderInteraction.tapAndSlide,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatTime(position),
                style: TextStyle(
                  fontSize: 12,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  fontWeight: FontWeight.w600,
                  color: cs.primary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${(progress * 100).round()}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                _formatTime(songvalue),
                style: TextStyle(
                  fontSize: 12,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  fontWeight: FontWeight.w500,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControls(BuildContext context, ColorScheme cs) {
    final bool enabled = !_loadFailed;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _roundIconButton(
          icon: Icons.replay_10_rounded,
          tooltip: '后退 10 秒',
          onPressed: enabled ? () => _skip(-10000) : null,
          cs: cs,
        ),
        const SizedBox(width: 18),
        _playButton(cs),
        const SizedBox(width: 18),
        _roundIconButton(
          icon: Icons.forward_10_rounded,
          tooltip: '前进 10 秒',
          onPressed: enabled ? () => _skip(10000) : null,
          cs: cs,
        ),
      ],
    );
  }

  Widget _playButton(ColorScheme cs) {
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cs.primary,
            Color.lerp(cs.primary, cs.tertiary, 0.45) ?? cs.primary,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withValues(alpha: 0.42),
            blurRadius: 22,
            spreadRadius: -2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _loadFailed
              ? _retry
              : (_isLoading ? null : _togglePlay),
          child: Center(
            child: _isLoading
                ? SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: cs.onPrimary,
                    ),
                  )
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      _loadFailed
                          ? Icons.refresh_rounded
                          : _isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      key: ValueKey<String>(
                        _loadFailed
                            ? 'failed'
                            : (_isPlaying ? 'playing' : 'paused'),
                      ),
                      size: 42,
                      color: cs.onPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _roundIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    required ColorScheme cs,
  }) {
    return Material(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon),
        iconSize: 24,
        color: cs.onSurface,
        disabledColor: cs.onSurface.withValues(alpha: 0.3),
        padding: const EdgeInsets.all(12),
      ),
    );
  }

  Widget _buildStatusHint(ColorScheme cs) {
    final String text = _loadFailed
        ? '歌曲加载失败，点击播放键重试'
        : _isLoading
        ? '正在加载歌曲…'
        : _isPlaying
        ? '正在播放 · 来自 LXNS'
        : '点击播放按钮开始试听';
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Text(
        text,
        key: ValueKey<String>(text),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12.5,
          height: 1.4,
          color: cs.onSurfaceVariant.withValues(alpha: 0.85),
        ),
      ),
    );
  }
}

/// 播放中显示的跳动音柱，纯装饰。
class _EqualizerBars extends StatefulWidget {
  const _EqualizerBars({required this.color});

  final Color color;

  @override
  State<_EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<_EqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14,
      height: 12,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(3, (index) {
              final double phase = (_controller.value + index * 0.25) % 1;
              final double height =
                  4 + 8 * (phase < 0.5 ? phase * 2 : (1 - phase) * 2);
              return Container(
                width: 3,
                height: height,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
