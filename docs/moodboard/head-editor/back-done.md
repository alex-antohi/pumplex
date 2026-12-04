# Head editor: are BACK and DONE the best way?

The owner asked: "investigate if back and done on edit head are the best solutions".
Mockup: `back-done.html` (same folder), five working cards at 322 × 489 dp.
Read for this: `lib/views/head_editor.dart`, `lib/views/setup.dart`, `lib/main.dart` (`_profileBack`, `PopScope`), D174, `swipe.html` sections 3 and 4, `beard-colour.html`, and the phone shots `app_s2d_edit_whole.png`, `app_s2d_edit_hair.png`, `app_s2d_new_whole.png`.

## How it works today (from the code)

- **BACK** (top left of the zoomed view, sky blue, 76 × 40 dp): `_close(undo: true)`. It puts the open part back as it was when you opened it, then shows the whole lifter. Nothing on screen says it undid anything.
- **Keep:** a tap on the empty background, a pinch, or a tap on another part, tag or chip. No button says "keep".
- **DONE** (profile only, `onDone`): a 290 × 44 dp pink button under the chips. Every change is already live (`onCharacter` fires on each swipe), so DONE does not save anything. It only closes the head editor.
- **Setup:** no DONE in the card. The screen's own DONE (`_Nav`, bottom) calls `onHead(false)`. In the code that closes the head and shows the setup body card. It does **not** move to the next setup step, as the brief said.
- **Phone back (Android):** in the profile, `_profileBack` closes the whole head editor at once, even from a zoomed part, and keeps. In the first setup, `PopScope(canPop: !_lifter)` lets the back gesture leave the app.

## Problems, worst first

1. **BACK means "undo" here, and "go back, keep" everywhere else.** The same word and the same sky-blue button go back a step and keep your work in the setup steps (`setup.dart` `_Nav`), the profile (`profile.dart`), the forge and the plan sheet. In the "finish workout?" box, BACK even means "keep things as they are". In the head editor it throws away the new hair. This is a real risk: BACK is the **only visible button** on the zoomed view, and "show me the whole lifter" is the most common wish after a change. A user who changes the hair, then presses BACK to see it on the whole body, sees the old hair. There is no message, no redo.
2. **"Keep" is hidden and small.** Measured on today's card (`back-done.html` computes it): in a zoomed part, the empty background that keeps is only **5 % of the view on the beard, 21 % on the skin and 17 % on the hair**. The rest is the part itself, another part (which switches), or a 36 dp edge zone (which steps to the next look). With the beard colour coming (up / down on the beard), the beard view gets top and bottom edge zones too, so the beard drops to 5 %. A pinch is not something most people try. So the hidden "keep" plus the visible "undo" is the wrong balance: the safe action is the hard one to find.
3. **The phone back does a third thing.** On-screen BACK: undo, whole lifter. Phone back in the profile: keep, close the whole editor. Phone back in the setup: leave the app (the draft is kept, but the user is thrown out). Three answers to "back".
4. **BACK is out of thumb reach and under 44 dp.** In the setup the card starts at about 110 dp from the top, so BACK sits at about y 130 dp, x 20 to 100 dp: the top left corner, the hardest spot for a right thumb on a 360 × 780 dp phone. In the profile it sits at about y 300 dp, a stretch. It is 40 dp tall, under the 44 dp rule.
5. **DONE costs 52 dp and is not needed to save.** DONE (44) plus its gap (8) come out of the lifter view in the profile (349 dp instead of 401 dp). Every change is already saved, so DONE only closes. The profile already has other ways to leave (the BODY / CLASS / AREA tabs, the phone back).
6. **The two flows differ.** Profile: DONE inside the card, under the chips. Setup: no DONE in the card, the screen's DONE far below it with about 30 dp of empty dots between (see `app_s2d_new_whole.png`). The same editor, two layouts, two places to look.
7. **Undo is all or nothing for the part.** On the hair, BACK undoes the style and the colour together. There is no "one step back". This is small: a part has only one or two values.

## How other apps do it

- **Photo editors (crop, filters):** ✕ cancel and ✓ apply, side by side, usually at the top or the bottom. Clear, but two buttons, and ✕ often reads as "close the whole thing".
- **Game character creators:** tabs or chips for each part; changes are live; one "back" goes up one level and keeps; a separate "reset" or "undo" puts a part back; one "confirm" at the end, near the bottom.
- **Settings screens (Android, iOS):** auto-save, no DONE; back goes up a level and keeps. Undo is a snackbar or a "reset" row.
- **This app:** an UNDO plate already exists on the workout stage (`workout.dart`, `nav.undo`), with an undo icon, shown only when there is a set to undo.

## Do we need undo? (the owner's second question)

**Short answer: no. I recommend dropping undo from the head editor.**

- **What undo gives:** one tap back to the look you had when you opened the part, after many swipes.
- **What the player loses without it:** after many swipes, they count their way back. That is all. Every change is one swipe away from being swiped back. The peeks show the look you would get before you let go, and the chips show what each part is now. The worst case is the hair: up to 4 style swipes and 6 colour swipes back (the swipes wrap round), and only if you forgot where you started. The beard (6 looks, 12 colours) and the skin (8) are shorter. On a new lifter there is no "before" worth going back to.
- **What undo costs today:** it is the only button on the zoomed view, it hides behind the word BACK, and it throws work away when the player only wanted to see the whole lifter (problem 1). Without undo, problem 1 is simply gone.
- **No cancel for the whole editor either:** DONE never had a cancel partner (changes are live), and nobody asked for one.
- If the owner later misses it, the UNDO plate of card B can be added: it shows only after a change, so it costs nothing on screen until then.

## Five alternatives (all in `back-done.html`)

All five share: a small "✓ BEARD KEPT" tag when you leave a part you changed, a big "UNDONE" when you undo (not in E), and the phone back goes one step up and keeps (part → whole lifter → body card), in both flows. Switching parts, the background tap and the pinch still keep.

### E · No undo at all (recommended)
BACK (top left, 84 × 44) keeps and shows the whole lifter. No undo, no cancel: to go back, swipe back. DONE as today.
- Good: the fewest controls, nothing to learn. BACK can't lose work and means what it means in the rest of the app. The smallest change to the app: `_close(undo: true)` becomes `_close()`, BACK grows from 40 to 44 dp, and `_saved` can go.
- Not good: no one-tap way back to the look you had before. After many swipes on the hair you count back. Still top left. DONE still costs 52 dp, and setup and profile still differ.

### A · ✕ / ✓, like a photo editor
In a part, ✕ (top left, 44 × 44) undoes it and shows the whole lifter. ✓ OK (top right, 60 × 44) keeps it and shows the whole lifter. DONE stays.
- Good: keep and undo both have a button, side by side. A known pattern.
- Not good: both in the top corners. ✕ may read as "close the editor". ✕ shows even with nothing to undo. Setup and profile still differ. DONE still costs 52 dp.

### B · BACK keeps, UNDO shows after a change (runner-up)
BACK (top left, 84 × 44) keeps and shows the whole lifter, like BACK in the rest of the app. An UNDO plate (top right, 84 × 44, lime on ink like the workout UNDO) shows only once you changed the open part. It undoes and you **stay** in the part, so you see it go back. DONE stays.
- Good: each word does what it says. BACK can't lose work. UNDO shows only when it does something. Smallest change to the app: one handler flips, one plate is new, and BACK grows from 40 to 44 dp.
- Not good: still top corners. DONE still costs 52 dp, and setup and profile still differ.

### C · One ladder, no DONE
One button at the top left, always there. In a part: ◀ BACK (whole lifter, keep). In the whole view: ◀ BODY (close the editor). The phone back does the same. UNDO as in B. No DONE in the card.
- Good: one way out, one step at a time, the same as the phone back. The lifter view is 52 dp taller (401 dp). The same card in both flows.
- Not good: no DONE can feel unsure ("is it saved?"). In the setup the screen's DONE and ◀ BODY both close the head. Still top corners.

### D · All at the bottom
Nothing on the lifter. A 52 × 52 square at the end of the chips: ✓ DONE in the whole view, ⟲ UNDO in a part (grey until you change something). Tap the open chip again (it says ▲ SEE ALL) to see the whole lifter. No DONE row.
- Good: every control under the thumb. The lifter view is 52 dp taller and nothing covers the hair. The same card in both flows.
- Not good: one square that is DONE or UNDO is new to learn. No DONE while a part is open (leave the part first). The chips get narrower (open 134 dp, the others 45 dp).

## Recommendation

**E · No undo at all: BACK keeps.** It fixes the worst problem (BACK losing work) with the smallest change: one line in the app. It keeps the word the owner liked ("BACK is the right word") and makes it mean what BACK means everywhere else in the app. Undo is not worth a button: a swipe back is the undo. Also, in any version:

- **Phone back = one step up, and keep:** in a part, show the whole lifter; in the whole view, close the head editor. In the first setup, stop it from leaving the app while the head editor is open.
- **Make BACK 44 dp tall** (today 40).
- Show a short "KEPT" tag when you leave a changed part, and "UNDONE" when you undo.

**Runner-up: B · BACK keeps, UNDO shows after a change**, if the owner wants a safety net for "I liked it better before". **D · All at the bottom** if he also wants the 52 dp back and the controls near the thumb, and is fine with one square that changes from DONE to UNDO.

## Open questions for the owner

1. You said "back button undoes, done keeps". Seeing that BACK keeps everywhere else in the app, may BACK keep here too?
2. Drop undo completely (E), or keep a small UNDO that shows only after a change (B)?
3. If undo stays: should it keep you in the part (you see it go back) or return to the whole lifter?
4. Is DONE needed at all, since every change is already saved? Or keep it because it feels safe?
5. Should the setup and the profile cards look the same (both with DONE in the card, or both without)?
6. The phone back: one step up and keep (part → whole → body card)? In the first setup, should it stop leaving the app while the head is open?
7. In the setup, the screen's DONE closes the head and shows the body card (it does not go to the next step). Is that what you want?
8. Are the top corners fine for you, or should the controls move down to the thumb (D)?
