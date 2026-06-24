#!/usr/bin/env python3
"""Generate the Building Coat app icon set (trowel spreading facade plaster)."""
import os, json, math
from PIL import Image, ImageDraw

OUT = "BuildingCoat/Assets.xcassets/AppIcon.appiconset"
SS = 4  # supersample factor

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def rounded(draw, box, r, fill):
    draw.rounded_rectangle(box, radius=r, fill=fill)

def make_master(px):
    R = px * SS
    img = Image.new("RGBA", (R, R), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # --- background vertical gradient (brand blue) ---
    top = (0x32, 0x82, 0xEE)
    bot = (0x14, 0x52, 0xB6)
    for y in range(R):
        d.line([(0, y), (R, y)], fill=lerp(top, bot, y / R))

    # soft top glow
    glow = Image.new("RGBA", (R, R), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([R*0.05, -R*0.35, R*0.95, R*0.55], fill=(120, 170, 255, 70))
    img = Image.alpha_composite(img, glow)
    d = ImageDraw.Draw(img)

    # --- sand plaster swipe band (sweeping diagonal) ---
    band = Image.new("RGBA", (R, R), (0, 0, 0, 0))
    bd = ImageDraw.Draw(band)
    sand = (0xD8, 0xB2, 0x7A)
    sand_light = (0xEA, 0xD2, 0xA6)
    # thick rounded band
    bd.rounded_rectangle([R*0.10, R*0.58, R*0.90, R*0.80], radius=R*0.11, fill=sand)
    # lighter freshly-troweled leading strip on top of band
    bd.rounded_rectangle([R*0.10, R*0.565, R*0.90, R*0.655], radius=R*0.07, fill=sand_light)
    band = band.rotate(-12, resample=Image.BICUBIC, center=(R/2, R*0.68))
    img = Image.alpha_composite(img, band)
    d = ImageDraw.Draw(img)

    # --- yellow reinforcing mesh (diamond grid) lower-left ---
    mesh = Image.new("RGBA", (R, R), (0, 0, 0, 0))
    md = ImageDraw.Draw(mesh)
    yellow = (0xF6, 0xBE, 0x24, 235)
    lw = int(R*0.012)
    step = R*0.075
    x0, y0, x1, y1 = R*0.12, R*0.60, R*0.46, R*0.83
    g = -1.0
    for k in range(-6, 10):
        # lines one way
        md.line([(x0 + k*step, y0), (x0 + k*step + (y1-y0), y1)], fill=yellow, width=lw)
        md.line([(x0 + k*step, y1), (x0 + k*step + (y1-y0), y0)], fill=yellow, width=lw)
    # clip mesh to band area roughly with a rounded mask
    mask = Image.new("L", (R, R), 0)
    ImageDraw.Draw(mask).rounded_rectangle([R*0.11, R*0.585, R*0.50, R*0.815], radius=R*0.07, fill=255)
    mask = mask.rotate(-12, resample=Image.BICUBIC, center=(R/2, R*0.68))
    img.paste(mesh, (0, 0), Image.composite(mesh.split()[3], Image.new("L",(R,R),0), mask))
    d = ImageDraw.Draw(img)

    # --- trowel (steel blade + orange handle) on its own rotated layer ---
    tro = Image.new("RGBA", (R, R), (0, 0, 0, 0))
    td = ImageDraw.Draw(tro)
    # blade: rounded parallelogram-ish rectangle, light steel
    bx0, by0, bx1, by1 = R*0.22, R*0.30, R*0.74, R*0.475
    # shadow
    td.rounded_rectangle([bx0+R*0.012, by0+R*0.02, bx1+R*0.012, by1+R*0.02], radius=R*0.05, fill=(10, 30, 70, 90))
    # blade body
    td.rounded_rectangle([bx0, by0, bx1, by1], radius=R*0.05, fill=(0xF2, 0xF7, 0xFD, 255))
    td.rounded_rectangle([bx0, by0, bx1, by0+R*0.05], radius=R*0.045, fill=(0xCF, 0xDE, 0xF0, 255))
    # tang / mount
    td.rounded_rectangle([R*0.45, R*0.245, R*0.55, R*0.315], radius=R*0.02, fill=(0x44, 0x58, 0x7A, 255))
    # handle (orange)
    td.rounded_rectangle([R*0.41, R*0.135, R*0.59, R*0.265], radius=R*0.055, fill=(0xF7, 0x7A, 0x1E, 255))
    td.rounded_rectangle([R*0.41, R*0.135, R*0.59, R*0.175], radius=R*0.05, fill=(0xFF, 0x9A, 0x4D, 255))
    # grip studs
    for gx in (0.465, 0.5, 0.535):
        td.ellipse([R*gx-R*0.012, R*0.205, R*gx+R*0.012, R*0.205+R*0.024], fill=(0xE0, 0x65, 0x0C, 255))
    tro = tro.rotate(-12, resample=Image.BICUBIC, center=(R/2, R*0.4))
    img = Image.alpha_composite(img, tro)

    # downscale
    return img.resize((px, px), Image.LANCZOS).convert("RGBA")

def main():
    os.makedirs(OUT, exist_ok=True)
    entries = [
        ("iphone", "20x20", "2x"), ("iphone", "20x20", "3x"),
        ("iphone", "29x29", "2x"), ("iphone", "29x29", "3x"),
        ("iphone", "40x40", "2x"), ("iphone", "40x40", "3x"),
        ("iphone", "60x60", "2x"), ("iphone", "60x60", "3x"),
        ("ipad", "20x20", "1x"), ("ipad", "20x20", "2x"),
        ("ipad", "29x29", "1x"), ("ipad", "29x29", "2x"),
        ("ipad", "40x40", "1x"), ("ipad", "40x40", "2x"),
        ("ipad", "76x76", "2x"), ("ipad", "83.5x83.5", "2x"),
        ("ios-marketing", "1024x1024", "1x"),
    ]
    # master at large size, then resize per entry from a cache
    cache = {}
    images = []
    for idiom, size, scale in entries:
        base = float(size.split("x")[0])
        mult = int(scale[0])
        px = int(round(base * mult))
        if px not in cache:
            cache[px] = make_master(px)
        fname = f"icon_{idiom}_{size.replace('.', '_')}_{scale}.png"
        cache[px].save(os.path.join(OUT, fname))
        images.append({"filename": fname, "idiom": idiom, "scale": scale, "size": size})

    contents = {"images": images, "info": {"author": "xcode", "version": 1}}
    with open(os.path.join(OUT, "Contents.json"), "w") as f:
        json.dump(contents, f, indent=2)
    print("Generated", len(images), "icon files")

if __name__ == "__main__":
    main()
