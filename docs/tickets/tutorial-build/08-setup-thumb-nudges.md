# 08: Setup thumb nudges

**What to build:** in the Setup, when a step opens, each slider thumb (HEIGHT, MUSCLE, the mode slider) moves a little and back, once (D544). Paint only: a touch stops it, and it never moves the value. No text. The head editor keeps its BEARD / SKIN / HAIR tags (D218). Reduced motion: no nudge. It needs no saved state: every Setup shows it.

**Blocked by:** None (can start immediately, once the build starts).

**Status:** ready-for-agent

- [ ] A flow test opens each Setup step and sees each thumb's value unchanged after the nudge; a drag during the nudge works.
- [ ] With `disableAnimations` there is no nudge.
- [ ] Both flows: the first setup and the profile BODY editor (check whether the editor shows the same sliders; the nudge is for the Setup only).
- [ ] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps. Read the screenshots: the bubble, SKIP and the ring are inside the screen, nothing is clipped or overlaps. EN and RO. Both flows: a new character (setup to Home) and an existing character. Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check.

Brief notes: spec `docs/tickets/tutorial/SPEC.md`. Reuse `CoachBubble`, the swipe row of swipe-log, `showBrutalSheet` and the Menu row widget; no look-alikes. No joke, tagline or flavour lines in any new text; en and ro; the owner reviews the drafts (D283). Run only the touched test files and `flutter analyze lib test`.
