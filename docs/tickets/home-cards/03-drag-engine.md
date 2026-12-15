# 03: Drag engine

**What to build:** One reusable lift-and-drag part for cards and days, tested alone, not yet on the Home.

**Blocked by:** 01

**Status:** done

**Spec:** [SPEC.md](SPEC.md)

- [x] A long press of about 400 ms lifts a snapshot into an overlay: tilt about 3 degrees and a bigger shadow; reduced motion (D207) gives no tilt animation.
- [x] Vertical and horizontal modes; the other items animate aside; index maths is pure and unit-tested.
- [x] Edge scroll near the ends of the scroll area.
- [x] A trash target can be placed outside the list; only the finger point decides a drop on it (D486).
- [x] While lifted, every other tap and swipe is blocked.
- [x] A light haptic on lift and on drop.
- [x] Callbacks: lifted, moved to index, dropped at index, dropped on trash, cancelled.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [x] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.

## Built

Not on the Home yet. No screen change. Not tried on a phone.

**Files**
- `lib/views/lift.dart`: the engine and its index maths.
- `test/lift_test.dart`, `test/lift_math_test.dart`. No flow file: the Home has nothing to lift. 07 and 08 add them.

**Interface (for 07 and 08)**
- `LiftLayer(cards: LiftList?, days: LiftList?, child:)`: once, inside the Scaffold, above the pager, the title row and the trash place.
- `LiftList(count, view, inset, canTrash, onLifted, onMoved, onDropped, onTrash, onCancelled)`. Indexes are places at the time of the lift.
- `LiftHandle(axis: Axis.vertical | Axis.horizontal, index:, child:)`: a 400 ms long press lifts. A tap still reaches the child.
- `LiftSlot(index:, child:)`: around each card, with the card's spacing inside. Give it the card's key.
- `LiftViewport(child:)`: around the day pages. `LiftTrash()`: a 76 x 76 place; the engine draws the trash there.

**For 07 (cards)**
- `view(context, i)` is the collapsed card (title, first set, ".."), with no spacing around it. Give the same spacing to `inset` and inside the `LiftSlot`. The engine draws the panel2 background, the pink border and the shadow.
- Do not reuse the card keys (`section-<id>`) or a GlobalKey in `view`: the card stays in the tree while its view floats.
- Put the handle on `exercise-title-area`.
- `onDropped(from, to)`: call `store.moveInTodayTo(id, to)` at once, so the list rebuilds in the same frame. `from` can equal `to`.
- `onTrash(i)`: the card stays in the list (whole again) until you remove it, so a question can show first.
- `canTrash: false` for the only card of the LAST TIME page (D486).
- Every card of the list must be built. The list scrolls at its edges by itself.

**For 08 (days)**
- `count` is the number of plan days, not of pages. LAST TIME and + NEW WORKOUT get no handle. No handle after the first set.
- `view(context, i)` is the whole day page at the size of the viewport (the name and progress on top are yours). The engine shows it at 85 % under the finger and at 60 % in the row, so it must build from `store.cardsOf`, with no `LiftSlot` needed.
- `onDropped`: `store.moveDayTo(id, to)`. `onTrash`: ask first, every time.

**Behaviour to know**
- Sideways, the day page keeps the place where the finger took it (the prototype centres it on the finger, which moved the day at the first twitch on a left-aligned name). Its middle picks the place.
- An edge scrolls only after the finger leaves its zone or moves 12 dp toward it.
- Back cancels a lift. The app's own `PopScope` also hears it; on the workout it does nothing.
- A second finger on another handle within 400 ms takes over the long press.
- The test helpers work with it; wait some frames after `longPress` for the card to close up.
