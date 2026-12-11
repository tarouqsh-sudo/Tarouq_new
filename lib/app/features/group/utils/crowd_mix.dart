import 'package:flutter/foundation.dart';

/// The crowd after a verse, on this phone: the chant (the crowd track,
/// looping until خلوها or the next verse) and the row's claps.
///
/// VoicePlayer runs the crowd and sets this. The stage (the claps and the
/// clapping hands), the now-singing pill, خلوها's ring and the your-turn
/// banner follow it.
class CrowdMix extends ChangeNotifier {
  bool _chanting = false;
  bool _clapping = false;
  bool _chantLoading = false;
  bool _nextPoetAway = false;
  bool _muted = false;

  /// The chant's volume while the room waits for an away poet.
  static const double waitingChant = 0.35;

  /// The crowd track loops.
  bool get chanting => _chanting;

  /// The row claps: with the chant, alone while the chant loads, and a few
  /// seconds more when it fails.
  bool get clapping => _clapping;

  /// The verse ended and its crowd track hasn't started yet.
  bool get chantLoading => _chantLoading;

  /// The poet whose turn it is has dropped off (their grace period).
  bool get nextPoetAway => _nextPoetAway;

  /// The crowd runs and waits for that away poet: "بانتظار عودة …".
  bool get waiting =>
      _nextPoetAway && (_chanting || _clapping || _chantLoading);

  /// This phone mutes the crowd (remembered in PreferencesBox). The hands
  /// still clap; verses, cues and the turn tone still play.
  bool get muted => _muted;

  /// The row claps (and the hands clap).
  bool get clapsOn => _clapping && !_nextPoetAway;

  /// The claps sound on this phone.
  bool get clapsAudible => clapsOn && !_muted;

  double get chantVolume => _muted
      ? 0
      : _nextPoetAway
          ? waitingChant
          : 1.0;

  void update({
    bool? chanting,
    bool? clapping,
    bool? chantLoading,
    bool? nextPoetAway,
    bool? muted,
  }) {
    final changed = (chanting != null && chanting != _chanting) ||
        (clapping != null && clapping != _clapping) ||
        (chantLoading != null && chantLoading != _chantLoading) ||
        (nextPoetAway != null && nextPoetAway != _nextPoetAway) ||
        (muted != null && muted != _muted);
    if (!changed) return;
    _chanting = chanting ?? _chanting;
    _clapping = clapping ?? _clapping;
    _chantLoading = chantLoading ?? _chantLoading;
    _nextPoetAway = nextPoetAway ?? _nextPoetAway;
    _muted = muted ?? _muted;
    notifyListeners();
  }

  /// No crowd: a new verse, خلوها, or everything stopping.
  void quiet() => update(chanting: false, clapping: false, chantLoading: false);
}
