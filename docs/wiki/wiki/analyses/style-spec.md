---
title: Style rule (spec)
aliases: [style spec, STYLE-RULE spec]
type: analysis
created: 2026-12-14
updated: 2026-12-14
tags: [body-engine, style-rule, spec]
status: ready-for-agent
sources: [grill_style_rule_2026-12-14.md]
---

# Style rule: MakeHuman body to the method 1 look

## Problem Statement

The owner wants every lifter to look like the first 3D bodies: the ones made from the 2D front art (the **Method 1 look**: cubes, a big head with hair and visor, square shoulders, boxy limbs, fists, boots, flat 3-tone light, a dark outline). But that method needs one drawing for each body, and it cannot make a body for any height in 1 cm steps, which the app needs (D206). Each new fault in it also needed a new rule for one body.

A **MakeHuman body** can be made for any sex, height, muscle and fat, with correct anatomy, but it looks like a realistic person, not like the game's lifter. Two numbers-only tests showed that one scale table does not turn it into the method 1 look. An eye test (rounds R1 and R2, 4 bodies) showed that a chain of rules gets close: M00 and M40 are close, F00 lacks the female shape, and F44's fat legs and hips are too thin.

The rules exist only in test code. There is no rule document and there are no tests for them.

## Solution

One **Style rule** module. It takes sex, height, muscle and fat, builds the MakeHuman body, and changes it by one set of rules into a body with the method 1 look. The same rules apply to every body, with no fixes for one body. The output is the finished body: cubes with colour codes, and the skeleton (our 17 joints).

The rules copy the method 1 look, not its faults: the engine sets the balance, and the head does not grow with muscle. The rules are written in one rule document (`STYLE-RULE.md`, the counterpart of `SHAPE-RULE.md` for method 1). Each rule has a test on the finished body. The owner judges the look on a page that shows method 1 and the new bodies side by side.

## User Stories

1. As the owner, I want every lifter to have the method 1 look, so that the game keeps its drawn style.
2. As the owner, I want a lifter for any height from 150 to 200 cm, so that the user sees their real height.
3. As the owner, I want a lifter for every muscle level 0 to 4 and fat level 0 to 4, so that every user finds their body.
4. As the owner, I want the same rules for every body, so that a fault is fixed once, in the rule, and not body by body.
5. As the owner, I want the method 1 look without its faults, so that heavy bodies stand balanced and heads do not swell with muscle.
6. As the owner, I want style factors that change with muscle and fat together, so that a fat muscular body is both wide and strong.
7. As the owner, I want separate style factors for men and women, so that women keep a female shape (bust, waist, hips).
8. As the owner, I want fat bodies to get method 1's wide thighs and hips, so that F44 and M44 look like their method 1 versions.
9. As the owner, I want square cross-sections, so that sides are flat and the light falls in 3 clear tones.
10. As the owner, I want square shoulders, flat out to the shoulder joint, so that the lifter has method 1's boxy top.
11. As the owner, I want arms with method 1's width, depth and spread, so that the arms look strong and hang away from the body.
12. As the owner, I want straight legs with method 1's thigh-to-knee taper, so that no leg bulges above the knee.
13. As the owner, I want front and back depth by sex, fat and muscle, so that the side view shows chest, belly, buttock and bust.
14. As the owner, I want one big head for each sex, so that the game's big-head style stays.
15. As the owner, I want fat to widen the face and thicken the neck by the real amount, so that a fat lifter's head looks right.
16. As the owner, I want muscle to thicken only the neck, not the head, so that muscular lifters do not get swollen heads.
17. As the owner, I want the same head size at every height, so that the head stays the game's head.
18. As the owner, I want one cube size for every lifter, so that a taller lifter has more cubes and the pixel style stays the same.
19. As the owner, I want one base set of look parts for each sex (forearms, fists, boots), scaled by rule, so that every body gets method 1's hands and boots.
20. As the owner, I want shirt and shorts lengths tied to the joints, so that the clothes sit as in method 1 on every body.
21. As the owner, I want one default outfit first, so that the shape is right before more outfits come.
22. As the owner, I want abs, chest and knee lines from method 1's detail rules, by muscle level, so that muscle shows as in method 1.
23. As the owner, I want every cube to carry a colour code, not a colour, so that the app's palette gives skins (D204) and outfits (D203).
24. As the owner, I want the skeleton to keep our 17 joints, with positions from MakeHuman moved with the style rule, so that every joint sits inside the styled body.
25. As the owner, I want the lift engine to re-solve the lifts on the new skeletons, so that the lifts work on the new bodies.
26. As the owner, I want the rules made on method 1's 8 corner bodies, so that the rules come from the look I approved.
27. As the owner, I want M22 and F22 built with method 1 and used only as a check, so that I know the rules work between the corners.
28. As the owner, I want a page with method 1 and the new body side by side, front and side view, so that I judge the look by eye.
29. As the owner, I want PASS/FAIL marks and notes on that page that are never lost, so that my judgement stays.
30. As the owner, I want the page to show 3 heights (about 160, 175, 190 cm), so that I see that the rules work at every height.
31. As the owner, I want ANSUR II to act only as a limit, so that no body part becomes impossibly large.
32. As the owner, I want one rule document, so that anyone (a person, an agent, the app port) reads the rules in one place.
33. As an agent, I want one test for each rule on the finished body, so that a change that breaks a rule fails at once.
34. As an agent, I want the tests to check only the finished body, so that the steps inside can change without breaking tests.
35. As an agent, I want the module to run without Blender up to the finished body, so that the tests are fast; Blender only renders the pictures.
36. As the app (later), I want the rules in a form that can be ported to Dart, so that the phone builds the user's body (D206).
37. As the owner, I want hair styles added later in a separate step, so that this work stays small.

## Implementation Decisions

- **One module, one entry:** build a body from sex, height, muscle and fat. The output is the finished body: rigid parts made of cubes (trunk, upper arms, forearms, thighs, shins, head, fists, boots), each cube with a colour code, plus the skeleton in today's skeleton format (17 joints, the same names and parents), so the lift engine reads it unchanged.
- **The chain inside** (from the eye test, round R2): MakeHuman body, then style factors per region, then method 1 shape rules (square cross-sections, square shoulders, arm spread, straight legs, side depth), then cubes, then look parts, then colour codes. The order can change if the tests still pass.
- **Style factors:** for each region and for width and depth: made on method 1's 8 corner bodies (fat 0 or 4, muscle 0 or 4, each sex), interpolated between the corners by muscle and fat. Separate for each sex. Measured at the joints (ankle, knee, hip, belt, chest, shoulder, neck), not at height fractions. Factors from the numbers-only tests are the first values for the fat 0 corners.
- **Head:** one base head for each sex, the game's big head. Fat widens the face (cheeks, jowls, chin) and the neck by the real amount; muscle thickens only the neck. The same size at every height.
- **Balance:** not set by the style rule. The engine's standing rule sets it (centre of mass 3 degrees in front of the ankle).
- **Look parts:** one base set for each sex (head with hair and visor, forearms, fists, boots), from method 1's art. Forearms and fists are scaled by the style factors for muscle and fat; boots by foot length.
- **Cube size:** one real size for every lifter (method 1's size at 175 cm). A taller lifter has more cubes.
- **Joints:** positions from the MakeHuman body, then moved with the style rule together with the body around them.
- **Clothes:** one default outfit (shirt and shorts). Shirt hem and shorts hem are tied to joints, measured from method 1.
- **Detail lines:** method 1's detail rules (abs, chest, knees), by muscle level.
- **Colour codes:** every cube carries a code (group and palette column), as in today's lifter art; no colours.
- **ANSUR II:** a limit for each region against impossible sizes, not a target.
- **Rule document:** `STYLE-RULE.md` beside `SHAPE-RULE.md`. Each rule: what it does, why, its numbers, and its test.
- **Pictures:** rendered in Blender with method 1's camera, light and outline, only for the check page.

## Testing Decisions

- **One seam, agreed with the owner:** tests call only the module's entry (sex, height, muscle, fat) and check only the finished body. They never check factors or sections inside.
- **A good test** names one rule and checks it on the finished body, on several bodies, with a clear limit. Examples:
  - the 8 corner bodies match method 1's width and depth per region within a limit;
  - M22 and F22 (built with method 1, never used to make the rules) match within the same limit;
  - no leg section below the knee is wider than the knee; no bulge above it;
  - the widest trunk row is at the shoulders on muscle 3 and 4 men;
  - the head is the same size at 160, 175 and 190 cm for one sex; fat 4 has a wider face than fat 0; muscle 4 has the same head width as muscle 0;
  - every joint lies inside its body part;
  - a taller body has more cubes; the cube size is the same;
  - every part is one connected piece; every cube has a valid colour code;
  - every region stays inside the ANSUR II limit;
  - the shirt hem and shorts hem sit at the same place relative to the joints on every body.
- **Look test:** the side-by-side page with PASS/FAIL marks is the owner's test. A rule is done when its numbers test passes and the owner marks the look PASS.
- **Prior art:** method 1's pilot tests (joint checks, step tests, the crack test), the bodygen checks C1 to C12 with their report table, and the numbers-only style tests with their results files.

## Out of Scope

- Hair styles other than method 1's one hair (later, a separate step).
- The 3 other outfits (later, the same joint rule).
- Porting the module to Dart and running it on the phone (D206, later).
- The pixelizer (pixel art from the 3D body).
- Re-solving all lifts (it follows when the bodies are approved).
- Muscle exaggeration beyond method 1's look (the superhero versions were dropped).
- All 50 bodies at all heights: this spec builds the corners, M22, F22 and 3 heights; the rest follows from the same rules.

## Further Notes

- Decisions: D216 in `docs/decisions.md`, ADR 0002, `GLOSSARY.md`; the owner's answers are in `raw/grill_style_rule_2026-12-14.md`.
- Body codes: method 1 writes sex, fat, muscle (M04); MakeHuman and bodygen write sex, muscle, fat (the same body is M40). The module and the page must say which order they use.
- The eye test round R2 is the first version of the rules and the starting point for the module.

## Related

- [[style-rule]] — the concept
- [[grill-style-rule-2026-12-14]] — the owner's answers
- [[body-engine-inputs]] — the inputs
- [[style-tickets]] — the 14 tickets from this spec
