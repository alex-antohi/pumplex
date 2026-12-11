# Sound: report

Date: 11 Dec 2026. Branch: `claude/set-logging-b264c3`. The owner said "you decide and create sounds". Decision row: D188.

## What I decided

- **Option A of `docs/sound-options.md`:** sound for the set family only. No UI clicks (option B), no area music (option C).
- **The design team's pack comes back.** It was in the app for one day (22 Nov 2026) before D41. Its script makes the same files every run, so the 11 old WAV files are byte for byte the same.
- **Two new sounds** from the same script: `first_set` (a thump and a bright 3-note rise) and `set_capped` (a dull, short thud for a set with 0 XP).
- **On by default.** A SOUND button on the BODY card, under EN / RO, turns it off. It is saved on the phone, not in the backup. DELETE CHARACTER keeps it.
- **It never stops your music.** The player asks for no audio focus, so Spotify keeps playing and the set sound mixes in. It follows the media volume.
- **Package:** `audioplayers` 6.7.1, the version from the local pub cache that the app used before. No existing package changed version.

## Sound map

| Moment | Sound |
|---|---|
| A set | the area's sound (`set_riptide` … `set_frostbite`) |
| The 5th, 10th … set | the set sound, then `stamp5` 150 ms later |
| A critical set | `critical` |
| The first set of a session | `first_set` (new) |
| A set past the cap | `set_capped` (new) |
| An undo | `set_back` |
| A level-up | `levelup` |
| SOUND turned on | `ui_toggle` |

## What I built

- `lib/sound.dart`: `Sfx` (the switch, play, a pool of 4 players), `setSounds` (the map), `SoundOut` (the player is behind it, so tests use a recorder).
- Wiring: `_hit` and `_undo` in `lib/views/workout.dart`, the level-up in `lib/main.dart`, the switch load in `lib/store.dart`, the button in `lib/views/setup.dart`.
- Files: `assets/sounds/` (12 WAV, about 440 KB), `tools/moodboard/sounds.mjs`, `docs/moodboard/sounds/`.
- Texts: `sound.on` (SOUND ON, SUNET PORNIT), `sound.off` (SOUND OFF, SUNET OPRIT).

## Test results

- `flutter analyze`: no issues.
- `flutter test`: 497 passed, 14 skipped (the same as before), 0 failed. New: `test/sound_test.dart` (10 tests).
- `flutter build apk --release --split-per-abi`: builds (arm64 17.6 MB). Not heard on a phone yet.

## Open questions for the owner (most important first)

1. **Loudness and feel.** Listen on the phone. If a sound is too loud or too silly, change it in `tools/moodboard/sounds.mjs` and run it again.
2. **On by default?** A first set in a quiet gym can surprise. One tap turns it off.
3. **Silent mode (ticket 07).** Today the phone's silent mode does not mute it (it follows the media volume).
4. **UI sounds (05) and area music (06):** not built; each needs your OK.
