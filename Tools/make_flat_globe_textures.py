"""Paints the four globe textures in the flat colours of the Figma Home screens.

Land shapes: Natural Earth 1:110m land (public domain), ne_110m_land.geojson.
Needs Python 3 with Pillow. Run from the project folder:
    python3 Tools/make_flat_globe_textures.py ne_110m_land.geojson
"""
import json
import sys
from PIL import Image, ImageDraw

W, H = 4096, 2048      # final size
S = 2                  # painted twice as big, then shrunk, for smooth coastlines
LINE = 4 * S           # about the 1.2 pt coastline in Figma

# theme: (file, sea, land, coastline), straight from the Figma globe layers
THEMES = {
    "GlobeClearDay": ("globe-clear-day.jpg", "#BCE2FF", "#A6E385", "#6CCC52"),
    "GlobeHaze": ("globe-haze.jpg", "#CFC8BB", "#D99A5B", "#A96A35"),
    "GlobeNight": ("globe-night.jpg", "#223466", "#3F7A62", "#7BC4A0"),
    "GlobeGoldenHour": ("globe-golden-hour.jpg", "#F4A987", "#F7D57A", "#C98A32"),
}


def pixel(point):
    lng, lat = point[0], point[1]
    return ((lng + 180) / 360 * W * S, (90 - lat) / 180 * H * S)


def on_map_edge(a, b):
    """The map's own border (the date line and the south pole) is not a coastline."""
    return (abs(a[0]) > 179.9 and abs(b[0]) > 179.9) or (a[1] < -89.9 and b[1] < -89.9)


def rings(path):
    for feature in json.load(open(path))["features"]:
        shape = feature["geometry"]
        polygons = [shape["coordinates"]] if shape["type"] == "Polygon" else shape["coordinates"]
        for polygon in polygons:
            for index, ring in enumerate(polygon):
                yield index > 0, ring      # the first ring is land, the others are lakes in it


def main():
    shapes = list(rings(sys.argv[1]))
    for name, (file, sea, land, coast) in THEMES.items():
        image = Image.new("RGB", (W * S, H * S), sea)
        draw = ImageDraw.Draw(image)
        for is_lake, ring in shapes:
            draw.polygon([pixel(p) for p in ring], fill=sea if is_lake else land)
        for _, ring in shapes:
            for a, b in zip(ring, ring[1:]):
                if not on_map_edge(a, b):
                    draw.line([pixel(a), pixel(b)], fill=coast, width=LINE)
                    x, y = pixel(b)        # a round dot at each corner hides the joins
                    draw.ellipse([x - LINE / 2, y - LINE / 2, x + LINE / 2, y + LINE / 2], fill=coast)
        image = image.resize((W, H), Image.LANCZOS)
        image.save(f"ClearSkies/Assets.xcassets/{name}.imageset/{file}", quality=92)


main()
