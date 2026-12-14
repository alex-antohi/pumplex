"""Man superhero, three strengths: muscle slider at MakeHuman's max, plus MakeHuman's own part targets (chest, back, V shape, shoulders, limbs)
instead of pushing the one muscle slider past its max. uv run --with numpy --with scipy python -B hero.py      writes out/hero/A, B, C"""
import build

STRENGTH = {'A': 0.7, 'B': 1.2, 'C': 1.7}

plain = build.shape
build.MAN_PARTS = 0      # the strengths below are the whole amount


def shape_with(k):
    def shape(sex, muscle_s, fat, height):
        v = build.add_parts(plain(sex, muscle_s, fat, height), k)
        return v
    return shape


if __name__ == "__main__":
  for name, k in STRENGTH.items():
    build.shape = shape_with(k)
    build.make('hero/' + name, 'M', 1.0, 0, dict(sex='M', height=3, muscle=4, fat=0, exag=1, strength=k))
