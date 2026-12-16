# Research: adaptive pacing for PUMPLEX unlocks

Date: 15 Dec 2026. Question from the owner: should progression "be calculated as we go" to keep users hooked, like ad algorithms?

Constraints: XP sources stay as they are (10 per set, +50 first set, 8% critical x3). Only unlock levels or pace mechanics may change. The app has no ads and no money in the loop.

## Summary (5 lines)

1. Adaptive difficulty is real and proven in games, but it adjusts challenge. It does not usually adjust unlock levels.
2. The best field test found (300,000 players, 12 weeks) shows that easing the game for players at risk of quitting raised retention. That game had money in the loop.
3. Gamification helps physical activity a little, and the effect after the program ends is small and uncertain. Habits take a median of 66 days, with a range of 18 to 254.
4. Random rewards tied to money are regulated (loot boxes). Rules on "addictive design" are growing in the EU. A plain, visible, honest unlock ladder faces no store or legal rule that I found.
5. Hidden adjustment risks a fairness complaint when players compare levels. A visible rule ("next unlock within N workouts") avoids this.

---

## Part 1. Facts

Confidence tags: [P] primary or peer-reviewed, [V] vendor or studio own write-up, [S] secondary, only a search summary, check before relying.

### 1. Adaptive pacing and dynamic difficulty in games

**What it is.** Dynamic difficulty adjustment (DDA) changes the challenge while the player plays. Hunicke and Chapman state the problem: games are "boring when they are too easy and frustrating when they are too hard", and most games keep challenge static. [P] [Hunicke and Chapman, "AI for Dynamic Difficulty Adjustment in Games"](https://users.cs.northwestern.edu/~hunicke/pubs/Hamlet.pdf)

**Cost.** The same paper says DDA "takes control away from the designer and puts it in the hands of code", and that few commercial games ship it. [P] same link.

**Left 4 Dead AI Director.** Valve's own slides call it "Adaptive Dramatic Pacing". It estimates each player's "emotional intensity" and removes major threats when intensity is too high. The goal is peaks and valleys of excitement. [V] [Booth, GDC 2009, "The AI Systems of Left 4 Dead"](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)
This adjusts moment-to-moment threat in one play session. It is not a long-term unlock schedule.

**Rubber-banding.** In racing and MMO games, heuristic tuning often becomes "very noticeable". One study found players preferred a model-based approach over crude rubber-banding. [S] See the Smeddinck result summarised in the search, original not opened. Treat as weak.

**Retention evidence (strongest found).** Ascarza, Netzer and Runge ran a randomized field trial. About 330,000 players of a mobile free-to-play game were followed for 12 weeks. Players at higher risk of churning (identified from recent activity) got an easier game. Lower difficulty "increases both immediate engagement and long-term retention". [P] [Ascarza, Netzer, Runge, Int. J. of Research in Marketing, 2025](https://doi.org/10.1016/j.ijresmar.2025.01.006) (preprint: [Columbia](https://business.columbia.edu/sites/default/files-efs/citation_file_upload/Personalized_games.pdf)).
Limits: this game sold progress for money, so the firm's goal was spend. Spend rose in the long run because players stayed. The effect size varied a lot between players. The adjustment was made to game rounds, not to unlock levels.

**Duolingo.**
- Birdbrain estimates learner ability and exercise difficulty after every exercise. Duolingo says its A/B tests show lessons at the right difficulty "helped our learners learn more". [V] [Duolingo blog, Birdbrain](https://blog.duolingo.com/learning-how-to-help-you-learn-introducing-birdbrain)
- Separating the streak from the daily goal raised day-14 retention by 3.3 percent (relative) and the share of daily learners on a streak by 10.5 percent. Duolingo says a goal "appeared to be a barrier to forming a daily habit". It also notes a downside: fewer learners hit their full daily goal. [V] [Duolingo blog, Improving the streak](https://blog.duolingo.com/improving-the-streak)
- Lesson for PUMPLEX: the retention gain came from lowering the bar for the smallest daily action, not from random rewards.

**Fitness apps.**
- Apple: the Apple Watch page says the watch recommends a new Move goal each week, tailored to activity. [V] [Apple, Close Your Rings](https://www.apple.com/watch/close-your-rings/). The Monday summary detail comes from a 2018 user-forum answer, so I label it [S]. Apple's [support page](https://support.apple.com/HT212501) confirms the user can change goals at any time. I did not find an Apple document that describes the suggestion rule. I found no retention data for it.
- Fitbit: Daily Readiness (Premium) compares recent activity, sleep and HRV to a personal baseline, needs about 4 days of wear for a baseline, and gives a daily Active Zone Minutes goal. Fitbit says goals "adapt" over time. [V] [Fitbit help](https://support.google.com/fitbit/answer/14236710)
- Strava: I found no official source for adaptive goals. Not covered.
- Common pattern: these adapt a **goal** (target for the user), the user can see and change it, and no source I found proves it improves retention.

### 2. Gamification and retention in fitness

- Meta-analysis of 16 randomized trials, 2,407 people: gamified interventions had a small-to-medium effect on physical activity (g = 0.42, 95% CI 0.14 to 0.69). Steps per day rose by about 1,610 (CI 372 to 2,847). The effect on moderate-to-vigorous activity was not significant (g = 0.31, CI -0.19 to 0.80). The authors call the effect "volatile" with a small long-term part. [P] [Mazeas et al., JMIR 2022](https://www.jmir.org/2022/1/e26779). Numbers are from a search summary of the abstract; I could not open the page.
- Standalone gamified smartphone apps "may increase" physical activity. [P] [Systematic review and meta-analysis, Am J Prev Med 2022](https://pubmed.ncbi.nlm.nih.gov/34893387/)
- A 275-day gym study (52 members): gamification raised course bookings against baseline, and elements matched to player type did better. [P, small] [Altmeyer et al., 2021](https://arxiv.org/pdf/2107.12597)
- App-store reality: in a study of 38 health and fitness apps, retention fell to about 9 percent a month after download, and few apps used retention-oriented gamification. [P, small] [CEUR-WS paper](https://ceur-ws.org/Vol-3609/paper9.pdf)
- A field study found that single gamification elements do not guarantee retention, but a richer mix worked. [P] [Sensors 2023](https://www.mdpi.com/1424-8220/23/5/2598/html)
- Extrinsic rewards can reduce intrinsic motivation. Across 128 experiments, engagement-, completion- and performance-contingent rewards all lowered free-choice interest (d = -0.40, -0.36, -0.28). [P] [Deci, Koestner, Ryan 1999](https://pubmed.ncbi.nlm.nih.gov/10589297/) Lab tasks, not gyms; use as a caution only.
- Habit timing: 96 adults repeated one daily behavior for 84 days. Time to peak automaticity averaged 66 days. The range ran from 18 to a predicted 254 days. Missing one day did not matter much. Very inconsistent people did not form habits. Simple behaviors formed faster. [P] [Lally et al. 2010, Eur J Soc Psychol, doi 10.1002/ejsp.674](https://www.ucl.ac.uk/news/2009/aug/how-long-does-it-take-form-habit) (summary page; the UCL page was blocked when I tried to open it, so the figures come from search results and the [BPS digest](https://bps.org.uk/research-digest/how-form-habit)).
  - Link to PUMPLEX: a level-50 ladder that takes 22 to 94 weeks (154 to 658 days) is longer than the 66-day habit window for most people. Early unlocks matter for the first 2 to 3 months.

### 3. Variable-ratio rewards, engagement design, ethics and rules

- Evidence that **paid** random rewards link to problem gambling: in 7,422 gamers, loot-box spend tracked problem-gambling severity (eta-squared 0.054). The direction of cause is unknown. A replication found a similar link. A card-pack study found none. [P] [Zendle and Cairns, PLOS ONE 2018](https://eprints.whiterose.ac.uk/139116/1/journal.pone.0206767.pdf); [replication 2019](https://eprints.whiterose.ac.uk/143229/3/journal.pone.0213194.pdf); [card-pack study 2021](https://pmc.ncbi.nlm.nih.gov/articles/PMC8023484)
- I did not find a trial that isolates variable-ratio schedules in a no-money fitness app. That evidence gap is real. Do not claim the 8% critical hit "hooks" or "does not hook" users.
- Apple App Store: apps with "loot boxes or other mechanisms that provide randomized virtual items for purchase must disclose the odds ... prior to purchase" (guideline 3.1.1). [P] [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/). It covers items sold for money. The visible guideline text I read has no rule on addictive or manipulative design as such (I could not read the final 14k characters, where 5.x sits).
- Google Play: since 2019, apps that sell randomized virtual items must show odds before purchase. [S] [Fenwick summary](https://fenwick.com/insights/publications/google-play-now-requires-disclosure-of-loot-box-odds). I did not read the live policy; check it.
- EU Digital Services Act Art. 25 bans interface design that deceives or manipulates, or distorts free choice, on online platforms. It excludes practices covered by the Unfair Commercial Practices Directive or GDPR. Critics call it vague. [S] [Springlex, DSA Art. 25](https://www.springlex.eu/en/packages/dsa/dsa-regulation/article-25/); [Osborne Clarke](https://www.osborneclarke.com/insights/digital-fairness-act-unpacked-dark-patterns). A single-developer fitness app is probably not an "online platform" under the DSA, but I did not confirm this.
- EU Digital Fairness Act: the Commission consulted on addictive design until 24 Oct 2025. Trade press reports a proposal dated 11 Nov 2026 with rules on paid variable-reward systems and an option to switch off addictive features. Only two outlets confirm the date. [S, verify] [Osborne Clarke](https://www.osborneclarke.com/insights/proposed-eu-digital-fairness-act-targets-addictive-design-dark-patterns-and-unfair); [Parliament legislative train](https://www.europarl.europa.eu/legislative-train/theme-protecting-our-democracy-upholding-our-values/file-digital-fairness-act). Check the official text before relying.
- UK ICO Children's code: the binding standard concerns nudges toward giving more data or weakening privacy. The ICO also lists likes and streaks as reward loops in guidance for children's services. Wellbeing nudges (take a break) are encouraged. [S] [ICO nudge techniques](https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/childrens-information/childrens-code-guidance-and-resources/age-appropriate-design-a-code-of-practice-for-online-services/13-nudge-techniques/) (page blocked for me; from search summary).
- US FTC staff report on dark patterns (Sept 2022) covers subscriptions, cancellation, hidden terms and data tricks, including children's apps. It does not target level pacing. [P] [FTC report](https://www.ftc.gov/system/files/ftc_gov/pdf/P214800%20Dark%20Patterns%20Report%209.14.2022%20-%20FINAL.pdf). Academic typologies: [Gray et al., CHI 2018](https://dl.acm.org/doi/10.1145/3173574.3174108); [Mathur et al., CSCW 2019](https://arxiv.org/abs/1907.07032).
- Net: no rule I found regulates a free, no-ads, no-purchase unlock ladder. The risk is ethical and about trust, not legal. Re-check if PUMPLEX adds paid cosmetics with random drops.

### 4. Player perception and fairness

- Hunicke and Chapman say DDA works best when players do not notice it. The summary I read states the authors "stress the importance of covering up the existence" of adaptation. [S] [Wikipedia summary of DDA](https://en.wikipedia.org/wiki/Dynamic_game_difficulty_balancing). I did not find the exact sentence in the paper text I extracted, so treat it as unconfirmed.
- DDA can lower self-efficacy of weaker players and be seen as unfair by stronger ones. [S] Mantz et al. exergame study, as summarised by search; original not opened. A 2025 preprint says players accept adaptations that answer clear struggle and may reject ones that seem arbitrary. [S, weak] [Preprints.org 2025](https://www.preprints.org/manuscript/202511.2251)
- Duolingo reports that showing difficulty indicators on exercises got a very positive response ("transparency"). [V] [Duolingo blog](https://blog.duolingo.com/duolingo-difficult-exercises)
- I found no study on what happens when a player discovers a hidden unlock adjustment, or on level-comparison fairness in a no-money app. This is a gap; the fairness points below are reasoning, not evidence.
- Stored "Highest level" (owner rule: unlocks never close): any rule that moves an unlock earlier only adds access. A rule that raises an unlock later must not remove access already granted.

---

## Part 2. Design options (facts about each, no ranking)

Pace data from ticket 02: level 10 comes in week 2-5, level 50 in week 22-94, depending on mode and workouts per week. The spread at level 50 is about 4x.

### (a) Fixed ladder (unlock at fixed levels)
- Evidence: this is the current design. No study compares it against adaptive ladders in a fitness app. Duolingo, Apple and Fitbit evidence is for adaptive goals, not for unlock ladders.
- Risks: a 2-workouts-a-week lifter reaches the same unlock about 4x later than a 4-workouts one. Long dry stretches in weeks 2 to 12 may hurt the habit-forming window (Lally).
- Needs: nothing new. Level and Highest level are stored already.

### (b) Fixed ladder keyed to workouts or weeks, not levels
- Evidence: indirect. Lally shows habits form by repetition over days, and missing one day does not matter. A workout count rewards the repeat itself. The Duolingo streak/goal split shows that lowering the smallest action raised retention. No direct trial for unlock counts.
- Risks: workout count ignores effort inside a workout, so XP and unlocks can drift apart. Users who log tiny sessions could farm unlocks. Needs a minimum rule (for example N sets). Week-keyed unlocks can feel like a calendar gate and may punish a missed week.
- Needs: a stored count of finished workouts (can be derived from history if the backup keeps workout records; check the backup format). Highest level stays as is. Rules and copy change in tickets 03 and 04.

### (c) Per-player ladder, computed once from the first weeks of pace
- Evidence: weak for fitness. Closest are Apple's weekly Move goal and Fitbit's baseline (Fitbit needs about 4 days of wear). Both set a goal from the user's own history. No retention data was found for either.
- Risks: the first weeks are not stable (Lally: wide spread). Early pace may reflect a motivation spike. If the ladder is hidden, the same level means different unlock needs for two players. If shown, users can game it by going slow early.
- Needs: a stored ladder (list of unlock levels or thresholds per player) and the date or workout count when it was computed. It must go into the backup and the restore path, or it will be recomputed differently on a new phone. Needs a rule for users who change mode or frequency later.

### (d) Live adaptive pacing ("next unlock within N workouts", catch-up XP after a gap)
- Evidence: the strongest supporting study is Ascarza et al.: easing difficulty for players at risk of churning raised retention in a 12-week randomized trial. That was a money game and adjusted rounds, so transfer is partial. Lally supports gap tolerance (one missed day matters little). Duolingo shows small, visible mechanics change retention by a few percent.
- Risks: this is the only option that changes the numbers the player sees without a clear rule. XP sources are fixed by the owner, so catch-up XP may break that rule unless it is framed as an unlock pace change, not as XP. Hidden adjustment risks a fairness complaint if players compare levels. It can read as manipulation if tuned to pull a lapsing user back. Needs the Highest level rule: never close.
- Needs: more stored state (last workout date, current "distance to next unlock", any bonus given), an event log so a restore reproduces the same state, tests on edge cases (time zones, clock changes, edits to past workouts), and a visible rule in the UI. Higher build and test cost than the other options.

### What would break across all options
- Backup and restore: any new stored value (workout count, per-player ladder, bonus given) must be in the backup, or a restore changes the player's unlocks.
- Highest level: keep it as the unlock key; never compute unlocks from current level alone.

---

## Part 3. Recommendation (my view, not a fact)

1. Do not build hidden, ad-style personalization. The evidence for it in a no-money fitness app does not exist, and the fairness and trust risk is real. The owner's "kind of how ad algorithms work" comparison fits engagement-maximising feeds, which this app does not need.
2. The parts of "calculated as we go" that have support are small and visible: ease the first weeks, and do not punish gaps. Ascarza et al. and Lally both point that way.
3. Start with (b), the fixed ladder keyed to workouts, with the first few unlocks close together (inside the first 2 to 4 weeks). Keep a minimum-sets rule for a workout to count. This keeps the same ladder for everyone and removes the 4x pace spread for early unlocks.
4. If more is wanted later, add one visible, stated rule from (d): "next unlock is never more than N workouts away." State N in the UI. Do not add catch-up XP, because it touches XP sources. Frame it as the unlock distance only.
5. Skip (c). Its fairness and restore cost is highest and its evidence is thinnest.
6. Keep Highest level as the unlock key in every option, and put any new counter in the backup.
7. Before launch, test the chosen rule with the owner on the pace table (ticket 02). Check that no one waits more than about 2 weeks for the next unlock during the first 66 days.
8. Open facts to verify before relying on them: the live Google Play policy text, the official Digital Fairness Act text, Apple's Move goal documentation, and the Hunicke "cover up" sentence.
