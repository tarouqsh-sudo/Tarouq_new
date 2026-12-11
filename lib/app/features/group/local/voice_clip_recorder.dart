import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Records one voice clip at a time, hardened against the `record` plugin
/// getting stuck.
///
/// `record` serialises every call (hasPermission / start / stop / isRecording /
/// getAmplitude) behind a single semaphore. If one native call never returns,
/// every later call waits behind it forever and the mic silently stops
/// responding. `onAmplitudeChanged` makes that likely: its periodic timer fires
/// without waiting for the previous tick, so a slow platform channel piles
/// calls up in front of `start` / `stop`.
///
/// So here:
/// * every call has a timeout,
/// * levels are polled sequentially (at most one call in flight),
/// * each clip gets a fresh [AudioRecorder]; a stuck one is abandoned instead
///   of blocking the next recording.
class VoiceClipRecorder {
  static const Duration _permissionTimeout = Duration(seconds: 30);
  static const Duration _callTimeout = Duration(seconds: 4);
  static const Duration _levelInterval = Duration(milliseconds: 90);

  AudioRecorder? _recorder;
  bool _starting = false;
  bool _owned = true;
  String? _path;
  final StreamController<double> _levels = StreamController<double>.broadcast();

  /// Normalised input level, 0.05 (silence) .. 1.0 (loud), ~11 per second.
  Stream<double> get levels => _levels.stream;

  bool get isActive => _recorder != null;

  static void _log(String message) => debugPrint('🎙️ [VoiceClip] $message');

  /// Starts a new recording. Never throws and never hangs: returns false if
  /// the recorder could not be started.
  Future<bool> start() async {
    if (_starting) {
      _log('start ignored: a start is already in progress');
      return false;
    }
    _starting = true;
    if (_recorder != null) await cancel();

    final recorder = AudioRecorder();
    try {
      final allowed =
          await recorder.hasPermission().timeout(_permissionTimeout);
      if (!allowed) {
        _log('microphone permission denied');
        _abandon(recorder);
        return false;
      }
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await recorder
          .start(
            const RecordConfig(
              encoder: AudioEncoder.aacLc,
              bitRate: 128000,
              sampleRate: 44100,
            ),
            path: path,
          )
          .timeout(_callTimeout);

      _recorder = recorder;
      _owned = true;
      _path = path;
      _log('started');
      _pollLevels(recorder);
      return true;
    } on TimeoutException {
      _log('start timed out — recorder abandoned');
      _abandon(recorder);
      return false;
    } catch (e) {
      _log('start failed: $e');
      _abandon(recorder);
      return false;
    } finally {
      _starting = false;
    }
  }

  /// Follows a recording that someone else started on [recorder] (the موال
  /// button records through the group cubit). The recorder is not disposed
  /// here because we don't own it.
  void attach(AudioRecorder recorder) {
    _recorder = recorder;
    _owned = false;
    _path = null;
    _log('attached to an external recording');
    _pollLevels(recorder);
  }

  /// Stops following an external recording without touching it.
  void detach() {
    _recorder = null;
  }

  /// Stops and returns the clip, or null if nothing usable was recorded.
  Future<File?> stop() async {
    final recorder = _recorder;
    if (recorder == null) return null;
    final owned = _owned;
    final expectedPath = _path;
    _recorder = null; // ends the level polling loop

    try {
      final path = await recorder.stop().timeout(_callTimeout) ?? expectedPath;
      if (owned) _abandon(recorder);
      if (path == null) return null;
      final file = File(path);
      if (await file.exists() && await file.length() > 0) {
        _log('stopped (${await file.length()} bytes)');
        return file;
      }
      _log('stopped but the file is empty');
      return null;
    } on TimeoutException {
      _log('stop timed out — recorder abandoned');
      if (owned) _abandon(recorder);
      return null;
    } catch (e) {
      _log('stop failed: $e');
      if (owned) _abandon(recorder);
      return null;
    }
  }

  /// Stops and deletes whatever was recorded.
  Future<void> cancel() async {
    final file = await stop();
    await deleteClip(file);
  }

  static Future<void> deleteClip(File? file) async {
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } catch (e) {
      _log('could not delete clip: $e');
    }
  }

  Future<void> dispose() async {
    if (_recorder != null) {
      if (_owned) {
        await cancel();
      } else {
        detach();
      }
    }
    await _levels.close();
  }

  Future<void> _pollLevels(AudioRecorder recorder) async {
    while (identical(_recorder, recorder)) {
      try {
        final amp =
            await recorder.getAmplitude().timeout(const Duration(seconds: 1));
        if (!identical(_recorder, recorder) || _levels.isClosed) break;
        // dBFS: about -60 (silence) .. 0 (loud)
        final level = (amp.current + 60) / 60;
        _levels.add(level.isNaN ? 0.05 : level.clamp(0.05, 1.0).toDouble());
      } catch (_) {
        // A missed sample is harmless; keep going.
      }
      await Future.delayed(_levelInterval);
    }
  }

  /// Disposes [recorder] in the background. If it is stuck, dispose may never
  /// complete — that's fine, nobody waits for it.
  void _abandon(AudioRecorder recorder) {
    unawaited(recorder
        .dispose()
        .timeout(const Duration(seconds: 3))
        .then((_) {}, onError: (e) => _log('dispose: $e')));
  }
}
