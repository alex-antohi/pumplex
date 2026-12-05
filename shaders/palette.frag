// Palette lookup for index-colour sprites (docs/moodboard/pixel-art-production.md,
// solution 1). Each index pixel holds red = colour group (0 fixed, 1 skin, 2 hair,
// 3 beard, 4 top, 5 bottom, 6 shoes, 7 trim of an outfit) and green = column. The colour is palette[row of that group][column].
// Blue = the pixel's opacity (0 = opaque): stubble is the hair colour over the skin.
// Drawn once per look at 1:1 into an image (lib/views/palette_atlas.dart).
#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;     // index image size in px
uniform vec2 uPal;      // palette image size in px
uniform float uSkin;    // palette row of the skin
uniform float uHair;    // palette row of the hair
uniform float uBeard;   // palette row of the beard
uniform float uTop;     // palette rows of the outfit: top, bottom, shoes, trim
uniform float uBottom;
uniform float uShoes;
uniform float uTrim;
uniform sampler2D uIndex;
uniform sampler2D uPalette;

out vec4 fragColor;

void main() {
  // Sample texel centres only: colours never blend.
  vec2 p = floor(FlutterFragCoord().xy) + 0.5;
  vec4 ix = texture(uIndex, p / uSize);
  if (ix.a < 0.5) {
    fragColor = vec4(0.0);
    return;
  }
  float g = floor(ix.r * 255.0 + 0.5);
  float c = floor(ix.g * 255.0 + 0.5);
  float row = g < 0.5 ? 0.0 : (g < 1.5 ? uSkin : (g < 2.5 ? uHair : (g < 3.5 ? uBeard : (g < 4.5 ? uTop : (g < 5.5 ? uBottom : (g < 6.5 ? uShoes : uTrim))))));
  vec4 col = texture(uPalette, vec2(c + 0.5, row + 0.5) / uPal);
  float a = ix.b > 0.0 ? ix.b : 1.0;
  fragColor = vec4(col.rgb * a, a);   // premultiplied
}
