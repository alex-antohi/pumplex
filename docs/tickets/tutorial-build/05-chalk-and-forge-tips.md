# 05: The Tips in CHALK and FORGE

**What to build:** at the first open of CHALK (`showChalkSheet`) the same `CoachBubble` shows at the top of the sheet with "Pick a body part or a tool, then tap ADD IN DAY." and a ring on the body tags. At the first open of FORGE the bubble says "Fill the slots to make your own exercise." with a ring on the MOVE slot. The first tap in the sheet ends the Tip (D602). Each sheet draws its own small teach layer (D644). They count in the 2-per-app-open cap and wait while a Tutorial step is saved as showing (the step is hidden under the sheet).

**Blocked by:** 02 (Tutorial step 1: the shared ring and the teach layer).

**Status:** ready-for-agent

- [ ] A flow test opens CHALK for the first time, sees the line and the ring, taps a tag, and the Tip is gone and never comes back.
- [ ] The same for FORGE from the pencil on a CHALK card.
- [ ] An old character gets neither Tip (marked seen, D604).
- [ ] With TIPS OFF neither shows.
- [ ] `tip.chalk`, `tip.forge` in en and ro.
- [ ] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps. Read the screenshots: the bubble, SKIP and the ring are inside the screen, nothing is clipped or overlaps. EN and RO. Both flows: a new character (setup to Home) and an existing character. Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check.

Brief notes: spec `docs/tickets/tutorial/SPEC.md`. Reuse `CoachBubble`, the swipe row of swipe-log, `showBrutalSheet` and the Menu row widget; no look-alikes. No joke, tagline or flavour lines in any new text; en and ro; the owner reviews the drafts (D283). Run only the touched test files and `flutter analyze lib test`.
