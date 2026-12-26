# Burger menu: what other apps put in it, and what Google Play needs

> Audited 26 Dec 2026, when the report came to main. Corrected: two summary lines that said more than the tables. The app now has a Menu with CONTACT and PRIVACY POLICY (`lib/views/menu.dart`). The Hevy and Habitica pages blocked the audit, so they are not checked again.

Ticket: docs/tickets/burger-menu/01-menu-items-research.md
Date: 2026-12-15. Menu labels change with app updates.

## Short answer

- Strong, Hevy and JEFIT put settings behind the profile area, not in a drawer.
- Habitica (Android) has a real menu: a three-bar icon opens a drawer.
- Play needs a privacy policy link inside the app. It does not need account deletion for an app with no accounts.
- Contact and support was found for Hevy, JEFIT and Habitica. No source was found for Strong.

## Where the menu opens from

| App | Entry point | Opens as | Source |
|---|---|---|---|
| Hevy | Profile tab, gear icon top right | Full settings page | https://help.hevyapp.com/hc/en-us/articles/33882110558743 |
| Hevy | Grey "Settings" button inside a live workout | Workout settings only | https://help.hevyapp.com/hc/en-us/sections/34136262177559-Settings |
| JEFIT | "More" menu (Contact Us page is listed there); app version is in "profile settings" | Menu plus profile settings | https://www.jefit.com/help-center |
| Strong | Profile, then settings icon (not confirmed by Strong; fan site only) | Settings page | https://help.strongapp.io (categories only, no path stated) |
| Habitica | Three-bar icon opens the menu; gear icon inside leads to Settings | Drawer, then page | https://habitica.fandom.com/wiki/Settings (community wiki, not official) |

Notes on source quality:
- Hevy: official help pages. Good.
- JEFIT: official help page, but it states little. Good for Contact only.
- Strong: official help site returned only category names. The path is from third parties. Weak.
- Habitica: no official page was readable. The wiki is community written. Weak.
- Pattern: Hevy and Strong (weak source) use a gear icon on a profile screen. JEFIT uses a More menu. A drawer is rare in loggers.

## Candidate menu items

Mark: Play requires / common / rare.

| Item | Mark | Seen in | Source |
|---|---|---|---|
| Privacy policy (link) | Play requires | All apps on Play | https://support.google.com/googleplay/android-developer/answer/10144311 |
| Contact / support (email or form) | common | Hevy ("Contact Us": feature request, bug report, get help), JEFIT (support@jefit.com, "Contact Us" under More), Habitica (Menu, Support, Submit Feedback) | https://help.hevyapp.com/hc/en-us/articles/34161316169239 ; https://www.jefit.com/help-center ; https://habitica.fandom.com/wiki/Settings |
| Settings (units, timer, sounds, language) | common | Hevy (Workouts: timer, warm-up and plate calculators), Habitica | https://help.hevyapp.com/hc/en-us/sections/34136262177559-Settings |
| Export / backup data | common | Hevy ("Export & Import Data"), Strong (CSV export, third-party report) | https://help.hevyapp.com/hc/en-us/articles/38001424401943 (page blocked for us; path came from search snippet) |
| Import data | common | Hevy (imports Strong CSV) | same Hevy article |
| Account settings (email, password, username) | common, but not for PUMPLEX | Hevy | https://help.hevyapp.com/hc/en-us/sections/34136262177559-Settings |
| Notifications | common | Hevy | same |
| Privacy and social (private profile) | rare for PUMPLEX (needs social/accounts) | Hevy | https://help.hevyapp.com/hc/en-us/articles/34461853165079 |
| About / app version | common | JEFIT (version in profile settings), Habitica (Menu, About, Report a Bug) | https://www.jefit.com/help-center ; https://habitica.fandom.com/wiki/Settings |
| Report a bug | common | Hevy, Habitica | links above |
| Subscription / manage plan | common, not for PUMPLEX (no IAP noted) | JEFIT (links to Android subscription management) | https://www.jefit.com/help-center |
| Terms of service | common | Strong (published at help site) | https://help.strongapp.io/article/179-strong-terms-of-service |
| Delete account | Play requires only when the app has accounts. Not needed for PUMPLEX | Play policy | https://support.google.com/googleplay/android-developer/answer/13327111 |
| Delete all data on phone | rare (not found in any source) | none | no source; PUMPLEX idea only |
| Rate the app / share | not verified | none | no primary source found |

## What Google Play requires

1. Privacy policy link in the Play Console field AND inside the app.
   - Quote: "All apps must post a privacy policy link in the designated field within Play Console." The same page says the policy must also be available in the app.
   - It applies to all apps, even apps that collect no data.
   - Source: https://support.google.com/googleplay/android-developer/answer/10144311
2. Data safety form: "Even developers with apps that do not collect any user data must complete this form and provide a link to their privacy policy."
   - Source: https://support.google.com/googleplay/android-developer/answer/10787469
3. Account deletion: only for apps where users can create an account in the app (or are sent to create one outside it). The policy then needs an in-app delete path and a web link.
   - PUMPLEX has no accounts, so this does not apply.
   - All developers still answer the deletion questions in the Data safety form. The form page does not say whether a no-data app skips the deletion question. It seems to skip it, but this is not stated.
   - Source: https://support.google.com/googleplay/android-developer/answer/13327111
4. Contact: no in-app contact item is required by the pages above. Play does show the developer email on the store listing. We did not find a rule that forces a contact item in the menu. Treat it as "common", not "Play requires".

## Gaps and cautions

- Strong's official help did not show its settings path. Check the real app before copying it.
- Habitica data comes from a community wiki. The official app source was not reachable (404).
- Hevy help pages for Contact and Export returned 403 to our fetch tool. Their content came from search result summaries of the same pages.
- Nothing found for JEFIT export or delete account.
- The exact in-app wording Play wants for the privacy link is "link or text inside the app". A menu item is the usual way, but not the only one.

## Suggested minimum for PUMPLEX

1. Privacy policy (Play requires).
2. Contact / support (common).
3. Settings, export/backup, about with version (common).
4. Skip: accounts, delete account, subscription, social privacy.
