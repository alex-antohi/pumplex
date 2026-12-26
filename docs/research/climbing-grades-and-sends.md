# Climbing grades and how sends are logged

> Audited 26 Dec 2026, when the report came to main. Corrected: the grade table check, and a dead KAYA link is removed. theCrag and 27Crags blocked the audit. The ticket file is on the branch `wayfinder/more-sports`, not on main.

Ticket: `docs/tickets/workout-buddy/04-climbing-grades-and-sends.md`.
Context: D242 (one sport "Climbing" with three kinds), D246 (climbing logs sends per grade).
Date: 13 Dec 2026.

## 1. Grade scales and where they are used

| Scale | Kind | Where | Source |
|---|---|---|---|
| French (5a, 6b+, 7c) | Roped routes (sport) | Europe, and worldwide next to YDS | [Wikipedia](https://en.wikipedia.org/wiki/Grade_(climbing)) |
| YDS (5.9, 5.12a) | Roped routes | North America, and worldwide | [Wikipedia](https://en.wikipedia.org/wiki/Grade_(climbing)) |
| UIAA (VI+, VIII) | Roped routes | Germany, Austria, Switzerland, Czechia, Slovakia, Hungary | [Wikipedia](https://en.wikipedia.org/wiki/Grade_(climbing)) |
| Ewbank (18, 25) | Roped routes | Australia, New Zealand, South Africa | [Wikipedia](https://en.wikipedia.org/wiki/Grade_(climbing)) |
| V-scale (V0, V5) | Boulders | North America, and gyms worldwide | [Wikipedia](https://en.wikipedia.org/wiki/Grade_(climbing)) |
| Font (6A, 7B+) | Boulders | Europe | [Wikipedia](https://en.wikipedia.org/wiki/Grade_(climbing)) |
| Gym colours | Gym boulders and routes | Per gym | see section 4 |

OSM advice: use the scale that is most common at that place ([OSM wiki](https://wiki.openstreetmap.org/wiki/Climbing/Grading)).
Wikipedia says indoor boulder grades often feel softer than outdoor grades up to about V7 / Font 7C+.

## 2. Conversion table

Every source says that no conversion is exact.
Mountain Project says: "No conversion chart is perfect"
([Mountain Project chart](https://www.mountainproject.com/international-climbing-grades)).
Use the table for display and for ranking. Do not use it as a rule.

Roped routes. Rows that Wikipedia and the Mountain Project chart both support:

| French | YDS | UIAA | Ewbank |
|---|---|---|---|
| 5a | 5.7 | V+ | 15 |
| 5b | 5.8 | VI- | 16 |
| 5c | 5.9 | VI | 17 |
| 6a | 5.10a | VI+ | 18 |
| 6b | 5.10c | VII | 20 |
| 6c | 5.11a | VII+ | 22 |
| 7a+ | 5.12a | VIII+ | 25 |
| 7b+ | 5.12c | IX- | 27 |
| 7c+ | 5.13a | IX+ | 29 |
| 8b | 5.13d | X | 31 |
| 8b+ | 5.14a | X+ | 32 |
| 8c+ | 5.14c | XI- | 34 |
| 9a+ | 5.15a | XI+ | 36 |
| 9c | 5.15d | XII+ / XIII- (sources differ) | 39 |

Caveat: the Mountain Project page text was condensed by a fetch tool.
The main rows of the table and all V and Font pairs matched the [live chart](https://www.mountainproject.com/international-climbing-grades) on 26 Dec 2026.
Check the in-between rows (5.10d to 5.12b, 5.13b, 5.13c) before release.

Boulders. V and Font:

| V | V0 | V1 | V2 | V3 | V4 | V5 | V6 | V7 | V8 | V9 | V10 | V11 | V12 | V13 | V14 | V15 | V16 | V17 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Font | 4 | 5 | 5+ | 6A | 6B | 6C | 7A | 7A+ | 7B | 7C | 7C+ | 8A | 8A+ | 8B | 8B+ | 8C | 8C+ | 9A |

Source: [Mountain Project chart](https://www.mountainproject.com/international-climbing-grades).
Wikipedia says the two scales "align exactly" from V9 / 7C up.
Below that, one V grade can span two Font grades (for example V0 is about 4 to 4+).
The V-scale does not map to YDS ([Alpine Institute](https://www.alpineinstitute.com/?p=132870)).
Do not convert between route and boulder scales.

## 3. How apps log a send

Standard terms (roped climbing). Mountain Project users and theCrag agree on the core:

| Style | Meaning |
|---|---|
| Onsight | Clean ascent, first try, no beta |
| Flash | Clean ascent, first try, with beta |
| Redpoint | Clean ascent after earlier tries |
| Pinkpoint | Redpoint with pre-placed gear (trad) |
| Top rope | Clean on top rope |
| Fell / hung | Tried, fell or hung. Not a send |
| Working / project | A route you are still trying |

Sources: [Mountain Project thread](https://www.mountainproject.com/forum/message/124984445),
[theCrag tick types](https://TheCrag.com/en/article/ticktypes) (page gave HTTP 403 to our fetch; read only through search snippets).
Boulders: users say nobody onsights a boulder, so "flash" is the top style
([same thread](https://www.mountainproject.com/forum/message/124984445)).

What each app stores:

| App | What it logs | Source |
|---|---|---|
| Mountain Project | Tick with style (lead onsight, flash, redpoint, pinkpoint, TR, fell/hung), pitches, grade | [forum](https://www.mountainproject.com/forum/message/124984445) |
| theCrag | Tick types incl. onsight, flash, redpoint, hang dog, "working" for projects | [theCrag](https://TheCrag.com/en/article/ticktypes) |
| 27 Crags | Ascent type field: onsight, flash, redpoint, top rope. Profile table counts per grade and type | [example profile](https://27crags.com/climbers/chriss/ascents) |
| KAYA | Each post is a send by default. Switch "Send" off to log an attempt with an attempt count. Flash is a first-try send. Session = activity within 24 h. Grade-list mode for gyms without a partner | [KAYA blog](https://kayaclimb.com/blog/logging-attempts-on-kaya), [glossary](https://support.kayaclimb.com/en/articles/16101848-glossary-of-climbing-terms-used-in-kaya) |
| TopLogger | Attempt count, top-rope or lead flag, filter by grade and colour, circuits | [App Store](https://apps.apple.com/au/app/toplogger/id1289479862) |
| Vertical-Life | Logbook synced to web. We found no public detail on send styles | [App Store](https://apps.apple.com/us/app/-/id710386774) |

KAYA stresses a pattern: log attempts too, because sends alone skew the "ascent pyramid".
Small trackers use the same shape: grade, attempts, and top / flash / fail
(for example [Flashd](https://apps.apple.com/us/app/flashd/id6759596452)).

## 4. Gym colour circuits

- There is no standard. Colours are a gym convention on top of the V-scale or French grades.
- A colour often stands for a band, for example yellow = V2-V3 and green = V4-V5.
  Some gyms use colour only as a relative order, with no V grade at all.
  Source: [Gripped](https://gripped.com/?p=30104) via search result.
- Some gyms use their own scales (numbered hexagons, C1-C8). Source: same.
- UK gyms may show colour, a V band, or a French grade: see [BMC](https://thebmc.co.uk/en/indoor-climbing-grades-explained) (HTTP 403 to our fetch; from search result only).
- The mapping differs from gym to gym. Climbers read a legend on the wall or ask staff.

Consequence for the game: do not ship a fixed colour-to-grade table.
Offer a default order of colours, and let the player map each colour to a V band once for each gym.

Suggested starter mapping (our own guess, not a source):

| Circuit step | Example colours | V band | Font band |
|---|---|---|---|
| 1 | white, yellow | V0 | 4 |
| 2 | green | V1-V2 | 5 to 5+ |
| 3 | blue | V3-V4 | 6A to 6B |
| 4 | red | V5-V6 | 6C to 7A |
| 5 | black, purple | V7+ | 7A+ and up |

For counting, a coloured send counts at the band's lower grade, unless the player types an exact grade.

## 5. Minimum facts for "sends per grade" (D246)

One row per climb, for all three kinds:

| Field | Values | Why |
|---|---|---|
| `kind` | `route`, `outdoor_boulder`, `gym_boulder` | Picks the scale and the style list |
| `scale` | `french`, `yds`, `uiaa`, `v`, `font`, `gym_colour` | Reads the grade correctly |
| `grade` | Text as the player sees it (`6b+`, `5.10c`, `V4`, `green`) | Display |
| `grade_rank` | Integer on one ladder per kind (route ladder, boulder ladder) | Counting and charts |
| `result` | `send` or `attempt` | A send needs a clean top |
| `style` | `onsight`, `flash`, `redpoint` (routes); `flash`, `send` (boulders) | XP and stats |
| `attempts` | Integer, at least 1 | Flash = 1 attempt. Shows progress |

Optional later: `project` flag, `top_rope` flag, `pitches`, note, photo.
Session facts (time, date) come from the timer in D246.
A project is just a series of attempt rows on the same climb. It needs no extra field in v1.

Rules that keep the flow simple:

- One tap logs a send at the last grade used. A long press logs an attempt.
- "Sends per grade" = count of rows with `result = send`, grouped by `grade_rank`.
- Gym colour rows get `grade_rank` from the gym's colour map.

## 6. Recommendation

Default scale per kind, set from the device region and changeable in settings:

| Kind | Default | Alternative |
|---|---|---|
| Routes | French (rest of world) | YDS (US, Canada), UIAA, Ewbank (AU, NZ) |
| Outdoor boulders | Font (Europe) | V (US, Canada, and gyms elsewhere) |
| Gym boulders | Gym colour circuit with a V band | Exact V grade, Font |

If region is unknown, use French for routes and V for boulders. V is simpler: whole numbers, open ended.
Store `grade_rank` on one ladder per kind. Convert to the shown scale with the tables in section 2.
Keep the minimum row from section 5. Add the rest only when a ticket needs it.

## Gaps

- Crimpd and Vertical-Life: no public documentation found. Check the apps before the spec.
- theCrag and BMC pages blocked our fetch. Their content here comes from search summaries.
- Mountain Project chart rows in the middle of the route table need a check against the live page.
