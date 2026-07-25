import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'analytics_service.dart';
import 'settings_service.dart';

/// Plays the mala-complete bell. A single reused player, and every call
/// is wrapped so a missing/corrupt asset or a platform audio failure
/// (no output device, codec issue, etc.) never crashes the app — it
/// just silently skips the sound. Callers don't need to check anything
/// first.
class SoundService {
  static const _malaCompleteAsset = 'sounds/mala_complete.mp3';

  static AudioPlayer? _player;

  static AudioPlayer _ensurePlayer() {
    // The clip runs a few seconds and only plays on mala completion —
    // infrequent enough that releasing the native audio resource right
    // after each play (rather than holding it ready between triggers)
    // is the better trade-off.
    final p = _player ??= AudioPlayer(playerId: 'mala_complete')
      ..setReleaseMode(ReleaseMode.release);
    return p;
  }

  static Future<void> playMalaComplete() async {
    try {
      final player = _ensurePlayer();
      final volume = SettingsService.completionSoundVolume.value / 100.0;
      await player.stop();
      // audioplayers otherwise waits up to its own internal 30s for a
      // "prepared" event that never fires on devices/emulators with no
      // live audio output — bound that wait so a bell that can't play
      // fails fast and quiet instead of hanging around for half a
      // minute first.
      await player
          .play(AssetSource(_malaCompleteAsset), volume: volume)
          .timeout(const Duration(seconds: 4));
    } on TimeoutException {
      // Expected on audio-less devices/emulators — not worth a crash
      // report every time.
    } catch (e, s) {
      // Missing asset on a fresh install before it's dropped in, codec
      // failure, etc. — none of these should ever take the app down
      // over a bell sound.
      AppLog.error(e, s, reason: 'mala_complete sound failed');
    }
  }

  static Future<void> dispose() async {
    try {
      await _player?.dispose();
    } catch (_) {}
    _player = null;
  }
}
