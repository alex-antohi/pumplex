/* PUMPLEX drawn bodies: the parts as pixel grids (mockup, docs/moodboard/body-comp/DRAWN.md).
 * Written once by draft.mjs; edit the grids here by hand.
 * Letters: . empty, # ink, 0-4 skin (0 darkest), shirt x w u m h, shorts t p j i f, shoe q l g e c, sole A y o.
 * Left side only: the right arm and leg are the same grids, mirrored in shape with the light kept on the left.
 * Rows are cell rows from y0; x of a limb part = the body's armX / legX + dx. Torso and shorts: x is the left edge.
 * Pivots (cell px): shoulder = upper middle, row 39; elbow = forearm middle, row 59; wrist = hand middle, row 76;
 * hip = thigh middle, row 85; knee = shin middle, row 95; ankle = shoe over the shin, row 107.
 */
export const PIVOT_ROWS = { upper: 39, fore: 59, hand: 76, thigh: 85, shin: 95, shoe: 107 };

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

export const BODIES = {
  M00: { cell: [0,0], sex: 'M', fat: 0, muscle: 0, arm: 'S', armX: 28, leg: 'L16', legX: 36,
    torso: { x: 36, y0: 32, rows: `
..############################..
.hhhhhhhhhhhhhhhhhhhhhhhhhhhhhh.
uxxxxxxwwwwwwwwwwwwwwwuuuuuuuuum
uxxxxxxwwwwwwwwwwwwwwwuuuuuuuuum
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuuuummmmmmmmh.
.huuuuuummmmmmmmmmmmmmhhhhhhhhh.` },
    shorts: { x: 35, y0: 68, rows: `
..jttttttpppppppppppppjjjjjjjjji..
..ippppppjjjjjjjjjjjjjiiiiiiiiif..
..ippppppjjjjjjjijjjjjiiiiiiiiif..
.ippppppjjjjjjjjijjjjjiiiiiiiiiif.
.ippppppjjjjjjjjijjjjjiiiiiiiiiif.
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjffjjjjjiiiiiiiiiif
ipppppppjjjjjjjjffjjjjjiiiiiiiiiif
fjjjjjjjiiiiiiiffffiiiifffffffffff` },
  },
  M04: { cell: [0,4], sex: 'M', fat: 0, muscle: 4, arm: 'XL', armX: 7, leg: 'L22', legX: 30,
    torso: { x: 26, y0: 32, rows: `
..################################################..
.hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh.
uxxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuuuuum
uxxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuuuuum
mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuummuuuuuuuuummmmmmmmmmmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuummuuuuuuuuummmmmmmmmmmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuummuuuuuuuuummmmmmmmmmmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuummuuuuuuuuummmmmmmmmmmmmmmh
mwwmwwwwwwwuuuuuuuuuuuuuummuuuuuuuuummmmmmmmmmmmhmmh
mwwwmxxxxxxwwwwwwwwwwwxuummuuxwwwwwwuuuuuuuuuuuhmmmh
mwwwwhxxxxxwwwwwwwwwwwxuuhhuuxwwwwwwuuuuuuuuuuhmmmmh
mwwwwwhmmmmmmmmmmmmmmmmhuuuuhmmmmmmmhhhhhhhhhhmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh
...mwwwwwwwwwuuuuuuuuuuuummuuuuuuuummmmmmmmmmmmmh...
...mwwwwwwwwmuuuuuuuuuuuummuuuuuuuummmmhmmmmmmmmh...
....mwwwwwwwwmuuuummmmmhummuhmmmmmummmhmmmmmmmmh....
....mwwwwwwwwmuuuuuuuuuuummuuuuuuuummmhmmmmmmmmh....
....mwwwwwwwwwmuuuuuuuuuummuuuuuuuummhmmmmmmmmmh....
.....mwwwwwwwwhuuuuuuuuuummuuuuuuummmhmmmmmmmmh.....
.....mwwwwwwwwmuuummmmmhummuhmmmmmmmmhmmmmmmmmh.....
.....mwwwwwwwwumuuuuuuuuummuuuuuuummhmmmmmmmmmh.....
......mwwwwwwwwmuuuuuuuuummuuuuuuummhmmmmmmmmh......
......mwwwwwwwwhuuuuuuuuummuuuuuuummhmmmmmmmmh......
......mwwwwwwwwmuuummmmhummuhmmmmummhmmmmmmmmh......
.......mwwwwwwwwmuuuuuuuummuuuuuummhmmmmmmmmh.......
.......mwwwwwwwwhuuuuuuuummuuuuuummhmmmmmmmmh.......
.......mwwwwwwwwuuuuuuuuuhhuuuuuummmmmmmmmmmh.......
.......mwwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmmh.......
.......mwwwwwwwwuuuuuuuuuhhuuuuuummmmmmmmmmmh.......
.......mwwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmmh.......
.......mwwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmmh.......
.......mwwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmmh.......
.......mwwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmmh.......
.......mwwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmmh.......
.......huuuuuuuummmmmmmmmmmmmmmmmhhhhhhhhhhhh.......` },
    shorts: { x: 29, y0: 68, rows: `
....jttttttttpppppppppppppppppjjjjjjjjjjji....
....ippppppppjjjjjjjjjjjjjjjjjiiiiiiiiiiif....
...ippppppppjjjjjjjjjjijjjjjjjiiiiiiiiiiiif...
...ippppppppjjjjjjjjjjijjjjjjjiiiiiiiiiiiif...
..ippppppppjjjjjjjjjjjijjjjjjjiiiiiiiiiiiiif..
.ipppppppppjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiif.
ipppppppppjjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiiif
ipppppppppjjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiiif
ipppppppppjjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiiif
ipppppppppjjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiiif
ipppppppppjjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiiif
ipppppppppjjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiiif
ipppppppppjjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiiif
ipppppppppjjjjjjjjjjjjffjjjjjjjiiiiiiiiiiiiiif
ipppppppppjjjjjjjjjjjjffjjjjjjjiiiiiiiiiiiiiif
fjjjjjjjjjiiiiiiiiiiiffffiiiiiifffffffffffffff` },
  },
  M40: { cell: [4,0], sex: 'M', fat: 4, muscle: 0, arm: 'SOFT', armX: 13, leg: 'L28', legX: 24,
    torso: { x: 22, y0: 32, rows: `
.....##################################################.....
....hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh....
...uxxxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuuuuum...
...uxxxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuuuuum...
...mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh...
...mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh...
...mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh...
...mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh...
...mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh...
...mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh...
...mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh...
...mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh...
...mwwwwmwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmhmmmmh...
...mwwwwwmhmmmmmmmmmmmmmhuuuuuuuuuuhmmmmmhhhhhhhhhhmmmmmh...
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmh.
mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh
mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh
mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh
mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh
mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh
mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh
mwwmwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmhmmh
mwwwmxwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmuhmmmh
mwwwwmxwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmuhmmmmh
mwwwwmxwwwwwwuuuuuuuuuuuuuuumhhmuuuuuuuuuummmmmmmmmmmuhmmmmh
mwwwwwhxwwwwwuuuuuuuuuuuuuuuuhhuuuuuuuuuuummmmmmmmmmxhmmmmmh
mwwwwwwmwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmhmmmmmmh
mwwwwwwwmmwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmhhmmmmmmmh
mwwwwwwwwwhmwuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmhhmmmmmmmmmh
mwwwwwwwwwwwmmmuuuuuuuuuuuuuuuuuuuuuuuuuuummmhhhmmmmmmmmmmmh
mwwwwwwwwwwwwuumhmmmmmmmmmmhuuuuhmmmmmmmmmhhhmmmmmmmmmmmmmmh
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmh.
..mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmh..
..huuuuuuuuuuummmmmmmmmmmmmmmmmmmmmmmmmmmhhhhhhhhhhhhhhhhh..` },
    shorts: { x: 23, y0: 68, rows: `
.jtttttttttttppppppppppppppppppppppppppjjjjjjjjjjjjjjjjji.
.ipppppppppppjjjjjjjjjjjjjjjjjjjjjjjjjjiiiiiiiiiiiiiiiiif.
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjffjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjffjjjjjjjjjjiiiiiiiiiiiiiiiiif
fjjjjjjjjjjjjiiiiiiiiiiiiiiffffiiiiiiiiiffffffffffffffffff` },
  },
  M44: { cell: [4,4], sex: 'M', fat: 4, muscle: 4, arm: 'XL', armX: 2, leg: 'L34', legX: 18,
    torso: { x: 20, y0: 32, rows: `
...##########################################################...
..hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh..
.uxxxxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuuuuuuum.
.uxxxxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuuuuuuum.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuummuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuummuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuummuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuummuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwmwwwwwwwwwuuuuuuuuuuuuuuuuummuuuuuuuuuuuummmmmmmmmmmmmmhmmh.
.mwwwmxxxxxxxxwwwwwwwwwwwwwwxuummuuxwwwwwwwwwuuuuuuuuuuuuuhmmmh.
.mwwwwhxxxxxxxwwwwwwwwwwwwwwxuuhhuuxwwwwwwwwwuuuuuuuuuuuuhmmmmh.
.mwwwwwhmmmmmmmmmmmmmmmmmmmmmhuuuuhmmmmmmmmmmhhhhhhhhhhhhmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
.mwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmh.
mwwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmmh
mwwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmmh
mwwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmmh
mwwwmwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmhmmmh
mwwwwmwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmhmmmmh
mwwwwwmwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmhmmmmmh
mwwwwwmwwwwwwwuuuuuuuuuuuuuuuuummuuuuuuuuuuuummmmmmmmmmmmhmmmmmh
mwwwwwwhwwwwwwuuuuuuuuuuuuuuuuuhhuuuuuuuuuuuummmmmmmmmmmhmmmmmmh
mwwwwwwwmwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmhmmmmmmmh
mwwwwwwwwmmwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmhhmmmmmmmmh
mwwwwwwwwwwhmwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmhhmmmmmmmmmmh
mwwwwwwwwwwwwmmmmuuuuuuuuuuuuuuuuuuuuuuuuuuuummhhhhmmmmmmmmmmmmh
mwwwwwwwwwwwwwuuumhmmmmmmmmmmhuuuuhmmmmmmmmmmhhmmmmmmmmmmmmmmmmh
mwwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmmh
mwwwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmmmh
huuuuuuuuuuuuummmmmmmmmmmmmmmmmmmmmmmmmmmmmmmhhhhhhhhhhhhhhhhhhh` },
    shorts: { x: 17, y0: 68, rows: `
...jtttttttttttttppppppppppppppppppppppppppppppjjjjjjjjjjjjjjjjjjji...
...ipppppppppppppjjjjjjjjjjjjjjjjjjjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiif...
...ipppppppppppppjjjjjjjjjjjjjjjjjijjjjjjjjjjjjiiiiiiiiiiiiiiiiiiif...
...ipppppppppppppjjjjjjjjjjjjjjjjjijjjjjjjjjjjjiiiiiiiiiiiiiiiiiiif...
..ipppppppppppppjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiif..
..ipppppppppppppjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiif..
.ippppppppppppppjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiif.
.ippppppppppppppjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiif.
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjffjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjffjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
fjjjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiffffiiiiiiiiiiiffffffffffffffffffffff` },
  },
  F00: { cell: [0,5], sex: 'F', fat: 0, muscle: 0, arm: 'S', armX: 29, leg: 'L16', legX: 36,
    torso: { x: 37, y0: 32, rows: `
..##########################..
.hhhhhhhhhhhhhhhhhhhhhhhhhhhh.
uxxxxxxwwwwwwwwwwwwwwuuuuuuuum
uxxxxxxwwwwwwwwwwwwwwuuuuuuuum
mwwwwwwuuuuuuuuuuuuuummmmmmmmh
mwwwwwwuuuuuuuuuuuuuummmmmmmmh
mwwwwwwuuuuuuuuuuuuuummmmmmmmh
mwwwwwwuuuuuuummuuuuummmmmmmmh
mwwwwwwuuuuuuummuuuuummmmmmmmh
mwwwwwwuuuuuuuhhuuuuummmmmmmmh
mwwmwwwuuuuuuuuuuuuuummmmmhmmh
mwwwmwwuuuuuhuuuuhuuummmmhmmmh
mwwwwhmmmmhmuuuuuumhmhhhhmmmmh
mwwwwwwuuuuuuuuuuuuuummmmmmmmh
mwwwwwwuuuuuuuuuuuuuummmmmmmmh
mwwwwwwuuuuuuuuuuuuuummmmmmmmh
mwwwwwwuuuuuuuuuuuuuummmmmmmmh
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuhhuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.mwwwwwwuuuuuuuuuuuummmmmmmmh.
.huuuuuummmmmmmmmmmmhhhhhhhhh.` },
    shorts: { x: 35, y0: 68, rows: `
...jttttttppppppppppppjjjjjjjji...
...ippppppjjjjjjjjjjjjiiiiiiiif...
...ippppppjjjjjjijjjjjiiiiiiiif...
..ippppppjjjjjjjijjjjjiiiiiiiiif..
..ippppppjjjjjjjijjjjjiiiiiiiiif..
.ippppppjjjjjjjjijjjjjiiiiiiiiiif.
.ippppppjjjjjjjjijjjjjiiiiiiiiiif.
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjijjjjjjiiiiiiiiiif
ipppppppjjjjjjjjffjjjjjiiiiiiiiiif
ipppppppjjjjjjjjffjjjjjiiiiiiiiiif
fjjjjjjjiiiiiiiffffiiiifffffffffff` },
  },
  F04: { cell: [0,9], sex: 'F', fat: 0, muscle: 4, arm: 'L', armX: 16, leg: 'L22', legX: 30,
    torso: { x: 31, y0: 32, rows: `
..######################################..
.hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh.
uxxxxxxxxwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuum
uxxxxxxxxwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuum
mwwwwwwwwuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmh
mwwwwwwwwuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmh
mwwwwwwwwuuuuuuuuuuummuuuuuuummmmmmmmmmmmh
mwwwwwwwwuuuuuuuuuuummuuuuuuummmmmmmmmmmmh
mwwwwwwwwuuuuuuuuuuummuuuuuuummmmmmmmmmmmh
mwmwwwwwwuuuuuuuuuuummuuuuuuummmmmmmmmmhmh
mwwmwxxxxwwwwwwwxuuuhhuuuxwwwuuuuuuuumhmmh
mwwwhwwwwuuuuuuuumhuuuuhmuuuummmmmmmmhmmmh
mwwwwmhmmmmmmmmhmuuuuuuuumhmmhhhhhhhhmmmmh
...mwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmh...
...mwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmh...
....mwwwwwwwuuuuuuuummuuuuummmmmmmmmmh....
....mwwwwwwwuuuuuuuummuuuuummmmmmmmmmh....
....mwwwwwwwuuuuuuuummuuuuummmmmmmmmmh....
.....mwwwwwwuummmmhummuhmmmhmmmmmmmmh.....
.....mwwwwwwuuuuuuuummuuuuummmmmmmmmh.....
.....mwwwwwwuuuuuuuummuuuuummmmmmmmmh.....
.....mwwwwwwuuuuuuuummuuuuummmmmmmmmh.....
.....mwwwwwwuummmmhummuhmmmhmmmmmmmmh.....
.....mwwwwwwuuuuuuuummuuuuummmmmmmmmh.....
.....mwwwwwwuuuuuuuummuuuuummmmmmmmmh.....
.....mwwwwwwuuuuuuuummuuuuummmmmmmmmh.....
.....mwwwwwwuuuuuuuuhhuuuuummmmmmmmmh.....
.....mwwwwwwuuuuuuuuuuuuuuummmmmmmmmh.....
.....mwwwwwwuuuuuuuuhhuuuuummmmmmmmmh.....
....mwwwwwwwuuuuuuuuuuuuuuummmmmmmmmmh....
....mwwwwwwwuuuuuuuuuuuuuuummmmmmmmmmh....
....mwwwwwwwuuuuuuuuuuuuuuummmmmmmmmmh....
...mwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmh...
...mwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmh...
...mwwwwwwwuuuuuuuuuuuuuuuuummmmmmmmmmh...
...huuuuuuummmmmmmmmmmmmmmmmhhhhhhhhhhh...` },
    shorts: { x: 26, y0: 68, rows: `
........jtttttttppppppppppppppppjjjjjjjjjjji........
.......ippppppppjjjjjjjjjjjjjjjjjiiiiiiiiiiif.......
.....ippppppppjjjjjjjjjjjijjjjjjjiiiiiiiiiiiiif.....
....ipppppppppjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiif....
...ipppppppppjjjjjjjjjjjjijjjjjjjjiiiiiiiiiiiiiif...
..ippppppppppjjjjjjjjjjjjijjjjjjjjjiiiiiiiiiiiiiif..
.ippppppppppjjjjjjjjjjjjjijjjjjjjjjiiiiiiiiiiiiiiif.
ippppppppppjjjjjjjjjjjjjjijjjjjjjjjiiiiiiiiiiiiiiiif
ippppppppppjjjjjjjjjjjjjjijjjjjjjjjiiiiiiiiiiiiiiiif
ippppppppppjjjjjjjjjjjjjjijjjjjjjjjiiiiiiiiiiiiiiiif
ippppppppppjjjjjjjjjjjjjjijjjjjjjjjiiiiiiiiiiiiiiiif
ippppppppppjjjjjjjjjjjjjjijjjjjjjjjiiiiiiiiiiiiiiiif
ippppppppppjjjjjjjjjjjjjjijjjjjjjjjiiiiiiiiiiiiiiiif
ippppppppppjjjjjjjjjjjjjjffjjjjjjjjiiiiiiiiiiiiiiiif
ippppppppppjjjjjjjjjjjjjjffjjjjjjjjiiiiiiiiiiiiiiiif
fjjjjjjjjjjiiiiiiiiiiiiiffffiiiiiiifffffffffffffffff` },
  },
  F40: { cell: [4,5], sex: 'F', fat: 4, muscle: 0, arm: 'SOFT', armX: 18, leg: 'L28', legX: 24,
    torso: { x: 26, y0: 32, rows: `
......########################################......
.....hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh.....
....uxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuum....
....uxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuum....
....mwwwwwwwwwuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmh....
....mwwwwwwwwwuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmh....
....mwwwwwwwwwuuuuuuuuuuummuuuuuuuummmmmmmmmmmmh....
....mwwwwwwwwwuuuuuuuuuuummuuuuuuuummmmmmmmmmmmh....
....mwwwwwwwwwuuuuuuuuuuummuuuuuuuummmmmmmmmmmmh....
....mwwwwwwwwwuuuuuuuuuuuhhuuuuuuuummmmmmmmmmmmh....
....mwmwwwwwwwuuuuuuuuuuuuuuuuuuuuummmmmmmmmmhmh....
....mwwmwwwwwwuuuuuuuuuuuuuuuuuuuuummmmmmmmmhmmh....
....mwwmwxxxxxwwwwwwxuuuuuuuuuuxwwwuuuuuuuumhmmh....
....mwwwhmwwwwuuuuuuuumhuuuuhmuuuuummmmmmmhhmmmh....
....mwwwwwmhmmmmmmmmhmuuuuuuuumhmmmhhhhhhhmmmmmh....
....mwwwwwwwwwuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmh....
.mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmh.
.mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmh.
mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh
mwwmwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmhmmh
mwwwmwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmhmmmh
mwwwmwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmhmmmh
mwwwwmwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmhmmmmh
mwwwwhwwwwwuuuuuuuuuuuuuummuuuuuuuuummmmmmmmmmhmmmmh
mwwwwwmwwwwuuuuuuuuuuuuuuhhuuuuuuuuummmmmmmmmhmmmmmh
mwwwwwwmmwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmhhmmmmmmh
mwwwwwwwwhmuuuuuuuuuuuuuuuuuuuuuuuuummmmmhhmmmmmmmmh
mwwwwwwwwwwmmmuuuuuuuuuuuuuuuuuuuuuummhhhmmmmmmmmmmh
mwwwwwwwwwwuuumhmmmmmmmhuuuuhmmmmmmmhhmmmmmmmmmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh
mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh
.mwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmh.
.huuuuuuuuuummmmmmmmmmmmmmmmmmmmmmmmhhhhhhhhhhhhhhh.` },
    shorts: { x: 23, y0: 68, rows: `
....jttttttttttpppppppppppppppppppppppjjjjjjjjjjjjjjji....
....ippppppppppjjjjjjjjjjjjjjjjjjjjjjjiiiiiiiiiiiiiiif....
..ipppppppppppjjjjjjjjjjjjjjijjjjjjjjjjiiiiiiiiiiiiiiiif..
..ipppppppppppjjjjjjjjjjjjjjijjjjjjjjjjiiiiiiiiiiiiiiiif..
.ipppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjiiiiiiiiiiiiiiiiif.
.ipppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjiiiiiiiiiiiiiiiiif.
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjffjjjjjjjjjjiiiiiiiiiiiiiiiiif
ippppppppppppjjjjjjjjjjjjjjjffjjjjjjjjjjiiiiiiiiiiiiiiiiif
fjjjjjjjjjjjjiiiiiiiiiiiiiiffffiiiiiiiiiffffffffffffffffff` },
  },
  F44: { cell: [4,9], sex: 'F', fat: 4, muscle: 4, arm: 'XL', armX: 6, leg: 'L34', legX: 18,
    torso: { x: 24, y0: 32, rows: `
...##################################################...
..hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh..
.uxxxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuuuuum.
.uxxxxxxxxxxxwwwwwwwwwwwwwwwwwwwwwwwwwwuuuuuuuuuuuuuuum.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuummuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuummuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuummuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwmwwwwwwwwuuuuuuuuuuuuuummuuuuuuuuuummmmmmmmmmmmhmmh.
.mwwwmwwwwwwwuuuuuuuuuuuuuuhhuuuuuuuuuummmmmmmmmmmhmmmh.
.mwwwmwxxxxxxwwwwwwwwwxuuuuuuuuuuxwwwwwuuuuuuuuuumhmmmh.
.mwwwwhwwxxxxwwwwwwwwwxuuuuuuuuuuxwwwwwuuuuuuuummhmmmmh.
.mwwwwwmmwwwwuuuuuuuuuuumhuuuuhmuuuuuuummmmmmmmhhmmmmmh.
.mwwwwwwwmhmmmmmmmmmmmhmuuuuuuuumhmmmmmhhhhhhhhmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmh.
.mwwmwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmhmmh.
.mwwwmwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmhmmmh.
.mwwwwmwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmhmmmmh.
mwwwwwmwwwwwuuuuuuuuuuuuuuummuuuuuuuuuummmmmmmmmmhmmmmmh
mwwwwwwhwwwwuuuuuuuuuuuuuuuhhuuuuuuuuuummmmmmmmmhmmmmmmh
mwwwwwwwmmwwuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmhhmmmmmmmh
mwwwwwwwwwmmuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmhhmmmmmmmmmh
mwwwwwwwwwwwhmmuuuuuuuuuuuuuuuuuuuuuuuummhhhmmmmmmmmmmmh
mwwwwwwwwwwwuuummmhmmmmmmhuuuuhmmmmmmhmhhmmmmmmmmmmmmmmh
mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmh
mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmh
mwwwwwwwwwwwuuuuuuuuuuuuuuuuuuuuuuuuuuummmmmmmmmmmmmmmmh
huuuuuuuuuuummmmmmmmmmmmmmmmmmmmmmmmmmmhhhhhhhhhhhhhhhhh` },
    shorts: { x: 17, y0: 68, rows: `
.......jtttttttttttppppppppppppppppppppppppppjjjjjjjjjjjjjjjjji.......
.......ipppppppppppjjjjjjjjjjjjjjjjjjjjjjjjjjiiiiiiiiiiiiiiiiif.......
.....ippppppppppppjjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiiif.....
.....ippppppppppppjjjjjjjjjjjjjjjjijjjjjjjjjjjiiiiiiiiiiiiiiiiiif.....
...ipppppppppppppjjjjjjjjjjjjjjjjjijjjjjjjjjjjjiiiiiiiiiiiiiiiiiiif...
...ipppppppppppppjjjjjjjjjjjjjjjjjijjjjjjjjjjjjiiiiiiiiiiiiiiiiiiif...
.ippppppppppppppjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiif.
.ippppppppppppppjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiif.
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjijjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjffjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
ippppppppppppppjjjjjjjjjjjjjjjjjjjffjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiiiif
fjjjjjjjjjjjjjjiiiiiiiiiiiiiiiiiiffffiiiiiiiiiiiffffffffffffffffffffff` },
  },
};
