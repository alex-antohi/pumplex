# 02: Open a link and read the version

**What to build:** the app can open a web page in the browser, open the email app with an address, and read its own version name (D596). No new packages: the existing `pumplex/files` Kotlin channel gets `openLink` (starts the intent, catches no-app, returns true or false) and `appVersion`. The Dart side sits beside `openTextFile`. Tests get a fake for both.

**Blocked by:** None (can start immediately). Cross-map order: start after day-rail and swipe-log merge into main.

**Status:** ready-for-agent

- [ ] `openLink` opens an `https` URL in the browser and a `mailto` address in the email app, and returns false when no app can open it. No `<queries>` in the manifest is needed.
- [ ] `appVersion` returns the version name from the build.
- [ ] The channel's busy guard (one file pick at a time) does not block a link or the version.
- [ ] The policy URL and the contact email are build-time constants in one place. Placeholders until Mno gives the real values (open input).
- [ ] The flow test support has a fake opener (success and no-app) and a fake version.
- [ ] Only the touched test files and `flutter analyze lib test` pass.
- [ ] No phone check here: ticket 05 checks the links on the phone (option A).

Brief notes: no new text, no UI in this ticket.
