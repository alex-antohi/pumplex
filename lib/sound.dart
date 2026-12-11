// Sound for the set family (D187, D188; docs/sound-options.md,
// docs/tickets/sound). The design team's chiptune pack, made by
// `node tools/moodboard/sounds.mjs` and copied to assets/sounds.
//
// - On by default; the SOUND button on the BODY card turns it off. Saved on
//   the phone (`sound_on_v1`), not in the backup.
// - It never stops the lifter's music: no audio focus, it mixes in, and it
//   follows the media volume.
// - Tests use a recorder ([Sfx.out]); there is no audio plugin in tests.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The ids to play for a set, in order (the stamp comes after the set
/// sound). Past the cap only a dull thud; a critical set wins over the first
/// set of a session; both replace the area sound.
List<String> setSounds({
  required String area,
  bool critical = false,
  bool first = false,
  bool capped = false,
  bool fifth = false,
}) {
  if (capped) return const ['set_capped'];
  const areas = {'riptide', 'gainsgard', 'rustbelt', 'arcade', 'frostbite'};
  final main = critical
      ? 'critical'
      : first
          ? 'first_set'
          : 'set_${areas.contains(area) ? area : 'gainsgard'}';
  return [main, if (fifth) 'stamp5'];
}

/// Where a sound goes: the phone's speaker, or a recorder in tests.
abstract class SoundOut {
  void play(String id);
}

/// A pool of 4 `audioplayers` players: 4 quick sets all play.
class AudioSoundOut implements SoundOut {
  final _pool = <AudioPlayer>[];
  var _next = 0;
  bool _ready = false;

  /// No audio focus: the lifter's music keeps playing (usage game = media
  /// volume). iOS is not shipped (D3); ambient mixes and keeps silent mode.
  static final context = AudioContext(
    android: const AudioContextAndroid(
      usageType: AndroidUsageType.game,
      contentType: AndroidContentType.sonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  AudioPlayer _player() {
    if (_pool.length < 4) {
      final p = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      p.setAudioContext(context);
      _pool.add(p);
      return p;
    }
    return _pool[_next++ % _pool.length];
  }

  @override
  void play(String id) {
    try {
      if (!_ready) {
        _ready = true;
        AudioPlayer.global.setAudioContext(context);
      }
      final p = _player();
      p.stop().then((_) => p.play(AssetSource('sounds/$id.wav'))).catchError((Object e) {
        debugPrint('sound $id: $e');
      });
    } catch (e) {
      debugPrint('sound $id: $e');
    }
  }
}

abstract final class Sfx {
  static const prefsKey = 'sound_on_v1';

  /// Where sounds go. Tests put a recorder (or nothing) here.
  static SoundOut out = AudioSoundOut();

  /// The SOUND switch (on by default, D188).
  static final on = ValueNotifier<bool>(true);

  static SharedPreferences? _prefs;

  /// Reads the switch from the phone (the store does this on start).
  static void load(SharedPreferences prefs) {
    _prefs = prefs;
    on.value = prefs.getBool(prefsKey) ?? true;
  }

  /// Turns sound on or off and saves it. Turning it on plays `ui_toggle`.
  static void setOn(bool value) {
    on.value = value;
    _prefs?.setBool(prefsKey, value);
    if (value) play('ui_toggle');
  }

  /// Plays sound [id] when the switch is on.
  static void play(String id) {
    if (on.value) out.play(id);
  }

  /// Plays [ids], the first at once and each next one 150 ms later (the
  /// stamp after the set sound).
  static void playAll(List<String> ids) {
    for (final (i, id) in ids.indexed) {
      if (i == 0) {
        play(id);
      } else {
        Timer(Duration(milliseconds: 150 * i), () => play(id));
      }
    }
  }
}
