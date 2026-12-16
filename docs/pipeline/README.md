# The train pipeline

Set up 16 Dec 2026 with the owner's OK, from a Fable advisor review.

Three trains run at the same time: train N is tested on the phone, train N+1
is reviewed, and train N+2 is built.

## Words

- **Train:** 1 to 3 tickets that go through the stages together. Branch
  `train/<letter>`, or for an effort with an integration branch (for example
  `swipe-log`), a range of commits on that branch.
- **RC (release candidate):** one phone build of a train, tag `rc-<train>-<build>`.

## Stages

1. **Implement** (at most 2 sessions). One session per ticket, own worktree, cut
   from the newest train tip (the orchestrator fetches the base branch first).
   Done when touched tests and `flutter analyze lib test` pass, the branch is
   pushed, and `docs/pipeline/reports/<ticket>.md` exists (see
   [report-template.md](report-template.md)). Sessions do NOT edit
   `docs/decisions.md` or `docs/product-rules.md`: they write their decision rows
   in the report. Sessions never run adb.
2. **Review.** A Sonnet reviewer runs `/code-review` (low or medium; high only for
   auth, payments, migrations, or a diff above 400 lines) on the train's diff.
   The implement session fixes the findings. The orchestrator merges the train,
   adds the decision rows to `docs/decisions.md` and `docs/product-rules.md`, and
   runs the full `flutter test` once.
3. **Test.** The orchestrator only: `powershell -File tools/phone/rc.ps1 -Train <X>`
   builds, installs on the OPPO, tags, and takes a shot; then the adb checks from
   the reports. Then the owner tries it: "RC <X> is on the OPPO, try ...".
4. **Promote.** On the owner's verdict:
   - **OK:** merge into `main` (or the integration branch), free the phone with
     `rc.ps1 -Train <X> -Release`, archive the sessions and worktrees.
   - **Blocker, small fix:** the same session fixes it; build RC <X>.1.
   - **Blocker, large fix or design change:** revert that ticket's merge from the
     train, promote the rest; the ticket goes back to the queue.
   - **Follow-up:** a new ticket for a later train.
   After a change to train N, merge train N into train N+1 (never rebase).

## Limits

- At most 2 implement sessions at a time.
- Stop new implement work when 2 trains wait for the owner's phone check.
- Not in a train: migrations and data-model changes (alone, heavy review), UI
  whose feel is still open (prototype first), days without the phone.
- The phone holds one RC until the verdict (`pumplex-phone.lock` next to the
  repo). The build-number counter is `pumplex-build-number.txt` next to the repo.

## Status

[STATUS.md](STATUS.md): only the orchestrator writes it.
