"""Shrinks the pictures of packs/rocketbox and turns people into zombies: pale
skin, clouded eyes, blood and dirt. Needs Pillow. Writes packs/made/*.png,
which tools/bake_people.gd packs into the game with the word "textures".
python tools/paint_people.py"""
import glob, os, random
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "packs")
ALIVE = ["Delivery_Male_01"]
# How each one of the dead looks: skin, and a color laid over the clothes, with its strength
DEAD = {
    "Male_Adult_05": ((176, 186, 172), (196, 214, 232), 0.55), # frozen: waits in the snow
    "Male_Adult_07": ((150, 160, 138), (120, 116, 104), 0.25),
    "Male_Adult_18": ((168, 150, 140), (150, 44, 26), 0.6), # runs: rusty red
    "Female_Adult_07": ((196, 200, 190), (226, 226, 218), 0.72), # screams: almost white
    "Female_Adult_09": ((156, 164, 146), (118, 112, 100), 0.25),
    "Female_Adult_12": ((146, 158, 140), (96, 100, 104), 0.25),
    "Fire_Male_06": ((140, 140, 128), (70, 62, 54), 0.5), # the strongest: burnt and dark
    "Military_Male_05": ((142, 156, 126), (74, 104, 44), 0.5), # climbs: green
    "Delivery_Male_01": ((158, 164, 148), (112, 100, 90), 0.3), # who one was before
}


def blotches(size, seed, share, soft=2):
    """White spots on black, about that share of the picture"""
    dice = random.Random(seed)
    out = Image.new("L", (64, 64))
    out.putdata([dice.randrange(256) for _ in range(64 * 64)])
    out = out.filter(ImageFilter.GaussianBlur(1.6)).resize((256, 256), Image.BICUBIC)
    fine = Image.new("L", (256, 256))
    fine.putdata([dice.randrange(256) for _ in range(256 * 256)])
    out = Image.blend(out, fine.filter(ImageFilter.GaussianBlur(1.0)), 0.4)
    out = ImageOps.autocontrast(out)
    order = sorted(out.getdata())
    edge = order[int(len(order) * (1 - share))]
    return out.point(lambda v: max(0, min(255, (v - edge) * 14))).resize((size, size), Image.BICUBIC).filter(ImageFilter.GaussianBlur(soft))


def lay(picture, color, mask, strength):
    """Multiplies a color into the picture where the mask is white"""
    over = ImageChops.multiply(picture, Image.new("RGB", picture.size, color))
    return Image.composite(over, picture, mask.point(lambda v: int(v * strength)))


def tint(picture, color, strength):
    grey = ImageOps.grayscale(picture)
    return Image.blend(picture, ImageOps.colorize(grey, (8, 8, 8), tuple(min(255, int(c * 1.25)) for c in color), mid=tuple(int(c * 0.62) for c in color)), strength)


def spot(size, at, wide, high, soft):
    mask = Image.new("L", (size, size))
    x, y = at[0] * size, at[1] * size
    ImageDraw.Draw(mask).ellipse([x - wide * size, y - high * size, x + wide * size, y + high * size], fill=255)
    return mask.filter(ImageFilter.GaussianBlur(soft * size))


def dead_head(picture, skin, seed):
    size = picture.size[0]
    out = ImageEnhance.Contrast(tint(picture, skin, 0.8)).enhance(1.12)
    veins = blotches(size, seed, 0.3, 5)
    out = lay(out, (150, 140, 160), veins, 0.6)
    for x in (0.427, 0.573):
        out = lay(out, (62, 44, 52), spot(size, (x, 0.283), 0.045, 0.034, 0.012), 0.85)
        out = lay(out, (120, 104, 112), spot(size, (x, 0.315), 0.05, 0.05, 0.02), 0.6)
    for x in (0.4, 0.6): # hollow cheeks
        out = lay(out, (110, 100, 100), spot(size, (x, 0.4), 0.035, 0.06, 0.02), 0.65)
    mouth = ImageChops.multiply(spot(size, (0.5, 0.45), 0.075, 0.085, 0.012), blotches(size, seed + 1, 0.62, 2))
    out = lay(out, (120, 18, 14), mouth, 0.95)
    out = lay(out, (70, 8, 8), spot(size, (0.5, 0.415), 0.04, 0.014, 0.006), 0.9)
    out = lay(out, (120, 22, 18), blotches(size, seed + 2, 0.06, 2), 0.85)
    # The eye itself: the iris nearly gone
    eye = spot(size, (0.262, 0.93), 0.06, 0.06, 0.01)
    pale = Image.blend(picture, Image.new("RGB", picture.size, (222, 226, 200)), 0.72)
    return Image.composite(pale, out, eye)


def dead_body(picture, cloth, strength, seed):
    size = picture.size[0]
    out = tint(ImageEnhance.Color(picture).enhance(0.6), cloth, strength)
    out = lay(out, (96, 84, 70), blotches(size, seed + 3, 0.34, 7), 0.7) # dirt
    out = lay(out, (110, 16, 12), blotches(size, seed + 4, 0.1, 2), 0.92) # blood
    return lay(out, (60, 10, 8), blotches(size, seed + 4, 0.05, 2), 0.8)


def main():
    made = os.path.join(ROOT, "made")
    os.makedirs(made, exist_ok=True)
    for seed, who in enumerate(sorted(DEAD)):
        for path in sorted(glob.glob(os.path.join(ROOT, "rocketbox", who, "*.tga"))):
            name = os.path.basename(path)
            part = name.split("_")[1]
            bumps = "_normal" in name
            size = 512 if part in ("opacity", "helmet") else 1024
            picture = Image.open(path)
            picture = picture.convert("RGBA" if part == "opacity" else "RGB").resize((size, size), Image.LANCZOS)
            kind = "normal" if bumps else "color"
            file = "Old_Self" if who in ALIVE else who
            if bumps:
                picture.save(os.path.join(made, f"{file}_{part}_normal.png"))
                if who in ALIVE:
                    picture.save(os.path.join(made, f"{who}_alive_{part}_normal.png"))
                continue
            if who in ALIVE:
                picture.save(os.path.join(made, f"{who}_alive_{part}_color.png"))
            skin, cloth, strength = DEAD[who]
            if part == "head":
                picture = dead_head(picture, skin, seed * 10)
            elif part == "opacity":
                alpha = picture.getchannel("A")
                picture = tint(picture.convert("RGB"), cloth, strength * 0.8)
                picture.putalpha(alpha)
            else:
                if who == "Female_Adult_07": # a dark jacket would hide her
                    picture = picture.point(lambda v: int(255 * (v / 255) ** 0.38))
                picture = dead_body(picture, cloth, strength, seed * 10)
            picture.save(os.path.join(made, f"{file}_{part}_color.png"))
        print(who)
    for who, name in (("Dog_GermanShepard_01", "Wolf"), ("Deer_Roe_Tabby_01", "Deer")):
        path = glob.glob(os.path.join(ROOT, "rocketbox", who, "*_color.tga"))[0]
        fur = Image.open(path).convert("RGB").resize((1024, 1024), Image.LANCZOS)
        if name == "Wolf": # grey, with a darker back
            fur = ImageEnhance.Color(fur).enhance(0.22).point(lambda v: min(255, int(22 + v * 0.95)))
        fur.save(os.path.join(made, f"{name}_fur_color.png"))
        bump = Image.open(path.replace("_color", "_bump")).convert("L").resize((1024, 1024), Image.LANCZOS)
        bump.save(os.path.join(made, f"{name}_fur_height.png"))


main()
