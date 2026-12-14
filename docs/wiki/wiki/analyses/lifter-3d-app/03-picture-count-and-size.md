---
title: How many lifter pictures, and how many MB
type: wayfinder:research
status: closed
claimed:
blocked_by: []
---

## Question

If every picture is made in Blender and shipped in the app, how many pictures and how many MB is that, for 8, 16 and 32 angle steps? Count from the repo: bodies (D205 grid steps: fat x muscle x sex x heights), exercises with lift moves in the app's exercise list, frames per rep (use a range, e.g. 12 to 24), plus head layers. Estimate the size of one index-colour cell (about 142 px tall, PNG or packed atlas, how well it compresses). Compare with the live 3D route: mesh, MakeHuman targets or baked bodies, animations, head layers. Also the middle way: the phone makes the pictures once for the chosen body and keeps them. And the server way: download size per body, and the monthly cost of hosting the pictures (static file hosting, e.g. a CDN or app-store asset packs such as Play Asset Delivery) for a small user count.

## Resolution

- Full shipping is 28 MB (10 built moves, 8 angles, 12 frames, 1 height) up to 16 GB (144 moves, 32 angles, 24 frames, 5 heights); a cell is about 0.6 KB packed. Head layers cost only 1 to 2 MB.
- Server download is 8 to 65 MB per user body at about $0 a month on R2 or Play Asset Delivery (1k to 10k users); Play allows only 100 packs. Live 3D is about 12 to 65 MB in the app; phone-made cells add 0.6 to 65 MB stored.
- Findings: [research-03-picture-count-and-size.md](research-03-picture-count-and-size.md)
