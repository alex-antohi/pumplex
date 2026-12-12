// The looks shown on the page and written by make.mjs. body: [fat column, row] in the atlas
// (rows 0-4 male muscle 0..100, rows 5-9 female). Hair styles and facial hair come from
// tools/art/lifter_looks_draw.mjs; outfit: a class atlas in assets/outfits/ (or none).
export const LOOKS = [
  { name: "M · mid", body: [2, 2], skin: "light", hair: "brown", style: "crop", facial: "none" },
  { name: "F · mid", body: [2, 7], skin: "tan", hair: "auburn", style: "long", facial: "none" },
  { name: "M · heavy", body: [4, 3], skin: "ebony", hair: "black", style: "afro", facial: "full" },
  { name: "F · lean", body: [1, 6], skin: "porcelain", hair: "neon1", style: "bun", facial: "none" },
  { name: "M · paladin", body: [3, 4], skin: "brown", hair: "platinum", style: "mohawk", facial: "long", outfit: "paladin" },
  { name: "F · bruiser", body: [0, 9], skin: "olive", hair: "black", style: "pigtails", facial: "none", outfit: "bruiser" },
];
