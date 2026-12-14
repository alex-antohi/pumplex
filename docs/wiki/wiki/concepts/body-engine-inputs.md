---
title: Body engine inputs
aliases: [body inputs, body code]
type: concept
created: 2026-12-13
updated: 2026-12-14
tags: [body-engine, inputs]
sources: [grill_2026-12-13.md]
---

# Body engine inputs

The engine makes one body on demand from five inputs. Body code = sex, muscle, fat (M04 = man, muscle 0, fat 4).

## Details

| Input | Values | Meaning |
|---|---|---|
| sex | M, F | |
| height | 1 to 5 | 150, 160, 170, 180, 190 cm, both sexes |
| muscle | 0 to 4 | untrained to strong natural lifter (FFMI M 17 to 25, F 14 to 20 in the [[spec]]) |
| fat | 0 to 4 | body fat M 10 to 35 %, F 18 to 45 % |
| exaggeration | natural to superhero | muscle only, every muscle step ([[muscle-exaggeration]]) |

- Height: head and feet keep their size; the rest scales, widths too, so the same steps give the same shape at every height.
- Proportions come from [[ansur-ii]].

## Related

- [[grill-2026-12-13]]: where the owner set these
- [[muscle-exaggeration]]: the fifth input
- [[ansur-ii]]: the data behind the steps
- [[spec]]: the model that uses them
- [[tickets]]: the build
- [[style-rule]]: changes the MakeHuman body made from these inputs into the method 1 look
- [[grill-style-rule-2026-12-14]]: the owner's style rule answers
- [[style-spec]]: the style rule spec that uses these inputs
