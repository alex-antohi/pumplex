# Lifter style: what to borrow from cosy farm-game pixel characters

Date: 9 Dec 2026. Principles only. General style traits, nothing copied: no sprites, no characters, no colours taken from any game.
The look stays PUMPLEX: same palette codes (red = group, green = shade column), same front art, same muscle proportions.
How the owner gets to see it (live, turning 360, step by step): `MOCKUP-BRIEF.md`.

## The principles

1. **Head first.** The head is the clearest shape of the figure. Ours stays 30 x 31 px; not bigger, but cleaner: one round skull, one face plane, big simple features.
2. **Round, never square.** Every corner loses 2 to 4 px in steps (for example 7, 4, 2, 1 px in). No straight edge longer than about 10 px. Crown, jaw, shoulders, arm ends are caps, not bricks.
3. **Selective, coloured outline.** Ink (0:0) only on the shadow rim: bottom, back, under the chin, under the arm. On the lit rim (top and the face side) the edge is the darkest column of the part's own group (skin 1:0, hair 2:0, dark violet 0:5 for group-0 cloth). Lines inside the figure are never ink.
4. **Short ramps in clear bands.** 3 or 4 tones per material, each band at least 2 px wide, band edges curved along the form. No dither, no 1 px stripes, no flat fill wider than about 8 px.
5. **One simple light.** From the top and the front. Top planes lightest (crown, shoulders, chest top), undersides darkest, one band darker toward the back. The face is never in the darkest band.
6. **Hair is one mass with volume.** It sits 1 to 2 px outside the skull and overhangs the forehead by 1 px. Clumps of 2 x 2 px or more, a light band across the crown, a dark lower edge, no single-pixel strands. From behind the head is almost all hair.
7. **Face = few pixels, big meaning.** Eyes (or the visor) are the anchor: about 2 px wide, 2 to 3 px high, dark with one light pixel. The nose is a 1 to 2 px bump or a shade step. The mouth is 2 to 3 px. In profile: one eye near the front edge, one nose bump, a flat chin, the ear as a small C just behind the middle.
8. **Each view is its own drawing.** The side is not the front squeezed, the back is not the front without a face. The same rows carry the same things in every view (hair line, visor, chin, shoulder line), so nothing jumps when he turns.
9. **Detail only where it reads at real size.** Muscle lines are shade steps, not lines. One accent per part (visor glint, cheek light, shoulder light).
10. **Parts overlap softly.** Where an arm lies over the torso, the edge is a darker tone of the part behind, not an ink line. Ink between parts only where the background shows.

## Per view (head)

- **Front**: today's art, unchanged.
- **3/4**: not drawn; the live model mixes front and side. So the side's front edge must carry the same rows and tones as the front's edge.
- **Side**: round skull, face plane on the front edge, nose and visor stick out 1 px, jaw slopes back to a thinner neck, hair mass over the top and down to the nape.
- **Back**: hair mass, crown light, nape tapering in, ears as 2 px bumps, strap and clasp, neck in shade.

## Body (so the boxes stop looking like planks)

- **Torso side**: chest forward at the top, a slight hollow at the waist, a curved back, a round shoulder cap. **Back**: shoulder blades and spine as shade steps.
- **Arm side**: a tapered capsule: round shoulder cap, widest at the biceps, narrower at the elbow, its own shade bands.
- **Legs, shoes**: thigh and calf as capsules; the shoe from the side is a shoe (low toe cap, higher ankle), not a block.

## Renderer: what works today, what needs a small change

- Works today: drawn side / back / top pictures for the head, with empty texels (round profile at exactly 90 and 270 degrees).
- Small changes, each named in the step of `MOCKUP-BRIEF.md` that needs it: coloured edge mark (R1), no generated hair side over a drawn head (R2), carving the box by its side and top picture so it is round at every angle (R3), drawn faces for any part, not only the head (R4).
