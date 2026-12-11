# Spec: sound for the set family (option A)

Date: 11 Dec 2026. Source: `docs/sound-options.md`. Decisions: D187, D188.

## Goal

Each set has a short chiptune sound. The sound never stops the lifter's music. One tap turns it off.

## Rules

1. **Package.** `audioplayers` 6.7.1 (pub cache). A pool of 4 players.
2. **Audio context.** Android: usage `game`, content `sonification`, audio focus `none` (mix with other apps). iOS (not shipped, D3): category `ambient`.
3. **Switch.** A SOUND button on the BODY card under EN / RO (setup step 1 and the lifter editor). Lime when on. On by default. Saved on the phone (`sound_on_v1`), not in the backup. DELETE CHARACTER keeps it. Turning it on plays `ui_toggle`.
4. **Sound map.** See `docs/sound-options.md` section 4. Pure function `setSounds(...)` returns the ids to play.
5. **Tests.** No audio plugin in tests: the player is behind `SoundOut`, and tests use a recorder.

## Tickets

| # | Ticket | Needs owner | Status |
|---|---|---|---|
| 01 | Two new sounds in the script, pack copied to `assets/sounds/` | no | done |
| 02 | `lib/sound.dart`: `Sfx`, `SoundOut`, the audio context, `setSounds` | no | done |
| 03 | Play the set family (workout, level-up) | no | done |
| 04 | SOUND button on the BODY card | no | done |
| 05 | UI sounds (option B) | yes | not started |
| 06 | Area music loops (option C) | yes | not started |
| 07 | Mute in the phone's silent mode | yes | not started |
