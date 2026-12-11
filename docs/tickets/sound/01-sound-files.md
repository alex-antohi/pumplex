# 01 Sound files

Status: done. Needs owner: no.

- Add `first_set` (a bright 3-note rise over a thump) and `set_capped` (a dull, short thud) to `tools/moodboard/sounds.mjs`.
- Run `node tools/moodboard/sounds.mjs`. Copy the WAV files the app plays to `assets/sounds/`, and list the folder in `pubspec.yaml`.
- Done when: the files exist, 16-bit mono 44.1 kHz, peak -3 dBFS; a test checks every id in the sound map has a file.
