"""Pictures for the survivor's body and clothes, from those of MakeHuman in
packs/makehuman, saved in packs/made. Then pack them with
godot --headless --path . -s res://tools/bake_people.gd -- textures Own_
"""
import os
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "packs")
SETS = os.path.join(ROOT, "makehuman")
SYSTEM = "makehuman_system_assets/"
SUIT = SYSTEM + "clothes/male_casualsuit0"


def read(path, size, mode="RGB"):
    image = Image.open(os.path.join(SETS, path))
    if mode == "RGB" and image.mode in ("RGBA", "LA", "P"):
        image = image.convert("RGBA").convert("RGB")
    return image.convert(mode).resize((size, size), Image.LANCZOS)


def save(piece, color, bumps=None):
    color.save(os.path.join(ROOT, "made", "Own_%s_color.png" % piece))
    if bumps:
        bumps.save(os.path.join(ROOT, "made", "Own_%s_normal.png" % piece))


def bumps(path, size):
    """MakeHuman's normal maps point the way Godot wants them (green is up)."""
    return read(path, size)


def shade(image, dark, light, mid=None):
    """Its light and dark between two colors"""
    grey = ImageOps.autocontrast(image.convert("L"), cutoff=1)
    return ImageOps.colorize(grey, dark, light, mid)


def plaid(size, ground, dark, line):
    """A red lumberjack's cloth"""
    n = 116 # of the pattern
    tile = Image.new("RGB", (n, n), ground)
    for flip in range(2):
        band = Image.new("L", (n, n), 0)
        draw = ImageDraw.Draw(band)
        draw.rectangle((10, 0, 48, n), fill=150)
        draw.rectangle((78, 0, 84, n), fill=120)
        if flip:
            band = band.rotate(90)
        tile = Image.composite(Image.new("RGB", (n, n), dark), tile, band)
        thin = Image.new("L", (n, n), 0)
        ImageDraw.Draw(thin).rectangle((62, 0, 64, n), fill=120)
        if flip:
            thin = thin.rotate(90)
        tile = Image.composite(Image.new("RGB", (n, n), line), tile, thin)
    out = Image.new("RGB", (size, size))
    for x in range(0, size, n):
        for y in range(0, size, n):
            out.paste(tile, (x, y))
    return out


def weave(size, strength, seed_blur=0.7):
    grain = Image.effect_noise((size, size), strength).filter(ImageFilter.GaussianBlur(seed_blur))
    return Image.merge("RGB", [grain.point(lambda v: min(255, int(v * 2)))] * 3)


def main():
    os.makedirs(os.path.join(ROOT, "made"), exist_ok=True)
    # Skin: weathered, with dirt, and short hair where the beard grows
    skin = read(SYSTEM + "skins/middleage_caucasian_male/middleage_lightskinned_male_diffuse.png", 2048)
    skin = ImageEnhance.Color(skin).enhance(0.92)
    skin = ImageChops.multiply(skin, Image.new("RGB", skin.size, (232, 222, 216)))
    dirt = Image.effect_noise((40, 40), 120).resize(skin.size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(14))
    skin = Image.composite(ImageChops.multiply(skin, Image.new("RGB", skin.size, (176, 158, 140))), skin, dirt.point(lambda v: max(0, min(120, (v - 150) * 3))))
    save("skin", skin)
    leather = shade(skin, (20, 17, 14), (74, 60, 46))
    save("gloves", ImageChops.multiply(leather, weave(2048, 24)).resize((1024, 1024), Image.LANCZOS))
    eyes = read(SYSTEM + "eyes/materials/bluegreen_eye.png", 512, "RGBA")
    calm = ImageEnhance.Brightness(ImageEnhance.Color(eyes.convert("RGB")).enhance(0.45)).enhance(0.85)
    calm.putalpha(eyes.getchannel("A"))
    save("eyes", calm)
    for piece, path, size, dark, light in [
        ("brows", SYSTEM + "eyebrows/eyebrow001/eyebrow001.png", 512, (40, 29, 22), (96, 70, 52)),
        ("lashes", SYSTEM + "eyelashes/eyelashes01/eyelashes01.png", 512, (8, 6, 5), (30, 22, 18)),
        ("beard", "bodyparts06/clothes/elvs_scruffy_beard1/elvs_beard1_longscruffy3_diffuse.png", 1024, (16, 11, 8), (92, 66, 48)),
        ("hair", SYSTEM + "hair/short02/short02_diffuse.png", 1024, (14, 10, 8), (96, 70, 52)),
    ]:
        whole = read(path, size, "RGBA")
        out = shade(whole.convert("RGB"), dark, light)
        out.putalpha(whole.getchannel("A"))
        save(piece, out)
    # What lies on the skin
    shirt = read(SUIT + "6/male_casualsuit06_diffuse.png", 2048)
    for box in [(400, 240, 600, 335), (900, 250, 1290, 415), (1490, 310, 1545, 370)]: # without the print
        ImageDraw.Draw(shirt).rectangle(box, fill=(207, 207, 207))
    shirt = ImageChops.multiply(shirt, Image.new("RGB", shirt.size, (186, 184, 178)))
    save("under_top", ImageChops.multiply(shirt, weave(2048, 18)), bumps(SUIT + "6/male_casualsuit06_normal.png", 2048))
    trunks = read("pants03/clothes/mindfront_male_swimming_trunks_01/M_Swimming_trunks_01.png", 1024).filter(ImageFilter.MedianFilter(5))
    save("under_legs", shade(trunks, (18, 21, 28), (62, 70, 86)), bumps("pants03/clothes/mindfront_male_swimming_trunks_01/M_Swimming_trunks_01_NRM.png", 1024))
    save("under_feet", ImageChops.multiply(Image.new("RGB", (512, 512), (122, 118, 112)), weave(512, 30)))
    # The plaid shirt keeps its seams, folds and buttons
    suit = read(SUIT + "3/male_casualsuit03_diffuse.png", 2048)
    folds = read(SUIT + "3/male_casualsuit03_ao.png", 2048, "L")
    cloth = ImageChops.multiply(plaid(2048, (164, 30, 26), (24, 16, 18), (196, 160, 120)), weave(2048, 26))
    cloth = ImageChops.multiply(cloth, Image.merge("RGB", [folds.point(lambda v: 70 + v * 185 // 255)] * 3))
    save("shirt", cloth, bumps(SUIT + "3/male_casualsuit03_normal.png", 2048))
    jeans = ImageEnhance.Color(suit).enhance(0.72)
    jeans = ImageChops.multiply(jeans, Image.merge("RGB", [folds.point(lambda v: 60 + v * 160 // 255)] * 3))
    save("jeans", jeans, bumps(SUIT + "3/male_casualsuit03_normal.png", 2048))
    boots = read("shoes03/clothes/mindfront_shoes_biker_boots_male/Shoes_Biker_Boots.png", 1024)
    boots = boots.point([min(255, int(v * 1.5) + 4) for v in range(256)] + [min(255, int(v * 1.25) + 3) for v in range(256)] + [min(255, int(v * 1.05) + 2) for v in range(256)])
    save("boots", boots, bumps("shoes03/clothes/mindfront_shoes_biker_boots_male/Shoes_Biker_Boots_NRM.png", 1024))
    hat = read("hats03/clothes/mindfront_knitted_hat_01/Knitted_Hat_01.png", 1024)
    save("hat", shade(hat, (10, 10, 9), (74, 74, 66)), bumps("hats03/clothes/mindfront_knitted_hat_01/Knitted_Hat_01_NRM.png", 1024))
    # Warm clothes
    jacket = read(SUIT + "5/male_casualsuit05_diffuse.png", 2048)
    ao = read(SUIT + "5/male_casualsuit05_ao.png", 2048, "L")
    jacket = ImageChops.multiply(jacket.point(lambda v: min(255, int(v * 1.12))), Image.new("RGB", jacket.size, (232, 236, 196)))
    jacket = ImageChops.multiply(jacket, Image.merge("RGB", [ao.point(lambda v: 70 + v * 185 // 255)] * 3))
    save("jacket", ImageChops.multiply(jacket, weave(2048, 22)), bumps(SUIT + "5/male_casualsuit05_normal.png", 2048))
    thick = read("pants02/clothes/mindfront_male_trousers_2/M_Trousers_02.png", 1024)
    save("trousers", ImageChops.multiply(shade(thick.filter(ImageFilter.GaussianBlur(1)), (66, 58, 44), (92, 82, 64)), weave(1024, 26)), bumps("pants02/clothes/mindfront_male_trousers_2/M_Trousers_02_NRM.png", 1024))
    coat = read("shirts02/clothes/mindfront_cardigan_long_open_front/F_Cardigan_Long_Open_Front.png", 2048)
    save("coat", shade(coat, (12, 15, 26), (40, 48, 70)), bumps("shirts02/clothes/mindfront_cardigan_long_open_front/F_Cardigan_Long_Open_Front_NRM.png", 2048))


main()
