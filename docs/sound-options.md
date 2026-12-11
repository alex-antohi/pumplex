# Sound: options

Date: 11 Dec 2026. Status: **decided by the agent** (the owner said "you decide and create sounds"). Decision row: D188.
D187 (sound comes back, it starts with the set tap, it has an on / off switch) and D186 (the set tap) are the base. Owner decisions in `docs/decisions.md` win over this file.

## What already exists

- The design team's sound pack: `docs/moodboard/sounds/` (11 chiptune WAV files), made by `node tools/moodboard/sounds.mjs`. It was in the app from 22 Nov 2026 until D41 removed it the same day.
- The old player: `lib/sound.dart` in commit `1a2f33e` (a pool of 4 `audioplayers` players).
- `audioplayers` 6.7.1 is still in the local pub cache. So it installs offline, with the same version as before.

## 1. Self-grill: the 10 hardest questions

**O** = only the owner can decide. **A** = the agent decided (the owner delegated it on 11 Dec 2026).

| # | Question | Answer | Who |
|---|---|---|---|
| 1 | Which package? D26 asks the owner before a new package. | `audioplayers` 6.7.1: the owner OK'd it once (22 Nov 2026), it is in the pub cache, and the old code used it. The owner said "you decide" for sound. | A |
| 2 | Does a set sound stop my music (Spotify in the headphones)? | It must not. The player asks for **no audio focus** (`AndroidAudioFocus.none`), so other apps keep playing and the set sound mixes in. | A |
| 3 | Which volume does it follow? | The media volume (usage `game`). The volume keys change it while the app is open, and it plays in the headphones with the music. The system stream is often muted and is hard to find. | A |
| 4 | On or off by default? | **On.** The owner asked for sound. The switch is one tap on the BODY card. The pack's README said "off"; that was before the owner asked. | A (owner can flip) |
| 5 | Where is the on / off switch? | On the BODY card, under EN / RO (the same side buttons, D68). There is no menu (D59). Reuse, no new screen. | A |
| 6 | Which moments make a sound? | The set family: a set (area sound), the 5th-mark stamp, a critical set, the first set of a session, a set past the cap, an undo, a level-up. No UI clicks: they add noise and no meaning. | A |
| 7 | Do new sounds come from the design team (D18)? | The pack is theirs, and it stays. The two new sounds (first set, past the cap) are made by the same script, in the same style. The design team can change the script later. | A |
| 8 | Is the setting in the backup? | No. It is a phone setting like the language. DELETE CHARACTER keeps it, like the language (D139). | A |
| 9 | Do fast taps cut each other off? | A pool of 4 players: a new sound takes the next player, so 4 quick sets all play. | A |
| 10 | Should the sound change with reduced motion or the phone's silent mode? | Not with reduced motion (it is not motion). Silent mode on Android does not mute media; the in-app switch does. | **O** (if you want silent mode to mute it) |

## 2. Three options

### Option A (small): the set family, the existing pack

- Sounds: set (per area), stamp5, critical, set_back (undo), levelup. Plus two new ones from the same script: `first_set` and `set_capped`.
- A SOUND button on the BODY card. On by default. Mixes with music.
- Decisions touched: builds D187. Adds the package (D26, delegated).
- Risk: low. A plugin can break the Android build; the build is checked.
- Effort: about half a day.

### Option B (medium): A + UI sounds

- Also `ui_button` on every button and `ui_toggle` on toggles.
- Risk: medium. Many taps a minute; the app gets noisy. It also needs a hook in `Pressable` and `BrutalButton`.
- Effort: about 1 day.

### Option C (bold): A + a music loop per area

- A short chiptune loop per area while the workout is open.
- Risk: high. It fights the lifter's own music, uses the battery, and needs 5 new tracks.
- Effort: days, mostly audio design.

## 3. Recommendation

**Option A.** It gives every set a sound, with no noise elsewhere, and it never stops the lifter's music. B and C can come later as their own decisions.

## 4. Sound map

| Moment | Sound | Note |
|---|---|---|
| A set | `set_<area>` | Riptide, Gainsgard, Rustbelt, Arcade, Frostbite; unknown area: `set_gainsgard`. |
| The 5th, 10th … set | the set sound, then `stamp5` 150 ms later | Like the 5th-mark stamp in the world (D95). |
| A critical set | `critical` | Instead of the area sound. Wins over the first set. |
| The first set of a session | `first_set` (new) | Instead of the area sound. |
| A set past the cap (0 XP) | `set_capped` (new) | A dull, short thud. No stamp. |
| An undo | `set_back` | The hold or the UNDO plate. Nothing at 0 sets. |
| A level-up | `levelup` | With the level-up card. |
| The SOUND button turned on | `ui_toggle` | So the lifter hears it works. |
