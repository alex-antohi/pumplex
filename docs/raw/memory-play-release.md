---
name: play-release
description: "Google Play upload plan: closed testing track, version code 4 live, upload only when home-cards is all done"
metadata:
  node_type: memory
  type: project
  originSessionId: 2b5956de-8eb1-408c-b089-64406e7df5e7
  modified: 2026-12-16T08:55:13.088Z
---

Owner, 14 Dec 2026 (later the same day): upload main to closed testing now (1.0.3, vc 5), and upload a new version again when home-cards is all done.
- Track: closed testing ("Closed testing - Alpha"), release "closed testing 1", version code 4 (1.0.2), released 7 Dec 2026. Console URL is in the owner's message; the owner signs in to the browser pane.
- Plan: build `flutter build appbundle --release --build-name=1.0.3 --build-number=5` (or higher) in a clean worktree of main with android/key.properties copied (never read it); upload through the browser; write en/ro notes; stop before "Start rollout" and ask the owner.
- The OPPO runs an upload-key sideload build: keep it off Play updates (signature differs, uninstall wipes data). See [[phone-install]].

**Why:** the owner wants one Play release with the finished Home cards.
**How to apply:** after the home-cards merge into main, offer the Play upload. Related: [[simplify-map]].
- 14 Dec 2026: 1.0.3 vc5 from main da5cc82 sent for review with new store descriptions (en-US only). Upload via Claude in Chrome: the owner drags the .aab (41 MB, over the 10 MB tool limit); copy it to pumplex/build/ first so reveal_path works.
- 16 Dec 2026, owner: "version number is your job". pubspec now holds the NEXT Play release: 1.0.4+6 (main 9a1a39b6); the Menu shows it. After each Play upload, bump pubspec to the next name+code unasked. Burger icon (three dots, PxIcon('menu')) is fine (owner).
- 15 Dec 2026: home-cards merged into main (c4e320cc). OPPO got arm64 sideload versionCode 4007 (--build-number 2007; split-per-abi adds 2000), so the next sideload needs --build-number 2008 or higher. The Play .aab has no offset: next upload vc 6+, with the owner's OK.
