# 07: EN | RO toggle at the top right of setup

**What to build:** In setup, the top bar shows the EN | RO toggle at its right end. The lit language is lime; one tap changes the language at once. It is the same toggle as the Menu's LANGUAGE row, in one shared widget.

**Blocked by:** None (can start immediately)

**Status:** not started

**Spec:** [SPEC.md](SPEC.md), part C

- [ ] Move the EN | RO box of `_LanguageRow` (`lib/views/menu.dart`) into a public `LanguageToggle` widget. The Menu row uses it; nothing changes in the Menu.
- [ ] `_TopBar` (`lib/main.dart`) shows `LanguageToggle` at its right end in setup only (key `setup-language`). Not on Home and not in the profile.
- [ ] A tap on the toggle calls `switchLanguage` (the Menu's call). The screen's texts change at once; the setup draft (body, class, NEED A PLAN?) stays.
- [ ] Tap target at least 48 dp; screen reader reads "Language EN" / "Limba RO" as the Menu row does.
- [ ] Tests: a new flow test (tap RO in setup, texts change, draft stays); `flows/menu_test.dart` still green.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
