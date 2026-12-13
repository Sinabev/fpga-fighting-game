"""Convert a sprite to the game's three-bit, row-major hexadecimal ROM format."""
from pathlib import Path
import argparse
from PIL import Image


def convert(src, dst):
    image = Image.open(src).convert('RGBA')
    dst = Path(dst)
    dst.parent.mkdir(parents=True, exist_ok=True)
    with dst.open('w') as f:
        for r, g, b, a in image.getdata():
            value = 7 if a < 128 else (int(r >= 128) | (int(g >= 128) << 1) | (int(b >= 128) << 2))
            f.write(f'{value:X}\n')
    return image.size


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source')
    parser.add_argument('output')
    args = parser.parse_args()
    w, h = convert(args.source, args.output)
    print(f'{w} x {h}: {w*h} ROM pixels (7 is transparent)')
