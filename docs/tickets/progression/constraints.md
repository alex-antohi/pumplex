# Constraints: what the progression map keeps and changes

Ticket: [01-decision-constraints.md](01-decision-constraints.md). Written 15 Dec 2026.
This file only lists. It decides nothing for the owner. Each CHANGE row names the ticket that puts it to the owner.

Fixed at charting (see MAP.md): class and area have no link; every new character starts in Riptide Shore; other areas open by level; unlocks stay open (one stored **Highest level**, in the backup); the ladder holds areas, titles and mark colours; XP sources stay; the level and XP at the top right become a button that opens the **Level menu**.

Tickets: 03 = Reward ladder, 04 = Keeping unlocks, 05 = Level button and menu, 06 = Unlock moment and AREA tab.

## Decisions

| D | Rule today (one line) | Verdict | Why | Ticket |
|---|---|---|---|---|
| D13 | Class, mode and area can change later; each session stores the class, mode and area it used. | KEEP | The area stays changeable, but only among open areas. Sessions keep their area. | 06 (check the AREA tab only lets open areas through) |
| D36 | Area ids: `riptide`, `gainsgard`, `rustbelt`, `arcade`, `frostbite`. | KEEP | The ids stay. They are the keys of the Reward ladder. | 03 |
| D38 | No gear, no items, no unlocks; levels give only the level and its title. | CHANGE | "No unlocks" no longer holds: areas open by level (D110 already broke it for colours). Owner must reword it. | 03 |
| D49 | The level and XP bar is in the PUMPLEX bar; a tap opens the profile. | CHANGE | The tap now opens the Level menu. | 05 |
| D59 | Old: tap the lifter or the level bar to open the profile. Replaced by D279 and D394. | KEEP (already replaced) | Nothing new to do. | n/a |
| D96 | 10 titles at levels 1, 3, 6, 10, 15, 20, 25, 30, 40, 50. The title shows right of the logo. The bar has a small arrow that opens the profile. | CHANGE | The ladder may move title levels. The arrow and the profile door move to the Level menu design. | 03 (title levels), 05 (arrow, door) |
| D110 | Mark colours: NATURAL open; SKY 5 (now 6), ORANGE 10, VIOLET 15, PINK 20. Picked on the AREA tab. A locked colour shows a lock. | CHANGE | Ladder may move the levels. Opens stay (Highest level). | 03 (levels), 04 (stay open) |
| D115 | Top bar: on a one-hole phone the level sits right of the camera hole. | CHANGE | The level becomes a button. Keep the hole layout. | 05 |
| D208 | Art system plans cosmetics as rewards; D38 holds until the owner changes it. | KEEP | 3D items are out of scope. Only areas, titles and colours are on the ladder. | 03 (confirm no cosmetics) |
| D206 | Areas always look the same (no time, season, weather). | KEEP | Areas keep their look. | n/a |
| D21 | Levels unlock gear. Replaced by D38. | KEEP (already replaced) | Nothing new to do. | n/a |
| D279 | The profile opens only from the level bar. | CHANGE | The level bar becomes the Level menu button. The profile needs a new door. | 05 |
| D394 | Only the level bar opens the profile. Full height, BACK, tabs BODY / CLASS / AREA / WORKOUTS, opens on BODY. | CHANGE (door only) | The tab shape stays. Only "only the level bar opens it" changes. | 05 |
| D398 | The AREA tab has the mark-colour row (D110). Difficulty stays on CLASS. | CHANGE | The AREA tab must show locked areas, and the colour row may move. | 06 |
| D400 | Setup has 2 steps. The area is the home area of the class. The player changes it on the AREA tab. | CHANGE | Setup stays 2 steps, but the class no longer picks the area. Every new character starts in Riptide. | 06 |
| D404 | LOAD BACKUP is in the profile WORKOUTS tab, not in setup. | KEEP | A new phone does setup, then loads the backup. Highest level in the backup restores the unlocks. | 04 |
| D410 | A mark colour opens only on a title level. SKY is at level 6. | CHANGE | May break if the ladder opens one thing a level. Titles and colours may move apart. | 03 |
| D411 | The LEVEL card is a burst: LEVEL n, plus NEW TITLE and NEW MARK COLOUR; else one `levelup.*` line. No tap. | CHANGE | May add NEW AREA. | 06 |
| D412 | The 5 `levelup.*` lines stay; "Sweat Rookie" is "Gym Rookie". | KEEP | Owner's call to touch remark lines. New UI text has no joke lines. | 06 (only if a line is added; ask first) |
| D416 | XP is not stored. XP and level come from the saved sets with today's rules. A rule change changes old XP. The level can fall. | CHANGE | One number is now stored: the Highest level. XP stays not stored. A level fall must not close an area. | 04 |
| D419 | The backup holds what the player made. Phone-only: language, sound, screen state. | CHANGE | The Highest level goes into the backup. | 04 |
| D420 | One save = the backup file; version 9. Superseded by D424. | KEEP (already replaced) | See D424. | 04 |
| D424 | Separate save keys. The backup file uses the same key names. Version 9. | CHANGE | A new key for the Highest level. The version may go up. | 04 |
| D421 | LOAD checks the whole file first. Version 8 and older shows NOT A PUMPLEX BACKUP. | CHANGE | What LOAD does with a version 9 file that has no Highest level. | 04 |
| D157 | After LOAD BACKUP the app shows only what the backup has. | CHANGE | Applies to the Highest level too. A file without it must not keep the old phone's number. | 04 |
| D406 | Every set gives 10 XP in every mode. | KEEP | XP sources stay (MAP). Pace is checked only. | n/a (02 reads it) |
| D408 | FIRST SET! +50 XP, CRITICAL! 8% for ×3, XP taken back on remove, undo or discard. | KEEP | XP sources stay. | n/a |
| D491 | No XP cap. | KEEP | Pace table uses this. | n/a |
| D428 | XP take-back is a fresh count of the sets left. | KEEP | See D416. Take-back must not lower the Highest level. | 04 |
| D19 | XP and levels follow `docs/rules.md` (Habitica curve). | KEEP | The level curve stays. | n/a |
| D2 | No stat tables; progress shows as the character, the level and short messages. | KEEP | The Level menu must not become a stat table. | 05 |
| D4 / D376 | Rest never punishes. XP goes down only when sets are removed. | KEEP | Unlocks stay open, so no loss. | 04 |
| D100 | Tap targets 44 dp or more. | KEEP | The level button needs a 44 dp tap area. | 05 |
| D414 | Tab word WORKOUTS. | KEEP | Tab names stay. | n/a |
| D399 | Words: Profile, Past sessions. | KEEP | New words (Area, Reward ladder, Highest level, Level menu) are already in `GLOSSARY.md`. | n/a |
| D47, D65, D158 | Old setup AREA step and READY? summary. Replaced by D400. | KEEP (already replaced) | Nothing new to do. | n/a |
| D18 | Design team makes the areas and themed set marks. | KEEP | No change. | n/a |

## Rules in `docs/product-rules.md` to update

| Line | Rule today | Verdict | Ticket |
|---|---|---|---|
| 60 | The profile opens only from the level bar. (D279, D394) | CHANGE | 05 |
| 167 | The class pays no extra XP. | KEEP | n/a |
| 224–225 | Level titles up to level 50, 10 titles; title right of the logo. (D96, D412) | CHANGE (levels) | 03 |
| 227 | The burst shows LEVEL n, plus NEW TITLE and NEW MARK COLOUR. (D411) | CHANGE | 06 |
| 228 | SKY 6, ORANGE 10, VIOLET 15, PINK 20. (D110, D410) | CHANGE | 03 |
| 229 | The user picks the mark colour on the AREA tab. A locked colour shows a lock. | CHANGE | 06 |
| 238 | The area is the home area of the class. The user changes it on the AREA tab. (D400) | CHANGE | 06 |
| 250, 252 | Area ids; class, mode and area can change later. | KEEP | n/a |
| 256–257 | Profile opens full height; tabs BODY, CLASS, AREA, WORKOUTS. | KEEP | n/a |
| 282, 284, 288 | Backup content, separate keys, version 9, LOAD shows only what the backup has. | CHANGE | 04 |

Each CHANGE needs a new D-number (next free is D528 at charting; check `docs/decisions.md` first) and a same-commit update to `docs/product-rules.md`.

## Places in `lib/` where the class picks the area

Graphify says `defaultAreaFor` has callers in `lib/main.dart` only. The graph may under-report, so these come from grep as well.

| Place | What it does | Ticket |
|---|---|---|
| [lib/game/content.dart:78](../../../lib/game/content.dart) `Area.defaultFor` | Field: the class id whose home this area is. | 06 |
| [lib/game/content.dart:98](../../../lib/game/content.dart) | `final String? defaultFor;` | 06 |
| [lib/game/content.dart:117,126,135,144](../../../lib/game/content.dart) | `defaultFor` set: `paladin` → Gainsgard, `scrapper` → Rustbelt, `bruiser` → Arcade, `cablemancer` → Frostbite. Riptide has none. | 06 |
| [lib/game/content.dart:150-152](../../../lib/game/content.dart) `defaultAreaFor(classId)` | Returns the area whose `defaultFor` is the class, else the first (Riptide). | 06 |
| [lib/main.dart:151](../../../lib/main.dart) `_resetDraft` | New character (`p == null`): `_areaId = defaultAreaFor(_classId).id`. | 06 |
| [lib/main.dart:369](../../../lib/main.dart) `_pickClass` | Picking a class in setup sets `_areaId = defaultAreaFor(id).id` (D400). | 06 |
| [lib/views/setup.dart:1042](../../../lib/views/setup.dart) | AREA card: `isDefault: a.defaultFor == widget.classId` marks the class's home area. | 06 |
| [lib/views/setup.dart:954,962](../../../lib/views/setup.dart) `AreaView.classId` | Takes the class only to mark the home area. | 06 |
| [lib/views/lifter_editor.dart:31,52,69-126](../../../lib/views/lifter_editor.dart) | Passes `classId` on to `AreaView`. | 06 |

Not class-driven but linked: `Profile.areaId` ([lib/game/model.dart:165-204](../../../lib/game/model.dart); an empty id falls back to the first area), `areaById` fallback to Riptide, and the backup check on `areaId` ([lib/backup.dart:45](../../../lib/backup.dart)). Ticket 04 must check that an area that is not open cannot load from an old file or a hand edit.

## Places that use levels, titles, colours and the level bar

| Place | What it does | Ticket |
|---|---|---|
| [lib/game/content.dart:193-205](../../../lib/game/content.dart) | `levelTitleLevels`, `levelTitle`, `isTitleLevel`. | 03 |
| [lib/game/rules.dart:147-170](../../../lib/game/rules.dart) | `inkLevels`, `inkOpen`: the mark colour levels. | 03 |
| [lib/store.dart:228](../../../lib/store.dart) | Picking a colour checks `inkOpen` against the level from XP. | 04 |
| [lib/store.dart:1518](../../../lib/store.dart) | `totalXp` is a fresh count; level comes from it. Where the Highest level would be kept. | 04 |
| [lib/main.dart:243](../../../lib/main.dart) `_openProfile` | Opens the profile; today called by the level bar. | 05 |
| [lib/main.dart:597-599](../../../lib/main.dart) | `_TopLevel(xp, onTap: _openProfile)`, and the title next to the logo. | 05 |
| [lib/main.dart:405-408](../../../lib/main.dart) | Builds the level burst lines: NEW TITLE. | 06 |
| [lib/views/level_burst.dart](../../../lib/views/level_burst.dart) | The LEVEL burst card. | 06 |
| [lib/views/ink_row.dart](../../../lib/views/ink_row.dart) | The mark-colour row (locked colours show a lock). | 06 |
| [lib/views/setup.dart:949-1100](../../../lib/views/setup.dart) `AreaView` | The AREA card and carousel. Shows all 5 areas today. | 06 |
| [lib/backup.dart](../../../lib/backup.dart) | Backup read and write; the version check. | 04 |
