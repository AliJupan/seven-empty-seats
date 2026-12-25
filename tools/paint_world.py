"""Makes the photos of Poly Haven ready for the game: python -I tools/paint_world.py
Surfaces lose their own color, so that the game can give them any. Then run
tools/bake_people.gd -- textures, which packs them."""
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "packs")
HAVEN = os.path.join(ROOT, "polyhaven")
MADE = os.path.join(ROOT, "made")
MIDDLE = 0.4  # how bright all are on average, in linear light. Paints.PHOTO_LIGHT is the same

# name: folder, how much of the contrast stays, how much of the color
SURFACES = {
    "planks": ("dark_wooden_planks", 1.0, 0.8),
    "boards": ("weathered_planks", 1.0, 0.8),
    "floor": ("wood_floor_worn", 0.9, 0.7),
    "plaster": ("concrete_wall_006", 0.55, 0.35),
    "concrete": ("concrete_wall_006", 1.0, 0.6),
    "stones": ("rock_wall_08", 1.0, 0.7),
    "brick": ("red_brick_03", 1.0, 0.9),
    "tiles": ("clay_roof_tiles_02", 0.9, 0.5),
    "iron": ("corrugated_iron_02", 1.0, 0.7),
    "bark": ("fir_tree_01", 1.0, 0.9),
}


def linear(v):
    v /= 255
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def shown(v):
    v = min(1.0, max(0.0, v))
    return round(255 * (v * 12.92 if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055))


def neutral(picture, contrast, color):
    """Every channel gets the same average. color: how much of the hue of single spots stays"""
    out = []
    for channel in picture.split():
        numbers = channel.histogram()
        average = sum(linear(i) * n for i, n in enumerate(numbers)) / sum(numbers)
        out.append(channel.point([shown(MIDDLE * (1 + (linear(i) / average - 1) * contrast)) for i in range(256)]))
    return ImageEnhance.Color(Image.merge("RGB", out)).enhance(color)


def clouds(size, cell, seed):
    dice = random.Random(seed)
    out = Image.new("L", size, 128)
    for step in range(3):
        small = Image.new("L", (max(2, size[0] * 2 ** step // cell), max(2, size[1] * 2 ** step // cell)))
        small.putdata([dice.randrange(256) for _ in range(small.width * small.height)])
        out = Image.blend(out, small.resize(size, Image.BICUBIC), 0.6 if step == 0 else 0.3)
    return out


def twig(diff, alpha, box, root):
    """A twig with its root in the middle of a square, pointing up"""
    side = 1024
    cut = Image.new("RGBA", (side, side))
    piece = diff.crop(box).convert("RGBA")
    piece.putalpha(alpha.crop(box))
    cut.paste(piece, (side // 2 - (root[0] - box[0]), side // 2 - (root[1] - box[1])))
    return cut


def branch():
    """A whole fir branch from the photo of small twigs. Above without snow, below with it"""
    folder = os.path.join(HAVEN, "fir_tree_01")
    diff = Image.open(os.path.join(folder, "twig_diff.jpg")).convert("RGB")
    alpha = Image.open(os.path.join(folder, "twig_alpha.png")).convert("L")
    big = twig(diff, alpha, (310, 400, 665, 795), (496, 790))
    wide = twig(diff, alpha, (640, 450, 975, 850), (810, 845))
    dice = random.Random(4)
    size = (2048, 1024)
    out = Image.new("RGBA", size)
    draw = ImageDraw.Draw(out)
    steps = 15
    for i in range(steps):
        along = i / (steps - 1)
        x = 60 + 1560 * along
        long = 1.45 * (1 - along) ** 0.7 * min(1.0, 0.55 + along * 3) + 0.42
        for side in (-1, 1):
            one = dice.choice((big, wide))
            turn = -90 + side * (62 - 26 * along + dice.uniform(-6, 6))
            part = one.resize((round(1024 * long),) * 2, Image.LANCZOS).rotate(turn, Image.BICUBIC)
            out.alpha_composite(shift(part, size, x, 512))
    draw.line([(0, 512), (1500, 512)], fill=(58, 44, 34, 255), width=14)
    out.alpha_composite(shift(big.resize((1000, 1000), Image.LANCZOS).rotate(-90, Image.BICUBIC), size, 1600, 512))
    color = ImageEnhance.Brightness(ImageEnhance.Color(out.convert("RGB")).enhance(0.75)).enhance(0.72)
    mask = out.getchannel("A")
    # Green also where nothing is, so that the edges stay green from afar
    back = Image.new("RGB", size, (44, 58, 34))
    back.paste(color, mask=mask)
    # Snow lies in lumps, and also between the needles.
    lumps = clouds(size, 150, 8).point(lambda v: 255 if v > 122 else 0).filter(ImageFilter.GaussianBlur(5))
    thick = mask.filter(ImageFilter.GaussianBlur(9)).point(lambda v: 255 if v > 92 else 0).filter(ImageFilter.GaussianBlur(2))
    lies = ImageChops.multiply(lumps, thick)
    shade = clouds(size, 40, 9).point(lambda v: 205 + v // 6)
    white = Image.merge("RGB", (shade, shade.point(lambda v: min(255, v + 5)), shade.point(lambda v: min(255, v + 12))))
    # From below one sees less of it.
    some = clouds(size, 110, 5).point(lambda v: 255 if v > 136 else 0).filter(ImageFilter.GaussianBlur(5))
    some = ImageChops.multiply(some, thick)
    plain = back.copy()
    plain.paste(white, mask=some.point(lambda v: v * 235 // 255))
    plain = plain.convert("RGBA")
    plain.putalpha(ImageChops.lighter(mask, some))
    snowy = back.copy()
    snowy.paste(white, mask=lies.point(lambda v: v * 235 // 255))
    snowy = snowy.convert("RGBA")
    snowy.putalpha(ImageChops.lighter(mask, lies))
    both = Image.new("RGBA", (2048, 2048))
    both.paste(plain, (0, 0))
    both.paste(snowy, (0, 1024))
    both.resize((1024, 1024), Image.LANCZOS).save(os.path.join(MADE, "world_branch_color.png"))


def shift(part, size, x, y):
    out = Image.new("RGBA", size)
    out.paste(part, (round(x - part.width / 2), round(y - part.height / 2)))
    return out


def tiled(size, wide, high, dice):
    """Noise without a seam: wide and high are its lumps across the picture"""
    spots = [[dice.randrange(256) for _ in range(wide)] for _ in range(high)]
    small = Image.new("L", (wide + 6, high + 6))
    small.putdata([spots[(y - 3) % high][(x - 3) % wide] for y in range(high + 6) for x in range(wide + 6)])
    return small.resize((size, size), Image.BICUBIC, box=(3, 3, wide + 3, high + 3))


def cliff():
    """Broken rock, drawn: layers and splinters with sharp ledges, bent by large lumps"""
    size = 1024
    dice = random.Random(12)
    bend_x, bend_y = tiled(size, 5, 5, dice).load(), tiled(size, 6, 6, dice).load()
    small_bend = tiled(size, 22, 22, dice).load()
    layers = [(tiled(size, 5, 11, dice).load(), 1.0), (tiled(size, 13, 17, dice).load(), 0.62), (tiled(size, 29, 41, dice).load(), 0.36), (tiled(size, 71, 83, dice).load(), 0.17)]
    fine = tiled(size, 260, 260, dice).load()
    high = []
    for y in range(size):
        for x in range(size):
            u = int(x + (bend_x[x, y] - 128) * 0.26 + (small_bend[x, y] - 128) * 0.12) % size
            v = int(y + (bend_y[x, y] - 128) * 0.26 + (small_bend[y, x] - 128) * 0.12) % size
            value = 0.0
            for noise, much in layers:
                one = noise[u, v] / 255
                steps = one * 5
                ledge = (int(steps) + min(1.0, (steps % 1) * 3.2)) / 5 # flat, then a sharp drop
                value += much * (0.45 * ledge + 0.55 * (1 - abs(one * 2 - 1)))
            high.append(value / 2.15 + (fine[x, y] - 128) / 255 * 0.05)
    low, top = min(high), max(high)
    rock = Image.new("L", (size, size))
    rock.putdata([int(255 * (h - low) / (top - low)) for h in high])
    rock.filter(ImageFilter.GaussianBlur(0.7)).save(os.path.join(MADE, "world_cliff_height.png"))
    # Dark in the cracks, bright on the edges
    wrapped = ImageChops.offset(rock, 0, 0)
    near, far = wrapped.filter(ImageFilter.GaussianBlur(4)).load(), wrapped.filter(ImageFilter.GaussianBlur(22)).load()
    at, stain = rock.load(), tiled(size, 9, 7, dice).load()
    light = Image.new("RGB", (size, size))
    paint = light.load()
    for y in range(size):
        for x in range(size):
            shade = 128 + (at[x, y] - near[x, y]) * 1.5 + (near[x, y] - far[x, y]) * 0.7 + (stain[x, y] - 128) * 0.16 + (fine[x, y] - 128) * 0.16
            warm = (stain[y, x] - 128) * 0.07
            paint[x, y] = tuple(max(8, min(250, int(shade + part))) for part in (warm, 0, -warm))
    neutral(light, 1.0, 1.0).save(os.path.join(MADE, "world_cliff_color.png"))


def wire():
    """Woven wire, clear between"""
    big = Image.new("RGBA", (1024, 1024), (120, 122, 124, 0))
    draw = ImageDraw.Draw(big)
    for k in range(-4, 9):
        for way in (1, -1):
            from_x = k * 256 if way == 1 else k * 256
            line = [(from_x, 0), (from_x + way * 1024, 1024)]
            draw.line(line, fill=(96, 98, 100, 255), width=30)
            draw.line([(x - 5, y) for x, y in line], fill=(158, 160, 162, 255), width=12)
    big.resize((256, 256), Image.LANCZOS).save(os.path.join(MADE, "world_wire_color.png"))


def paintings():
    """Two landscapes in oil: hills at dusk on the left, a lake with firs on the right"""
    both = Image.new("RGB", (512, 512))
    for number, (top, low, hills) in enumerate((((92, 104, 128), (214, 164, 112), ((104, 96, 110), (74, 72, 84), (46, 50, 52))), ((132, 158, 172), (206, 208, 190), ((112, 132, 138), (70, 96, 88), (40, 60, 48))))):
        dice = random.Random(number + 3)
        one = Image.new("RGB", (256, 512))
        draw = ImageDraw.Draw(one)
        for y in range(512):
            share = min(1, y / 300)
            draw.line([(0, y), (256, y)], fill=tuple(int(a + (b - a) * share) for a, b in zip(top, low)))
        for k, color in enumerate(hills):
            line, y = [], 230 + k * 75
            for x in range(0, 257, 8):
                y += dice.uniform(-9, 9) * (1.6 - k * 0.4)
                line.append((x, y))
            draw.polygon(line + [(256, 512), (0, 512)], fill=color)
            if number and k:
                for _ in range(16 * k):
                    x, tall = dice.randrange(256), dice.randrange(20, 34) * k
                    foot = line[x // 8][1] + 6
                    draw.polygon([(x, foot - tall), (x - tall / 5, foot), (x + tall / 5, foot)], fill=tuple(int(c * 0.75) for c in color))
        if number:
            draw.rectangle([0, 440, 256, 512], fill=(128, 150, 158))
        for _ in range(5200): # strokes of the brush
            x, y = dice.randrange(256), dice.randrange(512)
            color = one.getpixel((x, y))
            bright = dice.uniform(0.86, 1.14)
            draw.line([(x, y), (x + dice.randrange(5, 16), y + dice.randrange(-4, 5))], fill=tuple(min(255, int(c * bright)) for c in color), width=3)
        both.paste(one, (number * 256, 0))
    both.save(os.path.join(MADE, "world_paintings_color.png"))


def rug():
    """A knotted rug in faded colors"""
    red, blue, sand, dark = (126, 52, 44), (52, 66, 88), (186, 164, 126), (44, 34, 32)
    small = Image.new("RGB", (128, 192), red)
    draw = ImageDraw.Draw(small)
    for inset, color in ((0, dark), (3, sand), (6, blue), (18, sand), (20, dark), (22, red)):
        draw.rectangle([inset, inset, 127 - inset, 191 - inset], fill=color)
    for along in range(10, 186, 9):
        for x in (12, 115):
            draw.polygon([(x, along - 4), (x + 3, along), (x, along + 4), (x - 3, along)], fill=sand)
    for x in range(12, 118, 9):
        for y in (12, 179):
            draw.polygon([(x, y - 3), (x + 4, y), (x, y + 3), (x - 4, y)], fill=sand)
    for y in (58, 96, 134):
        for size, color in ((26, dark), (24, sand), (20, blue), (12, sand), (8, red)):
            draw.polygon([(64, y - size), (64 + size, y), (64, y + size), (64 - size, y)], fill=color)
    for x, y in ((34, 40), (94, 40), (34, 152), (94, 152), (34, 77), (94, 77), (34, 115), (94, 115)):
        draw.polygon([(x, y - 7), (x + 7, y), (x, y + 7), (x - 7, y)], fill=blue)
        draw.rectangle([x - 2, y - 2, x + 2, y + 2], fill=sand)
    big = small.resize((512, 768), Image.NEAREST).filter(ImageFilter.GaussianBlur(1.2))
    dice = random.Random(9)
    knots = Image.new("L", (256, 384))
    knots.putdata([dice.randrange(176, 256) for _ in range(256 * 384)])
    worn = clouds((512, 768), 90, 21).point(lambda v: 190 + v // 4)
    shade = ImageChops.multiply(knots.resize((512, 768), Image.NEAREST), worn)
    big = ImageChops.multiply(big, Image.merge("RGB", (shade,) * 3))
    big.resize((512, 512), Image.LANCZOS).save(os.path.join(MADE, "world_rug_color.png"))


def scorch():
    """Burnt ground with uneven edges that fade into the snow"""
    size = 512
    wide, fine = clouds((size, size), 110, 31), clouds((size, size), 26, 32)
    one = Image.new("RGBA", (size, size))
    a, b, out = wide.load(), fine.load(), one.load()
    for y in range(size):
        for x in range(size):
            far = ((x / size - 0.5) ** 2 + (y / size - 0.5) ** 2) ** 0.5 * 2
            rough = (a[x, y] / 255 - 0.5) * 0.5 + (b[x, y] / 255 - 0.5) * 0.35
            burnt = max(0.0, min(1.0, (0.8 - far + rough) / 0.38)) * max(0.0, min(1.0, (1 - far) / 0.12))
            tone = 20 + int(b[x, y] * 0.12)
            out[x, y] = (tone + 6, tone + 2, tone, int(235 * burnt))
    one.save(os.path.join(MADE, "world_scorch_color.png"))


def main():
    os.makedirs(MADE, exist_ok=True)
    for name, (folder, contrast, color) in SURFACES.items():
        where = os.path.join(HAVEN, folder)
        photo = Image.open(os.path.join(where, "bark_diff.jpg" if name == "bark" else "Diffuse.jpg")).convert("RGB")
        neutral(photo, contrast, color).save(os.path.join(MADE, f"world_{name}_color.png"))
        if name != "concrete":  # the same as plaster
            Image.open(os.path.join(where, "bark_nor_gl.jpg" if name == "bark" else "nor_gl.jpg")).convert("RGB").save(os.path.join(MADE, f"world_{name}_normal.png"))
    Image.open(os.path.join(HAVEN, "snow_02", "nor_gl.jpg")).convert("RGB").save(os.path.join(MADE, "world_snow_normal.png"))
    for name, folder in (("asphalt", "asphalt_02"), ("slush", "snow_field_aerial")):
        Image.open(os.path.join(HAVEN, folder, "Diffuse.jpg")).convert("RGB").save(os.path.join(MADE, f"world_{name}_color.png"))
        Image.open(os.path.join(HAVEN, folder, "nor_gl.jpg")).convert("RGB").save(os.path.join(MADE, f"world_{name}_normal.png"))
    # Without a seam: the same clouds four times, laid over each other shifted
    size = 512
    cloud = Image.new("L", (size, size), 128)
    for cells, share in ((4, 1.0), (8, 0.5), (16, 0.33), (32, 0.25), (64, 0.2)):
        dice = random.Random(cells)
        small = Image.new("L", (cells, cells))
        small.putdata([dice.randrange(256) for _ in range(cells * cells)])
        wide = Image.new("L", (cells * 3, cells * 3))
        for i in range(9):
            wide.paste(small, (i % 3 * cells, i // 3 * cells))
        cloud = Image.blend(cloud, wide.resize((size * 3,) * 2, Image.BICUBIC).crop((size, size, size * 2, size * 2)), share)
    ImageOps.autocontrast(cloud, 1).convert("RGB").save(os.path.join(MADE, "world_clouds_color.png"))
    cliff()
    paintings()
    rug()
    scorch()
    wire()
    branch()


main()
