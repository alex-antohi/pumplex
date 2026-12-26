# How apps and games teach gestures and first use

> Audited 26 Dec 2026, when the report came to main. Out of date: set rows have no swipes since 20 Dec 2026; a tap on the check logs a set. FORGE is hidden. Sections 1.3, 2 and 4 assume swipes. The ticket and the map are on the branch `wayfinder/tutorial`, not on main.

Research for ticket `docs/tickets/tutorial/01-research-how-apps-teach.md` (map: Tutorial).
Date: 15 Dec 2026.

## How to read this file

Each claim has a source and an evidence grade.

- **A** = primary and official (Apple HIG, Android docs, W3C WCAG, Flutter API docs, Nielsen Norman Group (NN/g) research articles).
- **B** = first-party product help pages, or search-result summaries of them that I could not open in full.
- **C** = weaker: blogs, reviews, secondary write-ups. Use as a hint only.
- **Own** = my inference for PUMPLEX, not a source claim.

I read the A sources page by page. Where a page would not load (JS-only or HTTP 403), I say so in "Gaps".

## 1. Platform rules (all A)

### 1.1 Teach in context, keep it short, keep it optional

- Apple: "design a flow that's fast, fun, and optional". Onboarding is not part of launch. [Apple HIG, Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding)
- Apple: teach through interactivity. People learn better when they do the task, so let them "safely test an action". Same page.
- Apple: prefer "a collection of context-specific tips instead of a single onboarding flow". A tip lets a person focus on one action. Show instructions near the area they describe. Same page.
- Apple: a separate tutorial should be optional. If a person skips it at first launch, do not show it again on later launches, and keep it easy to find later (help, account or settings). Same page.
- Apple: postpone non-essential setup. Give good defaults. Same page.
- Android: ask "whether your application truly requires" a full walkthrough. Often complex features are better introduced "through subtle motion cues or in-context tooltips". If you use a walkthrough, give a clear and persistent skip. Let people resume later. [Android, Authentication and onboarding](https://developer.android.com/design/ui/mobile/guides/patterns/onboarding)
- Android: in-context (just-in-time) onboarding lets users "learn while doing" with a "greater chance of retention". Same page.
- NN/g: "avoid creating app onboarding whenever possible". Test the app without it first. Deck-of-cards tutorials did not improve task performance. If you use one: visible skip, few cards, one concept per card. [NN/g, Mobile app onboarding](https://www.nngroup.com/articles/mobile-app-onboarding/)
- NN/g: contextual hints work better. Show an overlay only at the first encounter with a feature, keep it unobtrusive. Interactive walkthroughs suit complex flows, as brief, low-stakes practice. Same page.
- NN/g: repeated promotion of familiar features teaches people to ignore all onboarding, even for new features. Same page.
- NN/g: tutorials are "push revelations": out of context, often skipped, and people must memorise them. "Pull revelations" show help when a signal says the person needs it. Make help easy to dismiss and easy to recall. Keep the tutorial in a place people can return to (ArcGIS sidebar example). [NN/g, Examples of tutorials in apps](https://www.nngroup.com/articles/onboarding-tutorials/)
- NN/g on coach marks: users read little, many hints at once overload memory, so focus on one interaction or unusual gesture, one hint at a time, at the moment it applies. Make the overlay look clearly different from the real UI, because in a study people did not realise an overlay was not interactive. The article gives no measured data. It argues from usability principles. [NN/g, Mobile instructional overlay](https://www.nngroup.com/articles/mobile-instructional-overlay/)

### 1.2 Tips (Apple HIG and TipKit)

- A tip is "small, transient". Use tips for simple features: if a feature "requires more than three actions, it's probably too complicated for a tip". Keep a tip to one or two sentences. [Apple HIG, Offering help](https://developer.apple.com/design/human-interface-guidelines/offering-help)
- Use eligibility rules (events and parameters) so a person who already used the feature never sees its tip. Set a display frequency across tips, for example once every 24 hours. Same page.
- Make help easy to dismiss. Relate it to the action the person does now. Same page.
- TipKit docs: "Use tips sparingly ... avoid displaying tips each time someone uses your app ... Don't use tips to guide people through your app". [Apple, TipKit](https://developer.apple.com/documentation/tipkit)
  - TipKit has `Rule`, `Parameter` and `Event` (a "repeatable user-defined action") to decide when a tip is eligible. It stores tip state, and can sync it with a CloudKit container. It can also show only the first eligible tip of a `TipGroup`, one at a time.
  - This is the model for "stuck" detection (see 3.3).
- Note the tension: Apple says tips are not for guiding people through the app. PUMPLEX plans a short first-workout walk-through. That is a bounded exception: three gestures, once, skippable.

### 1.3 Hidden gestures

- Apple: a custom gesture must be discoverable, simple, distinct, and "not the only way to perform an important action". Offer moments in the app to learn custom gestures. If you struggle to describe a gesture in plain words and pictures, it will be hard to learn. [Apple HIG, Gestures](https://developer.apple.com/design/human-interface-guidelines/gestures)
- Apple: "Give people more than one way to interact"; people use voice, keyboard or Switch Control. Same page.
- Apple: give feedback while the gesture runs so people can predict its result and see how far to go. Say clearly when a gesture is not available. Same page.
- Apple: avoid conflicts with system gestures (edge swipes). Same page.
- Apple: swipe is a standard gesture: "reveal actions and controls; dismiss views; scroll". Same page.
- NN/g on contextual swipe: no visible cue, so people do not know where it works and forget it. People expect swipe to be destructive (delete). A non-standard swipe (Spotify "save") is not found. One gesture with several meanings by direction and item state is hard to remember. Keep the item visible during the swipe. Confirm destructive swipes or offer undo. Horizontal swipes also clash with navigation swipes. [NN/g, Contextual swipe](https://www.nngroup.com/articles/contextual-swipe/)
  - Own: PUMPLEX swipe-right = log is non-standard (NN/g warns), and swipe-right on an edited row = DONE changes meaning with state. Teaching and a tap alternative matter more for this reason.
- Android Compose `SwipeToDismissBox` shows the standard pattern: background colour and icon appear behind the row while it moves; colour can follow swipe progress. [Android, Swipe to dismiss](https://developer.android.com/develop/ui/compose/touch-input/user-interactions/swipe-to-dismiss)
  - This matches the PUMPLEX swipe row (lime, blue DONE, pink DELETE under the row).
- Material 3 gestures page (`m3.material.io/foundations/interaction/gestures`) did not render in my fetch. I could not read it. See Gaps.

### 1.4 Alternatives to the swipe (access)

- Android design guide: "Don't rely on gestures to complete all actions; create accessibility actions to support all user flows". Figure 3 contrasts a swipe-only delete with one that also has a trash icon button. [Android, Accessibility](https://developer.android.com/design/ui/mobile/guides/foundations/accessibility)
- Android developer docs: for swipe-to-dismiss, expose the action as a custom accessibility action, so TalkBack, Voice Access and Switch Access users can do it from the actions menu. Give clear action labels. [Android, Accessibility principles](https://developer.android.com/guide/topics/ui/accessibility/principles)
- Flutter: `CustomSemanticsAction` makes "complex user interactions more accessible". Its example is a press-and-hold drag replaced by up and down actions. Actions show in the Android context menu and the iOS radial context menu. The page does not mention swipe. [Flutter API, CustomSemanticsAction](https://api.flutter.dev/flutter/semantics/CustomSemanticsAction-class.html)
- WCAG 2.2 SC 2.5.1 Pointer Gestures (Level A): functionality that uses path-based gestures, such as swiping, must work with a single pointer and no path-based gesture, unless the gesture is essential. Keyboard support alone does not satisfy it, because some people use only a pointer. [W3C, Understanding 2.5.1](https://www.w3.org/WAI/WCAG22/Understanding/pointer-gestures)
- WCAG 2.2 SC 2.5.7 Dragging Movements (AA): anything done by dragging must also work with a single-pointer tap or click. The alternative may not rely only on swipe. [W3C, Understanding 2.5.7](https://www.w3.org/WAI/WCAG22/Understanding/dragging-movements.html)
  - These are web criteria. Mobile native apps use them as a benchmark, they are not a legal test here. The principle is the same: a tap path must exist.
  - Own: the planned tap-to-log setting (D516) follows this rule. A sighted user who cannot swipe well also needs it, not only screen-reader users. So the setting should not be hidden behind a screen-reader switch.
- Touch targets: Android and Flutter both say at least 48 dp / 48x48. [Android a11y guide](https://developer.android.com/design/ui/mobile/guides/foundations/accessibility), [Flutter accessibility](https://docs.flutter.dev/ui/accessibility-and-localization/accessibility)
- Android: use cues other than colour (shape, text, haptics). Lime, blue and pink alone are not enough. The swipe row words (DONE, DELETE) cover this. [Android, Accessibility principles](https://developer.android.com/guide/topics/ui/accessibility/principles)
- Flutter: UI must stay usable at very large text and display scale. Same Flutter page. A tip bubble and any dim layer must be tested at 1.6 text scale.

### 1.5 Screen reader and reduced motion for tutorials

- WCAG 2.3.3 Animation from Interactions (AAA): motion triggered by interaction can be disabled unless essential. Reason: vestibular disorders. [W3C, Understanding 2.3.3](https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions.html)
- Apple HIG, Motion: "Make motion optional". Do not use motion as the only way to show important information. Add haptics or audio. Avoid motion in UI that occurs often. "Let people cancel motion": do not make people wait for an animation. [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- Flutter `MediaQueryData.disableAnimations`: on Android it reflects the "Remove animations" setting. On iOS, reduce motion does not set it. It is exposed as `AccessibilityFeatures.reduceMotion`. [Flutter API](https://api.flutter.dev/flutter/widgets/MediaQueryData/disableAnimations.html)
  - Own: PUMPLEX must read both flags for the nudge, the pulsing ring and the spotlight animation. The D207 rule probably already handles one. Check both.
- Android: video or animation that carries vital steps needs an alternative format. [Android, Accessibility principles](https://developer.android.com/guide/topics/ui/accessibility/principles)
  - Own: a spotlight step must have the same text in the Buddy bubble and as a semantics label, and the control under it must stay reachable by the screen reader. Do not trap focus in a dim layer that has no label.
- No primary source gives a recipe for screen-reader walk-throughs. TipKit tips are standard views, so the system reads them. The sound rule: one short text per step, readable by the screen reader, with a plain "Skip" and "Next" that is a real button.

### 1.6 System-edge gesture conflicts (affects the right swipe)

- Android back gesture is an inward swipe from the left or right edge. Apps can declare small exclusion rects for precision edge gestures, but "not ... broadly spanning regions" such as a whole scroll view. Apps cannot opt out of the bottom home and quick-switch gestures. Use insets instead. [Android, Gesture navigation](https://developer.android.com/develop/ui/views/touch-and-input/gestures/gesturenav) (via search summary of that page, grade A/B)
- Apple: avoid custom gestures that conflict with system gestures. [Apple HIG, Gestures](https://developer.apple.com/design/human-interface-guidelines/gestures)
- This is the edge spike already in swipe-log ticket 01. A tutorial that says "swipe right" must not start at the very left edge.

## 2. Product evidence (apps and games)

### 2.1 Workout loggers (Hevy, Strong, Fitbod)

- Hevy: delete a set by swipe left on the set, then tap the red Delete button. Another route: tap the set number, then Remove Set. Grade B (help-centre text seen in search results; the Hevy help page itself returned HTTP 403 to my fetch). So Hevy has a tap alternative and a two-step swipe (reveal, then tap).
- Fitbod: "swipe left on the set, tap Delete". Grade B/C (search summary only).
- Strong: I found no source. Fitbod first-workout tutorial: no source found. Do not claim anything about their tutorials.
- Own: none of the loggers I could check swipe right to log a set. They use a check button or tick. PUMPLEX is the odd one, so it must teach more and must offer a tap path.

### 2.2 List apps with swipe actions

- Gmail Android: swipe actions are user-set. Defaults are archive on both sides. Choices: archive, delete, mark read or unread, move to, snooze, none. Setting is per device. Grade B (Gmail help via search summary). [Gmail Help](https://support.google.com/mail/answer/2819492)
- Todoist (iOS, Android): swipe actions can be changed in Browse > gear > General > Swipe actions. Actions include Complete, Schedule, Delete, Select (Android). Grade B. [Todoist Help](https://todoist.com/help/articles/how-to-change-your-swipe-actions)
- iOS Mail: Settings > Mail > Swipe Options sets left and right swipe actions. Grade B/C (search summary, official page not opened).
- Pattern across all three: swipe is a shortcut that users can change or ignore. A tap path always exists (open the item, use its toolbar or a button). None of these sources describe a tutorial for the swipe. This matches NN/g: swipe is learned from other apps or by chance.
- Own: "Setting for swipe vs tap" is normal in this class (Gmail, Todoist, Mail). Good precedent for D516.

### 2.3 Habit and learning apps (Duolingo)

- Evidence is secondary. No official Duolingo post on first-run flow was found. Grade C.
  - Duolingo delays sign-up until after a first lesson, and a A/B test on delayed sign-up is reported. The source is a quote of a First Round Capital interview in [Taplytics](https://taplytics.com/blog/duolingo-ab-test-onboarding) (link dead, 26 Dec 2026). Grade C. The "20% DAU" figure is reported second-hand. Do not rely on it.
  - Product write-ups say the first lesson works as the tutorial: the player does the real thing at once. Grade C.
- Official Duolingo blog: Duo is a recurring character who reminds learners to practise every day ([Duolingo blog](https://blog.duolingo.com/putting-in-work-the-habit-of-language-learning/), described in search summary). Grade B. It confirms a mascot used for reminders. It gives no stuck-detection method.
- Complaint evidence: not found from a credible source. Common complaints about streak pressure and notifications appear in reviews, which I did not use. Grade C and left out.

### 2.4 Games with a guide character

- Primary sources (Nintendo, GDC) were not found. Secondary commentary reports that Miyamoto designed Super Mario Bros World 1-1 so players learn controls by playing, with no text. Grade C. [Wikipedia, World 1-1](https://en.wikipedia.org/wiki/World_1-1), Game Developer articles on "organic tutorials" (not opened).
- Apple HIG, Onboarding says "teach through interactivity" and mentions trying out "a game mechanic". Grade A. This supports learn-by-doing. It does not name a guide character pattern.
- Own: PUMPLEX already has a guide character (the Buddy in the Coach bubble), so a Buddy tip is the "annotation" form that NN/g and Apple both ask for: short, near the control, dismissible.

## 3. What the sources say on the ticket's questions

### 3.1 Tutorial or not

- Apple and NN/g: avoid a mandatory tutorial. Prefer tips at first encounter. Allow a tutorial only if optional and findable later.
- Android: a walkthrough only when really needed. Skip is clear and persistent.
- All three set the bar: the start of the app must not slow down.

### 3.2 Coach marks, spotlight, or guide character

| Tool | What sources say | Grade |
|---|---|---|
| Tip near the control (bubble) | Best match to Apple and NN/g. One thing at a time. Short. | A |
| Spotlight / dim layer | NN/g allows overlays at first encounter, "unobtrusive", must look different from the real UI so people do not try to tap the overlay. Stacked overlays hurt. | A |
| Guide character | No primary research on mascots. Android mentions "personality" in onboarding. Duolingo uses one (secondary). | B/C |
| Pulsing ring / motion cue | Android says "subtle motion cues" can replace a walkthrough. Apple: motion must be optional. | A |

### 3.3 Learn by doing, demo, skip, replay, stuck detection

- Learn by doing on real data: supported by Apple (interactive) and NN/g (brief, low-stakes practice; ArcGIS example where the user does the task). A "safe" test is the ideal. PUMPLEX uses the real first set, so a wrong swipe is not safe unless an edit or delete is easy. It is (swipe left deletes, tap to edit), so the risk is low. Own.
- Skip: always visible and one tap (Android, NN/g, Apple). Apple: do not show a skipped tutorial again at launch; keep it findable.
- Replay: Apple (help, account or settings), NN/g (sidebar, "What's New" list that stays). So a "Replay tutorial" button in Settings fits all three.
- Stuck detection: no platform defines it. TipKit's model is the closest primary source: a tip becomes eligible from `Event` counts (a repeatable action) and `Parameter` values, then shows at a limited frequency, and is invalidated once the person does the action. Own proposal for PUMPLEX: a Reminder is eligible when (a) the step is not done, (b) the screen has been idle N seconds with the target control in view, or the player made M unrelated taps, and (c) fewer than K reminders were shown for that step. Show it once or twice, then stop. N, M, K need the owner's choice and a phone test. They are not set by any source.
- Frequency cap: Apple suggests a display frequency across tips, for example once per 24 hours. NN/g warns that repeats train people to ignore all hints.

### 3.4 What users complain about

- Primary research (NN/g) gives the reasons users skip or dislike: tutorials interrupt, appear out of context, must be memorised, make a simple app look complex, and repeated promotion of known features. These are research findings, not complaint counts.
- Direct complaint data (store reviews, forums) was not collected: low trust. I did not use it.

## 4. Fits PUMPLEX

Each point links to the owner's charting answers in `docs/tickets/tutorial/MAP.md`. Strength: A = the sources agree.

1. **Buddy tips in the Coach bubble, one at a time, at first encounter.** Fits Apple tips, NN/g and Android in-context onboarding. Keep each tip to one or two sentences. No flavour lines (matches the owner rule). Show one tip at a time, never two at once.
2. **Walk-through limited to the first workout, three steps (swipe right, DONE or delete, FINISH).** This is a bounded exception to Apple's "tips do not guide through the app". It is fine because it is short and skippable. Do not extend it to other screens. CHALK and the plan get a single tip each, as the owner chose.
3. **Learn on the real first set.** Supported by Apple and NN/g. Make sure that a wrong swipe is cheap: left swipe deletes, tap edits. Say this in the step text only if a test shows people fear the mistake.
4. **One-tap skip, replay in Settings, tips still come once each, one setting turns all tips off.** Matches Apple (skipped tutorial not shown again, findable later) and NN/g (replay). The "turn off all tips" setting is also good practice because NN/g warns against hints people cannot dismiss for good.
5. **Spotlight only for one control, and only if it is cheap.** NN/g allows it. Rules from NN/g: make the dim layer look unlike the real UI, and let a tap on the lit control work for real (do not block it). Respect reduced motion: no animated pulse then, a static ring instead. Add the same words to the semantics tree.
6. **Pulsing ring (D212) and nudge are motion.** Apple and WCAG 2.3.3 say motion must be optional. Read `disableAnimations` (Android) and `reduceMotion` (iOS). With either on, show a static ring and the text tip. The swipe-log spec already drops the nudge for reduced motion (D207). Keep that.
7. **Tap-to-log setting (D516) is required by access rules, not only a nicety.** Android: do not rely on gestures for all actions. WCAG 2.5.1 and 2.5.7: a single-pointer, non-swipe path. Gmail, Todoist and Mail all allow changing swipe actions. Put the setting where a user can find it without a screen reader. Plan its tap target at 48 dp or more. Own: also teach the tap path in the tutorial when the setting is on (show "tap LOG" in the tip, not "swipe").
8. **Screen-reader users get custom actions, not a visual tutorial.** Android and Flutter agree: expose "Log set", "Done", "Delete set" as custom semantics actions (already in swipe-log D516). For the tutorial, give the tip text as a normal semantics node. Skip the spotlight dim layer for screen-reader users (no animation, no focus trap), but keep the Buddy tip text. Own: test with TalkBack on the Samsung and the OPPO.
9. **Existing players: one tip on the next open row, once.** Matches TipKit eligibility rules (people who know a feature never see its tip). Use the "sets logged in the app" count that the swipe-log spec already defines.
10. **Reminders: in app only, capped.** Use the TipKit model: eligible by event and idle time, then a hard cap (own suggestion: show at most twice for each step, never within the same session after the player acts). The numbers need the owner and a phone test. No source fixes them.
11. **"Seen" state.** TipKit keeps tip state in a persistent datastore and can sync it. For PUMPLEX, keep "seen" flags in the Save so they follow a backup. This is a decision for the grilling ticket (open question in MAP.md). Source support: only that TipKit persists and optionally syncs state.
12. **Setup (character creation) nudges.** Android and Apple: collect only what is needed, give defaults, postpone customisation. Keep any Setup nudge to a plain tip near the control, not a gate.
13. **The right swipe is non-standard.** NN/g warns about non-standard swipes and multi-meaning swipes. The tutorial should say the one meaning per state: right = finish this row (log or DONE), left = delete. Show lime, blue and pink with the words, never colour alone.
14. **Edge conflicts.** Do not point the tutorial at a swipe that starts at the screen edge. Teach the swipe starting from the row's middle. Wait for the swipe-log ticket 01 edge spike result.

## 5. Open points for the grilling and spec tickets

- Stuck thresholds (N seconds, M taps, K reminders): need owner choice and a phone test.
- Where the "seen" flags live and what LOAD BACKUP does (MAP.md "Not yet specified"). TipKit syncs state, but PUMPLEX has no cloud, so it is a Save question.
- Whether the dim spotlight is worth its cost: NN/g allows it but also says overlays fail when stacked or confused with the real UI. One control at a time only.
- Exact ro and en text. Plain, short, no joke lines.

## 6. Gaps and weak evidence

- Material 3 gestures page and Apple Onboarding HTML page did not render. I read Apple's Markdown versions instead. The M3 page is unread.
- Hevy official help page returned HTTP 403. Hevy, Fitbod and iOS Mail points rest on search-result text (grade B/C).
- Strong and Fitbod tutorial behaviour: not found. Not claimed.
- Duolingo: only secondary sources (grade C), except the blog line that Duo reminds learners.
- Game tutorial design: only secondary commentary on Mario 1-1 (grade C). Apple HIG gives the A-grade principle.
- No source gives stuck-detection thresholds. TipKit's `Event` and `Rule` model is the only primary reference, and I read its overview page only.
- No measured data on coach-mark effect: NN/g says so itself.
- The Android gesture-navigation facts came through a search summary of the official page. The page itself was not opened.
