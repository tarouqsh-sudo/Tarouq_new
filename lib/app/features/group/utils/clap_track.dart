import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// The audience's clapping under the crowd chant: one looping recording
/// that
/// * fades in and out instead of starting and stopping with a cut;
/// * stays loaded between verses (paused, not stopped: [AudioPlayer.stop]
///   releases the decoders, so the next start would come late);
/// * starts on a random clap, then picks up where the last crowd loop left
///   it, so crowd loops don't all open with the same claps;
/// * plays a little under the chant it goes with.
///
/// The player is created on the first [load] or [play].
class ClapTrack {
  /// A row (صف) of clappers on one beat, about 864 ms apart: seven claps,
  /// cut to loop on the beat (the quieter recording, "منخفض").
  ///
  /// A new sound needs a new file name: just_audio copies an asset to its
  /// cache under its name the first time and never refreshes that copy, so
  /// phones that played the old file would keep it, updates included.
  static const asset = 'assets/voices/clapping_row_low.wav';

  /// Under the chant, which plays at full volume.
  static const double volume = 0.7;

  /// About the gap between the recording's claps: a random start at a
  /// multiple of it lands just before a clap.
  static const _clapGap = Duration(milliseconds: 864);

  static const _fadeIn = Duration(milliseconds: 400);
  static const _fadeOut = Duration(milliseconds: 700);

  /// The row tiring while the chant goes on: a gentler fade-out.
  static const slowFadeOut = Duration(seconds: 2);
  static const _fadeStep = Duration(milliseconds: 25);

  final _random = Random();
  AudioPlayer? _player;
  Future<void>? _loading;
  double _speed = 1.0;
  Timer? _fade;

  /// Clapping is wanted: between [play] and [stop].
  bool _on = false;
  bool _disposed = false;

  /// Loads the loop ahead of the first [play], so that one starts at once
  /// too.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    final player = _player ??= AudioPlayer();
    try {
      final length = await player.setAsset(asset);
      await player.setLoopMode(LoopMode.all);
      await player.setVolume(0);
      await player.setSpeed(_speed);
      // A random clap to start on. Seeking here, not in [play], keeps the
      // start instant: a seek takes a few hundred ms.
      if (length != null && length > _clapGap) {
        final claps = length.inMilliseconds ~/ _clapGap.inMilliseconds;
        await player.seek(_clapGap * _random.nextInt(claps));
      }
    } catch (e) {
      debugPrint('👏 clap track: loading failed: $e');
      _loading = null; // the next play tries again
    }
  }

  /// The host's clapping speed.
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await _player?.setSpeed(speed);
  }

  /// Fades the clapping in. Already clapping: carries on, and a fade-out
  /// still running turns back up.
  Future<void> play() async {
    if (_disposed || _on) return;
    _on = true;
    await load();
    final player = _player;
    if (player == null || _disposed || !_on) return;
    if (!player.playing) {
      await player.setVolume(0);
      if (_disposed || !_on) return;
      debugPrint('👏 claps in at ${player.position.inMilliseconds} ms');
      player.play(); // completes only when playback stops
    }
    _fadeTo(volume, _fadeIn);
  }

  /// Fades the clapping out (over [fade], 0.7 s by default), then pauses:
  /// kept loaded for the next verse.
  void stop({Duration? fade}) {
    if (!_on) return;
    _on = false;
    _fadeTo(0, fade ?? _fadeOut, then: () {
      if (_on || _disposed) return;
      debugPrint('👏 claps out');
      _player?.pause();
    });
  }

  /// Silent at once, no fade: everything stops, or the app goes to the
  /// background.
  Future<void> cut() async {
    _on = false;
    _fade?.cancel();
    final player = _player;
    if (player == null || _disposed) return;
    if (player.playing) debugPrint('👏 claps cut');
    await player.setVolume(0);
    await player.pause();
  }

  void _fadeTo(double target, Duration length, {VoidCallback? then}) {
    _fade?.cancel();
    final player = _player;
    if (player == null) return;
    final from = player.volume;
    final steps = max(1, length.inMilliseconds ~/ _fadeStep.inMilliseconds);
    var step = 0;
    _fade = Timer.periodic(_fadeStep, (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      step++;
      // Smoothstep: soft at both ends, no audible corner.
      final t = step / steps;
      player.setVolume(from + (target - from) * t * t * (3 - 2 * t));
      if (step >= steps) {
        timer.cancel();
        then?.call();
      }
    });
  }

  Future<void> dispose() async {
    _disposed = true;
    _on = false;
    _fade?.cancel();
    await _player?.dispose();
  }
}
