# Lifter bodies are MakeHuman bodies with the method 1 look

Every lifter body starts as a MakeHuman body (correct anatomy for any sex, height, muscle and fat). The style rule then changes it into the method 1 look: the cubes, the big head and the boxy shape of the bodies first made from the 2D front art. The owner decided this on 2026-12-14, after a side-by-side eye test (`docs/moodboard/lifter-3d/style_test/eye/eye.html`). The app needs a body for any height in 1 cm steps, and only a parametric body can give that. The look must stay the drawn one.

The style rule copies the look of method 1, not its faults. The engine sets the balance, and the head does not grow with muscle. The rules are made on method 1's 8 corner bodies and checked on M22 and F22 built by method 1. They go in one rule document (`STYLE-RULE.md`) with one test for each rule.

## Considered Options

- **The front-art method alone (method 1, the shape rule).** It gives the look exactly, but needs a drawing for each body and cannot make 51 heights. Each new fault needed a new rule. It was decided on 2026-12-14 morning (old ADR 0001, D215) and replaced the same day. It is still the source of the look and the reference for the checks.
- **Real proportions from ANSUR II (my generator, bodygen slices, MakeHuman fitted to ANSUR).** These gave real bodies, not the game's look. ANSUR II stays only as a limit against impossible sizes.
- **One style table for all bodies.** The style-factor tests (`style_test/RESULT.md`, `RESULT_joints.md`) showed that the factors change with muscle. So the factors depend on sex, muscle and fat.
