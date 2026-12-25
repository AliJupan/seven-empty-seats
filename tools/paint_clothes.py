"""Paints the cloth of what the survivor puts on. Everything lies where the
shirt, sleeves, trousers and hands lie on the picture of their body. Needs
Pillow. Writes packs/made/Wear_*.png.
python tools/paint_clothes.py"""
import os, random
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "packs")
N = 1024


def at(share):
    return int(share * N)


def noise(seed, soft, low, high):
    dice = random.Random(seed)
    size = 512
    out = Image.new("L", (size, size))
    out.putdata([dice.randrange(256) for _ in range(size * size)])
    out = ImageOps.autocontrast(out.filter(ImageFilter.GaussianBlur(soft))).resize((N, N), Image.BICUBIC)
    return out.point(lambda v: int(low + (high - low) * v / 255))


def weave(low):
    out = Image.new("L", (4, 4))
    out.putdata([255, 235, low, 235, 235, 255, 235, low, low, 235, 255, 235, 235, low, 235, 255])
    big = Image.new("L", (N, N))
    for x in range(0, N, 4):
        big.paste(out, (x, 0))
    strip = big.crop((0, 0, N, 4))
    for y in range(0, N, 4):
        big.paste(strip, (0, y))
    return big


def folds():
    """Light and shadow of the shirt and jeans, without their pattern"""
    body = Image.open(os.path.join(ROOT, "rocketbox", "Delivery_Male_01", "m112_body_color.tga")).convert("RGB").resize((N, N), Image.LANCZOS)
    grey = ImageOps.grayscale(body).filter(ImageFilter.GaussianBlur(9))
    return ImageOps.autocontrast(grey, cutoff=12).point(lambda v: 165 + int(v * 90 / 255))


def cloth(color, seed, shade, low=215):
    out = Image.new("RGB", (N, N), color)
    for mask in (noise(seed, 14, 205, 255), noise(seed + 1, 1.2, 225, 255), weave(low), shade):
        out = ImageChops.multiply(out, Image.merge("RGB", (mask, mask, mask)))
    return out


def save(name, color, height=None):
    made = os.path.join(ROOT, "made")
    color.save(os.path.join(made, f"Wear_{name}_color.png"))
    if height:
        height.save(os.path.join(made, f"Wear_{name}_height.png"))


FRONT = (0.325, 0.475, 0.675, 0.79)
BACK = (0.325, 0.0, 0.675, 0.475)
SLEEVES = [(0.0, 0.41, 0.31, 0.84), (0.69, 0.41, 1.0, 0.84)]


def quilts(box, every, seed):
    """Puffed rows between seams"""
    dice = random.Random(seed)
    x0, y0, x1, y1 = [at(v) for v in box]
    out = Image.new("L", (N, N), 128)
    draw = ImageDraw.Draw(out)
    step = at(every)
    for y in range(y0, y1):
        share = ((y - y0) % step) / step
        draw.line([(x0, y), (x1, y)], fill=int(70 + 185 * (1 - abs(2 * share - 1) ** 2.6)))
    for _ in range(260): # small wrinkles that begin at the seams
        x = dice.randrange(x0, max(x0 + 1, x1))
        y = y0 + round(dice.randrange(0, y1 - y0) / step) * step
        long = dice.randrange(8, 30)
        draw.line([(x, y - long), (x + dice.randrange(-4, 5), y + long)], fill=dice.randrange(60, 120), width=2)
    return out, (x0, y0, x1, y1)


def jacket(shade):
    height = Image.new("L", (N, N), 128)
    for i, box in enumerate([FRONT, BACK] + SLEEVES):
        rows, area = quilts(box, 0.062, i + 5)
        height.paste(rows.crop(area), area[:2])
    height = height.filter(ImageFilter.GaussianBlur(1.8))
    dark = height.point(lambda v: 118 + int(min(255, v * 1.05) * 137 / 255))
    color = ImageChops.multiply(cloth((66, 82, 104), 1, shade, 232), Image.merge("RGB", (dark, dark, dark)))
    draw = ImageDraw.Draw(color)
    lift = ImageDraw.Draw(height)
    middle, top, bottom = at(0.5), at(0.475), at(0.79)
    draw.rectangle([middle - 13, top, middle + 13, bottom], fill=(34, 42, 54)) # the flap over the zip
    draw.rectangle([middle - 4, top, middle + 3, bottom], fill=(120, 122, 126))
    for y in range(top, bottom, 5):
        draw.line([(middle - 4, y), (middle + 3, y)], fill=(48, 50, 54))
    lift.rectangle([middle - 13, top, middle + 13, bottom], fill=205)
    lift.rectangle([middle - 5, top, middle + 4, bottom], fill=150)
    for side in (-1, 1): # pockets
        x = middle + side * at(0.085)
        draw.line([(x - side * 24, at(0.705)), (x + side * 26, at(0.735))], fill=(22, 27, 36), width=7)
        lift.line([(x - side * 24, at(0.705)), (x + side * 26, at(0.735))], fill=50, width=7)
    for box in (FRONT, BACK): # an orange stripe across the shoulders
        y = at(box[1] + 0.105)
        if box is BACK:
            y = at(0.19)
        draw.rectangle([at(box[0]), y, at(box[2]), y + 11], fill=(176, 84, 26))
    for box in SLEEVES: # the cuffs
        draw.rectangle([at(box[0]), at(0.782), at(box[2]), at(box[3])], fill=(30, 36, 46))
    save("jacket", color, height)


def coat(shade):
    color = cloth((44, 52, 82), 20, shade, 190)
    draw = ImageDraw.Draw(color)
    middle = at(0.5)
    draw.line([(middle + 26, at(0.475)), (middle + 26, at(0.79))], fill=(16, 19, 32), width=3)
    for y in range(6): # two rows of brass
        for side in (-1, 1):
            x, up = middle + side * 30, at(0.52 + y * 0.047)
            draw.ellipse([x - 7, up - 7, x + 7, up + 7], fill=(188, 146, 54), outline=(80, 58, 18), width=2)
            draw.ellipse([x - 3, up - 4, x + 1, up], fill=(238, 208, 130))
    draw.rectangle([at(FRONT[0]), at(0.745), at(FRONT[2]), at(0.768)], fill=(26, 24, 26)) # the belt
    draw.rectangle([middle - 16, at(0.741), middle + 16, at(0.772)], outline=(196, 158, 70), width=5)
    for box in SLEEVES:
        for i, y in enumerate((0.765, 0.783)):
            draw.rectangle([at(box[0]), at(y), at(box[2]), at(y) + 6], fill=(180, 140, 54))
    save("coat", color)


def trousers(shade):
    color = cloth((96, 92, 78), 30, shade, 222)
    height = noise(31, 5, 90, 165)
    draw = ImageDraw.Draw(color)
    lift = ImageDraw.Draw(height)
    for x0, x1 in ((0.0, 0.305), (0.695, 1.0)):
        for y in (0.2, 0.31): # worn knees and cuffs
            draw.line([(at(x0), at(y)), (at(x1), at(y))], fill=(48, 46, 38), width=3)
            lift.line([(at(x0), at(y)), (at(x1), at(y))], fill=40, width=4)
        draw.rectangle([at(x0), at(0.355), at(x1), at(0.42)], fill=(38, 38, 36))
        x = at((x0 + x1) / 2)
        draw.rectangle([x - 34, at(0.105), x + 34, at(0.17)], outline=(48, 46, 38), width=3)
        lift.rectangle([x - 34, at(0.105), x + 34, at(0.17)], fill=175)
    save("trousers", color, height.filter(ImageFilter.GaussianBlur(1.2)))


def vest(shade):
    color = cloth((74, 80, 58), 40, shade, 200)
    height = Image.new("L", (N, N), 120)
    draw = ImageDraw.Draw(color)
    lift = ImageDraw.Draw(height)
    for y in range(at(0.06), at(0.79), 26): # rows of straps
        draw.rectangle([at(0.325), y, at(0.675), y + 13], fill=(56, 61, 43))
        lift.rectangle([at(0.325), y, at(0.675), y + 13], fill=190)
        for x in range(at(0.33), at(0.675), 27):
            draw.line([(x, y), (x, y + 13)], fill=(34, 37, 26), width=2)
            lift.line([(x, y), (x, y + 13)], fill=90, width=3)
    save("vest", color, height.filter(ImageFilter.GaussianBlur(0.8)))


def gloves():
    flat = Image.new("L", (N, N), 235)
    color = cloth((58, 44, 32), 50, flat, 236)
    save("gloves", color, noise(51, 2.2, 90, 165))


def scarf():
    flat = Image.new("L", (N, N), 240)
    color = cloth((132, 38, 32), 60, flat, 170)
    height = Image.new("L", (N, N), 120)
    lift = ImageDraw.Draw(height)
    draw = ImageDraw.Draw(color)
    for x in range(0, N, 16): # knitted
        lift.line([(x, 0), (x, N)], fill=230, width=9)
    for y in range(0, N, 12):
        lift.line([(0, y), (N, y)], fill=70, width=3)
    for y in range(0, N, 170):
        draw.rectangle([0, y, N, y + 26], fill=(196, 184, 160))
    save("scarf", color, height.filter(ImageFilter.GaussianBlur(1.6)))


def under():
    """The body itself: an undershirt, shorts and woolen socks. Skin like that of the hands"""
    flat = Image.new("L", (N, N), 240)
    color = Image.new("RGB", (N, N), (196, 142, 114))
    for mask in (noise(71, 20, 222, 255), noise(72, 3, 236, 255), noise(73, 0.8, 240, 255)):
        color = ImageChops.multiply(color, Image.merge("RGB", (mask, mask, mask)))
    height = noise(74, 1.5, 124, 132)
    shirt = cloth((206, 203, 192), 75, noise(76, 9, 205, 255), 226)
    shorts = cloth((62, 68, 78), 77, noise(78, 9, 205, 255), 222)
    socks = cloth((112, 108, 98), 79, flat, 180)
    weft = noise(80, 1.0, 90, 165)
    draw = ImageDraw.Draw(color)

    def lay(piece, box, hems=()):
        area = tuple(at(v) for v in box)
        color.paste(piece.crop(area), area[:2])
        height.paste(weft.crop(area), area[:2])
        for y in hems:
            draw.line([(area[0], at(y)), (area[2], at(y))], fill=tuple(int(c * 0.72) for c in piece.getpixel((area[0] + 5, at(y)))), width=3)

    lay(shirt, (0.32, 0.0, 0.68, 0.8))
    for x0, x1 in ((0.0, 0.31), (0.69, 1.0)):
        lay(shirt, (x0, 0.405, x1, 0.545), (0.532,))
        lay(shorts, (x0, 0.0, x1, 0.175), (0.02, 0.163))
        lay(socks, (x0, 0.33, x1, 0.405), (0.336,))
    lay(socks, (0.2, 0.795, 0.8, 1.0))
    lay(socks, (0.2, 0.7, 0.32, 0.8))
    lay(socks, (0.68, 0.7, 0.8, 0.8))
    save("under", color, height)


def hair():
    """Short and dark, combed back from a high forehead"""
    dice = random.Random(90)
    face = Image.open(os.path.join(ROOT, "rocketbox", "Delivery_Male_01", "m112_head_color.tga")).convert("RGB").resize((N, N), Image.LANCZOS)
    skin = face.crop((at(0.47), at(0.2), at(0.53), at(0.225))).resize((1, 1), Image.BOX).getpixel((0, 0))
    color = Image.new("RGB", (N, N), skin)
    grain = noise(91, 2, 225, 255)
    color = ImageChops.multiply(color, Image.merge("RGB", (grain, grain, grain)))
    height = Image.new("L", (N, N), 110)
    draw, lift = ImageDraw.Draw(color), ImageDraw.Draw(height)

    def begins(x): # the hairline over the forehead
        far = abs(x / N - 0.5)
        return 0.163 if far < 0.05 else 0.163 + (far - 0.05) * 0.2 if far < 0.12 else 0.177 + (far - 0.12) * 2.6 if far < 0.24 else 1.0

    for turn in range(2): # first the dark below, then single strands
        for _ in range(30000 if turn else 16000):
            x, y = dice.randrange(N), dice.randrange(at(0.4))
            long, lean = dice.randrange(16, 44), dice.randrange(-9, 10)
            if y > at(begins(x)) - long + dice.randrange(-14, 22):
                continue
            light = dice.choice((26, 34, 44, 60, 84)) if turn else dice.randrange(16, 26)
            draw.line([(x, y), (x + lean, y + long)], fill=(light, int(light * 0.74), int(light * 0.56)), width=2 if turn else 5)
            lift.line([(x, y), (x + lean, y + long)], fill=dice.randrange(60, 200), width=2)
    save("hair", color, height.filter(ImageFilter.GaussianBlur(0.8)))
    # The head without any trace of the hat at its edge
    brim = [(0, 0.372), (0.17, 0.375), (0.215, 0.335), (0.285, 0.325), (0.335, 0.225), (0.4, 0.2), (0.5, 0.18), (0.6, 0.2), (0.665, 0.225), (0.715, 0.325), (0.785, 0.335), (0.83, 0.375), (1, 0.372)]
    mask = Image.new("L", (N, N))
    ImageDraw.Draw(mask).polygon([(0, 0)] + [(at(x), at(y + 0.014)) for x, y in brim] + [(N, 0)], fill=255)
    save("head", Image.composite(color, face, mask.filter(ImageFilter.GaussianBlur(4))))


shade = folds()
under()
hair()
jacket(shade)
coat(shade)
trousers(shade)
vest(shade)
gloves()
scarf()
