import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../l10n/l10n.dart';

/// Offline audio player for a song asset (bundled WAV/MP3/AAC).
class AudioBar extends StatefulWidget {
  const AudioBar({super.key, required this.asset, this.stage = false});

  final String asset;
  final bool stage;

  @override
  State<AudioBar> createState() => _AudioBarState();
}

class _AudioBarState extends State<AudioBar> {
  final AudioPlayer _player = AudioPlayer();
  String? _error;
  bool _ready = false;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _player.setAsset(widget.asset);
      await _player.setLoopMode(LoopMode.one);
      if (mounted) setState(() => _ready = true);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    if (_error != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            l10n.audioUnavailable(_error!),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.error),
          ),
        ),
      );
    }

    final foreground = widget.stage ? Colors.white : theme.colorScheme.onSurface;

    return Card(
      color: widget.stage ? Colors.white10 : theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        child: Row(
          children: [
            StreamBuilder<PlayerState>(
              stream: _player.playerStateStream,
              builder: (context, snapshot) {
                final state = snapshot.data;
                final playing = state?.playing ?? false;
                final loading =
                    state?.processingState == ProcessingState.loading || !_ready;
                return IconButton(
                  tooltip: playing ? l10n.pause : l10n.listen,
                  onPressed: !_ready
                      ? null
                      : () => playing ? _player.pause() : _player.play(),
                  icon: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(playing ? Icons.pause_circle : Icons.play_circle,
                          size: 34, color: foreground),
                );
              },
            ),
            Expanded(
              child: StreamBuilder<Duration?>(
                stream: _player.durationStream,
                builder: (context, durationSnapshot) {
                  final duration = durationSnapshot.data ?? Duration.zero;
                  return StreamBuilder<Duration>(
                    stream: _player.positionStream,
                    builder: (context, positionSnapshot) {
                      final position = positionSnapshot.data ?? Duration.zero;
                      final max = duration.inMilliseconds.toDouble();
                      final value = position.inMilliseconds.toDouble().clamp(0, max <= 0 ? 1 : max).toDouble();
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Slider(
                            value: max <= 0 ? 0 : value,
                            max: max <= 0 ? 1 : max,
                            onChanged: max <= 0
                                ? null
                                : (next) => _player.seek(Duration(milliseconds: next.round())),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              children: [
                                Text(
                                  _format(position),
                                  style: theme.textTheme.labelSmall?.copyWith(color: foreground),
                                ),
                                const Spacer(),
                                Text(
                                  _format(duration),
                                  style: theme.textTheme.labelSmall?.copyWith(color: foreground),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
            PopupMenuButton<double>(
              tooltip: l10n.audioSpeed,
              initialValue: _speed,
              onSelected: (value) async {
                setState(() => _speed = value);
                await _player.setSpeed(value);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 0.75, child: Text('0.75×')),
                PopupMenuItem(value: 0.9, child: Text('0.9×')),
                PopupMenuItem(value: 1.0, child: Text('1.0×')),
                PopupMenuItem(value: 1.1, child: Text('1.1×')),
                PopupMenuItem(value: 1.25, child: Text('1.25×')),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '${_speed.toStringAsFixed(2)}×',
                  style: theme.textTheme.labelMedium?.copyWith(color: foreground),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _format(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
