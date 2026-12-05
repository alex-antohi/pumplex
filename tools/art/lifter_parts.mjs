/* PUMPLEX lifter parts: the DATA of the generated bodies (hand editable, self-contained).
 *
 * Read by tools/art/lifter_bodies.mjs, which makes all 50 lifter bodies (5 fat x 5 muscle x 2 sexes) by rules from the
 * 8 anchor bodies listed in ANCHORS. Copied from docs/moodboard/body-comp/drawn/sprites.mjs and draft.mjs, with the two
 * later changes: F00 torso steps [[32,38],[48,40],[64,38]] and shorts steps [[68,38],[70,36],[73,34]]; F44 arm set L.
 *
 * Letters: . empty, # ink, 0-4 skin (0 darkest .. 4 lightest), 5-9 = skin 0-4 as a drawn detail (groove, crease, thumb,
 * knuckles; they count as content when a part is resized), shirt x w u m h, shorts t p j i f, shoe q l g e c, sole A y o.
 * ARMS / LEGS: the left side only (the right side is the same grid mirrored, light kept on the left). rows start at
 * cell row y0; the x of a part = armX / legX + dx (the generator computes armX and legX).
 * ANCHORS: torso and shorts are steps [fromRow, left edge x] (torso rows 32-67, shorts rows 68-83; right edge = 103 - x),
 * details are ['line' | 'lite', [[x, row], ...]] on the left half (a darker / a lighter pixel on whatever band is there);
 * cover = how many px the upper arm's inner edge covers the torso edge at row 40 (a measure only); armX = the arm's x in the anchor
 * (the generator blends the 4 anchors' armX).
 * Every detail has a tag and is drawn only when the body's level reaches it (DETAIL_LEVEL): pec (muscle >= 2: pec line, its light
 * rows, breastbone), abs (muscle >= 3: line down the abs, ab rows), absEdge (muscle >= 4), fold (fat >= 2: soft chest fold, male navel),
 * belly (fat >= 3: belly line and its light row), always (the female bust / cleavage / navel lines, every female body).
 */
export const PIVOT_ROWS = {"upper":39,"fore":59,"hand":76,"thigh":85,"shin":95,"shoe":107};

/* letter -> palette column (row 0 of palette.png); 0-4 and 5-9 are skin tones (group 1) */
export const COL = { '#': 0, x: 24, w: 23, u: 21, m: 13, h: 8, t: 20, p: 16, j: 10, i: 9, f: 6, q: 17, l: 12, g: 7, e: 5, c: 3, A: 26, y: 25, o: 15 };

/* shading letters of the two cloth grids, used by the generator (darker line / lighter line) */
export const LINE = { x: 'u', w: 'm', u: 'm', m: 'h', h: 'h', t: 'j', p: 'j', j: 'i', i: 'f', f: 'f' };
export const LITE = { w: 'x', u: 'w', m: 'u', h: 'm', x: 'x' };

export const ARMS = {
  S: {
    upper: { dx: 0, y0: 33, rows: `
..#######
.#4443210
#44332210
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#43322110
#32226560
.#4322110
.#4322110
.#4322110
.#4322110
.#4322110` },
    fore: { dx: 1, y0: 59, rows: `
#3222110
#4322110
#4322110
#4322110
#4322110
#4322110
#4322110
#4322110
#3322110
#3322110
#3322110
#3322110
.#322110
.#322110
.#322110
.#322110
.#322110
.#322110` },
    hand: { dx: 0, y0: 75, rows: `
..#32210.
.#4332100
#44322100
#43326880
#43226980
#33226870
#32226760
#32626110
#33222110
.#322110.
..#####..` },
  },
  SOFT: {
    upper: { dx: 0, y0: 33, rows: `
...##########
..#4444433210
.#44443332210
.#44333322210
#443333222110
#443333222110
#443333222110
#443333222110
#433332222110
#433332222110
#433332222110
#433332222110
#433332222110
#433332222110
#433332222110
#433332222110
#433332222110
#433332222110
#333222222110
#333222222110
#333222222110
#333222222110
#332222221110
#322222211110
.#32222221110
.#32222256610
.#3222222210.
.#3222222210.
.#3222222210.` },
    fore: { dx: 0, y0: 59, rows: `
.#3222222110
#43332222110
#43332222110
#43332222110
#43332222110
#43332222110
#43332222110
#43332222110
#33322222110
#33322222110
#33322222110
#33322222110
.#3322221110
.#3322221110
.#3322221110
.#3222221110
.#3222221110
.#3222221110` },
    hand: { dx: 1, y0: 75, rows: `
#322222110.
#4332221100
#4433221100
#4332226880
#4322226980
#3322226870
#3222226760
#3262262110
#3322222110
.#32222110.
..#######..` },
  },
  L: {
    upper: { dx: 0, y0: 33, rows: `
....############
..##444444333221
.#44444333322210
.#44333332222110
#443333222222110
#433322222222110
#433322222222110
#433322222222110
#433322222222110
#433322222222110
#433222222221110
#332222222211110
#326662222222110
.#26666222222110
.#43322222222110
.#43332222222110
.#43333222222110
.#43333222222110
.#43333222222110
.#43333222222110
.#43332222221110
.#33322222211110
.#33222222111110
.#32222211111100
.#32222226556610
.#3222222222210.
..#322222222210.
..#322222222210.
..#322222222210.` },
    fore: { dx: 1, y0: 59, rows: `
.#322222222110
.#433222222110
#4433222222110
#4433322222110
#4333222221110
#4333222221110
#4333222221110
#3332222211110
.#332222221110
.#432222221110
.#432222221110
..#43222221110
..#43222221110
..#4322222110.
..#4322222110.
..#4322222110.
..#3222222110.
..#3222222110.` },
    hand: { dx: 1, y0: 75, rows: `
..#322222110.
.#43322221100
#443332221100
#433322226880
#433222226980
#332222226870
#332222226760
#326226226110
#332222221110
.#3222221110.
..#########..` },
  },
  XL: {
    upper: { dx: 0, y0: 33, rows: `
.....###############
...##444444433332210
..#44444433333222110
.#444433333322222110
#4443333332222222110
#4433332222222222110
#4433332222222222110
#4433332222222222110
#4433332222222222110
#4333222222222221110
#3332222222222211110
#3322222222221111110
#3266662222222221110
#2666666222222221110
.#326622222222211110
.#443322222222221110
.#443333222222221110
.#443333222222221110
.#443333222222221110
.#443333222222221110
.#433332222222211110
.#333222222222111110
.#332222222111111100
.#322222222226556610
.#322222222222111110
..#322222222222210..
..#322222222222210..
..#322222222222210..
..#322222222222210..` },
    fore: { dx: 1, y0: 59, rows: `
.#322222222222110
.#443322222222110
#4443332222222110
#4433332222221110
#4433332222221110
#4433332222221110
#3333222222211110
#3333222222211110
.#333222222211110
.#433222222211110
.#433222222211110
..#43322222211110
..#43322222211110
..#4332222221110.
..#4332222221110.
..#4332222221110.
..#3322222221110.
..#3322222221110.` },
    hand: { dx: 2, y0: 75, rows: `
.#332222221110.
#44332222211100
#44433222221100
#43332222268880
#43322222269980
#33222222268870
#33222222267760
#32622622621110
#33222222221110
.#322222221110.
..###########..` },
  },
};

export const LEGS = {
  L16: {
    thigh: { dx: 0, y0: 84, rows: `
#144443333222110
#133332222111100
#133332222111100
#133332222111100
#133332222111100
#133332222111100
#133322222111100
#133322222111100
#012222221111100
#003333222111000
#013332222111000
#013332222111000` },
    shin: { dx: 1, y0: 95, rows: `
.#3332222111100
#13333222111110
#13333222111110
#13333222111110
#13333222111110
#13333222111110
#13332222111110
#13332222111110
.#3322221111110
.#3322221111110
.#3322221111110
.#1222221111000` },
    shoe: { dx: -3, y0: 107, rows: `
....#cccccccccccccc
...#eqqllllllggeeee
...#cllggggggeeeecc
...#cllggggggeeeecc
...#clglglgegegeecc
...#cllggggggeeeecc
...#cllggggggeeeecc
...#cllggggggeeeecc
..#ccllggggggeeeecc
..#ccllggggggeeeecc
.#ccllgggggggeeeecc
.#ccllggggggggeeecc
#ccllgggggggggeeecc
#cAAAAyyyyyyyoooooc
#cccAAAyyyyyyyooooc
#cccccccccccccccccc
#cccccccccccccccccc
.#ccccccccccccccccc
..#################` },
  },
  L22: {
    thigh: { dx: 0, y0: 84, rows: `
#144444433333322222110
#133333222222221111100
#133333322222222111100
#133333322222222111100
#133333222222221111100
#133332222222221111100
#133322222222221111100
#122222222222221111100
#012222222222211111000
#003333222222211111000
#013333222222111111000
#013333222222111111000` },
    shin: { dx: 1, y0: 95, rows: `
.#3333222222211111100
#13333322222211111100
#14333322222211111110
#14333322222211111110
#14333322222211111110
#14333322222211111110
#13332222222111111110
.#3322222221111111110
.#3322222221111111110
.#3322222221111111110
.#3322222221111111110
.#1222222211111111000` },
    shoe: { dx: -3, y0: 107, rows: `
....#cccccccccccccccccccc
...#eqqqllllllllgggggeeee
...#cllllggggggggeeeeeecc
...#cllllggggggggeeeeeecc
...#clglglglegegegeeeeecc
...#cllllggggggggeeeeeecc
...#cllllggggggggeeeeeecc
...#cllllggggggggeeeeeecc
..#ccllllggggggggeeeeeecc
..#ccllllggggggggeeeeeecc
.#ccllllgggggggggeeeeeecc
.#ccllllggggggggggeeeeecc
#ccllllggggggggggeeeeeecc
#cAAAAAyyyyyyyyyyoooooooc
#cccAAAAyyyyyyyyyoooooooc
#cccccccccccccccccccccccc
#cccccccccccccccccccccccc
.#ccccccccccccccccccccccc
..#######################` },
  },
  L28: {
    thigh: { dx: 0, y0: 84, rows: `
#144444444333333332222221110
#133333322222222221111111000
#133333322222222221111111000
#133333322222222221111111000
#133333322222222221111111000
#133333222222222211111111000
#133333222222222211111111000
#133332222222222111111110000
#012222222222222111111111000
#003333332222222211111100000
#013333322222222111111110000
#013333322222222111111110000` },
    shin: { dx: 1, y0: 95, rows: `
.#3333322222222111111111000
#13333332222222211111111100
#14333332222222211111111100
#14333332222222211111111100
#14333332222222211111111100
#13333332222222211111111100
#13333332222222211111111100
.#3333222222221111111111100
.#3333222222221111111111100
.#3333222222221111111111100
.#3333222222221111111111100
.#1222222221111111111110000` },
    shoe: { dx: -3, y0: 107, rows: `
....#cccccccccccccccccccccccccc
...#eqqqqllllllllllggggggggeeee
...#cllllllggggggggggeeeeeeeecc
...#cllllllggggggggggeeeeeeeecc
...#clglglglglegegegegeeeeeeecc
...#cllllllggggggggggeeeeeeeecc
...#cllllllggggggggggeeeeeeeecc
...#cllllllggggggggggeeeeeeeecc
..#ccllllllggggggggggeeeeeeeecc
..#ccllllllggggggggggeeeeeeeecc
.#ccllllllgggggggggggeeeeeeeecc
.#ccllllllggggggggggggeeeeeeecc
#ccllllllgggggggggggggeeeeeeecc
#cAAAAAAAyyyyyyyyyyyooooooooooc
#cccAAAAAAyyyyyyyyyyyoooooooooc
#cccccccccccccccccccccccccccccc
#cccccccccccccccccccccccccccccc
.#ccccccccccccccccccccccccccccc
..#############################` },
  },
  L34: {
    thigh: { dx: 0, y0: 84, rows: `
#144444444433333333332222222111100
#133333332222222222222111111111000
#133333332222222222222111111111000
#133333332222222222222111111111000
#133333322222222222222111111111000
#133333322222222222222111111111000
#133333322222222222222111111111000
#133332222222222222222111111111000
#012222222222222222211111111110000
#003333333322222222221111111100000
#013333333222222222211111111110000
#013333333222222222211111111110000` },
    shin: { dx: 1, y0: 95, rows: `
.#3333333222222222211111111100000
#13333333322222222221111111111000
#14333333322222222221111111111100
#14333333322222222221111111111100
#14333333322222222221111111111100
#14333333322222222221111111111100
#13333333222222222211111111111100
.#3333332222222222111111111111100
.#3333332222222222111111111111100
.#3333332222222222111111111111100
.#3333332222222222111111111111100
.#1222222222211111111111111000000` },
    shoe: { dx: -3, y0: 107, rows: `
....#cccccccccccccccccccccccccccccccc
...#eqqqqqlllllllllllgggggggggeeeeeee
...#clllllllggggggggggggeeeeeeeeeeecc
...#clllllllggggggggggggeeeeeeeeeeecc
...#clglglglglgegegegegegeeeeeeeeeecc
...#clllllllggggggggggggeeeeeeeeeeecc
...#clllllllggggggggggggeeeeeeeeeeecc
...#clllllllggggggggggggeeeeeeeeeeecc
..#cclllllllggggggggggggeeeeeeeeeeecc
..#cclllllllggggggggggggeeeeeeeeeeecc
.#cclllllllgggggggggggggeeeeeeeeeeecc
.#cclllllllggggggggggggggeeeeeeeeeecc
#cclllllllgggggggggggggggeeeeeeeeeecc
#cAAAAAAAAAyyyyyyyyyyyyyooooooooooooc
#cccAAAAAAAAyyyyyyyyyyyyyoooooooooooc
#cccccccccccccccccccccccccccccccccccc
#cccccccccccccccccccccccccccccccccccc
.#ccccccccccccccccccccccccccccccccccc
..###################################` },
  },
};

export const DETAIL_LEVEL = { pec: ['m', 2], abs: ['m', 3], absEdge: ['m', 4], fold: ['f', 2], belly: ['f', 3], always: ['f', 0] };

export const ANCHORS = {
  M00: { armX: 28, sex: 'M', fat: 0, muscle: 0, arm: 'S', leg: 'L16', cover: 1,
    torso: [[32, 36], [51, 37]], shorts: [[68, 37], [71, 36], [73, 35]],
    details: [] },
  M04: { armX: 7, sex: 'M', fat: 0, muscle: 4, arm: 'XL', leg: 'L22', cover: 1,
    torso: [[32, 26], [46, 29], [48, 30], [51, 31], [54, 32], [57, 33]],
    shorts: [[68, 33], [70, 32], [72, 31], [73, 30], [74, 29]],
    details: [
      ['line', [[29, 41], [31, 43], [32, 44], [49, 44]], 'pec'],
      ['lite', [[31, 42], [48, 42]], 'pec'], ['lite', [[32, 43], [48, 43]], 'pec'],
      ['line', [[51, 37], [51, 43]], 'pec'],                // breastbone
      ['line', [[51, 46], [51, 59]], 'abs'],                // the line down the abs
      ['line', [[44, 48], [49, 48]], 'abs'], ['line', [[44, 52], [49, 52]], 'abs'], ['line', [[45, 56], [49, 56]], 'abs'],
      ['line', [[38, 47], [40, 51], [41, 55], [42, 58]], 'absEdge'],  // outer edge of the abs
      ['line', [[51, 61], [51, 61]], 'abs'],
    ] },
  M40: { armX: 13, sex: 'M', fat: 4, muscle: 0, arm: 'SOFT', leg: 'L28', cover: 1,
    torso: [[32, 25], [46, 23], [48, 22], [64, 23], [66, 24]], shorts: [[68, 24], [70, 23]],
    details: [
      ['line', [[30, 44], [32, 45], [46, 45]], 'fold'],     // soft chest fold
      ['line', [[25, 54], [28, 58], [32, 61], [38, 63], [49, 63]], 'belly'],  // belly
      ['lite', [[27, 55], [29, 58]], 'belly'],
      ['line', [[50, 57], [51, 57]], 'fold'], ['line', [[51, 58], [51, 58]], 'fold'],   // navel
    ] },
  M44: { armX: 2, sex: 'M', fat: 4, muscle: 4, arm: 'XL', leg: 'L34', cover: 1,
    torso: [[32, 21], [52, 20]], shorts: [[68, 20], [72, 19], [74, 18], [76, 17]],
    details: [
      ['line', [[24, 41], [26, 43], [27, 44], [49, 44]], 'pec'],
      ['lite', [[26, 42], [48, 42]], 'pec'], ['lite', [[27, 43], [48, 43]], 'pec'],
      ['line', [[51, 37], [51, 43]], 'pec'],
      ['line', [[24, 55], [27, 59], [31, 62], [38, 64], [49, 64]], 'belly'],
      ['line', [[51, 58], [51, 59]], 'fold'],
    ] },
  F00: { armX: 29, sex: 'F', fat: 0, muscle: 0, arm: 'S', leg: 'L16', cover: 0,
    torso: [[32, 38], [48, 40], [64, 38]], shorts: [[68, 38], [70, 36], [73, 34]],
    details: [['line', [[40, 42], [42, 44], [47, 44], [49, 43]], 'always'], ['line', [[51, 39], [51, 41]], 'always'], ['line', [[51, 60], [51, 60]], 'always']] },
  F04: { armX: 16, sex: 'F', fat: 0, muscle: 4, arm: 'L', leg: 'L22', cover: 1,
    torso: [[32, 31], [45, 34], [47, 35], [50, 36], [61, 35], [64, 34]],
    shorts: [[68, 34], [69, 33], [70, 31], [71, 30], [72, 29], [73, 28], [74, 27], [75, 26]],
    details: [
      ['line', [[33, 41], [35, 43], [37, 44], [46, 44], [49, 43]], 'always'],   // bust line
      ['lite', [[36, 42], [47, 42]], 'always'],
      ['line', [[51, 38], [51, 42]], 'always'],             // cleavage
      ['line', [[51, 47], [51, 58]], 'abs'],
      ['line', [[45, 50], [49, 50]], 'abs'], ['line', [[45, 54], [49, 54]], 'abs'],
      ['line', [[51, 60], [51, 60]], 'always'],             // navel
    ] },
  F40: { armX: 18, sex: 'F', fat: 4, muscle: 0, arm: 'SOFT', leg: 'L28', cover: 1,
    torso: [[32, 30], [48, 27], [50, 26], [66, 27]], shorts: [[68, 27], [70, 25], [72, 24], [74, 23]],
    details: [
      ['line', [[32, 42], [34, 45], [37, 46], [46, 46], [49, 45]], 'always'],
      ['lite', [[35, 44], [46, 44]], 'always'],
      ['line', [[51, 38], [51, 41]], 'always'],
      ['line', [[29, 54], [31, 58], [35, 61], [41, 63], [49, 63]], 'belly'],
      ['line', [[51, 58], [51, 59]], 'always'],
    ] },
  F44: { armX: 10, sex: 'F', fat: 4, muscle: 4, arm: 'L', leg: 'L34', cover: 1,
    torso: [[32, 25], [58, 24]], shorts: [[68, 24], [70, 22], [72, 20], [74, 18], [76, 17]],
    details: [
      ['line', [[28, 41], [30, 44], [34, 46], [46, 46], [49, 45]], 'always'],
      ['lite', [[31, 43], [46, 43]], 'always'], ['lite', [[33, 44], [46, 44]], 'always'],
      ['line', [[51, 38], [51, 42]], 'always'],
      ['line', [[28, 55], [31, 59], [36, 62], [42, 63], [49, 63]], 'belly'],
      ['line', [[51, 58], [51, 59]], 'always'],
    ] },
};
