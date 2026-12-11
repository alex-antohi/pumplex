# 02 The sound player

Status: done. Needs owner: no.

- `lib/sound.dart`: `Sfx.on` (a `ValueNotifier<bool>`, saved as `sound_on_v1`, default true), `Sfx.play(id)`, `Sfx.playAll(ids)` (the stamp 150 ms after the set sound), `SoundOut` (the real one uses `audioplayers` with the audio context of the spec).
- `setSounds({area, critical, first, capped, fifth})`: the pure sound map.
- Done when: unit tests of `setSounds`; `Sfx.play` does nothing when off.
