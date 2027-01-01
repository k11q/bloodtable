#!/usr/bin/env python3
"""Makes packages/shapes/src/land.blood from the land of Natural Earth, which is in the public domain.

tools/land.py ne_110m_land.geojson

The file is geojson/ne_110m_land.geojson of https://github.com/nvkelso/natural-earth-vector, version 5.1.2.
"""
import json, os, sys

# Each letter has five bits of a number, the lowest first. The second half of them means that more follow.
LETTERS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"


def packed(n):
    n = n * 2 if n >= 0 else -n * 2 - 1
    out = ""
    while n > 31:
        out += LETTERS[32 + n % 32]
        n //= 32
    return out + LETTERS[n]


def ring(points):
    """The differences between points in hundredths of a degree, which is about one kilometre. The last point is the first one again."""
    out, x, y, count = "", 0, 0, 0
    for lon, lat in points[:-1]:
        to_x, to_y = round(lon * 100), round(lat * 100)
        if (to_x, to_y) != (x, y) or not out:
            out += packed(to_x - x) + packed(to_y - y)
            x, y, count = to_x, to_y, count + 1
    return out if count > 2 else ""


def main():
    with open(sys.argv[1], encoding="utf-8") as f:
        shapes = [x["geometry"] for x in json.load(f)["features"]]
    areas = [a for g in shapes for a in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"])]
    text = " ".join(filter(None, (ring(r) for a in areas for r in a)))
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../packages/shapes/src/land.blood")
    with open(path, "w", encoding="utf-8") as f:
        f.write(f'''/// The outline of the land, from Natural Earth 5.1.2 at 1:110 million (naturalearthdata.com), which is in the public domain.
/// Made by `tools/land.py`, which says how it is packed.
namespace shapes

priv const LAND: str = "{text}"
''')
    print(len(text), "bytes")


main()
