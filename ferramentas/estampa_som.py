"""ESTAMPA DO TRIO GOIANO (30/12): o adesivo colorido que vai atrás dos falantes e a arte grande de dentro da tampa. Tudo desenhado aqui.
Uma de cada por cor de tábua (Dados.SOM_TABUAS).
Uso: python3 ferramentas/estampa_som.py  ->  imagens/som/estampa_<cor>.webp e tampa_<cor>.webp"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

os.makedirs("imagens/som", exist_ok=True)


# faixas do degradê, cores das labaredas (2 escuras, 1 clara, 1 forte) e dos respingos
ESTAMPAS = {
    "fogo": ([(70, 8, 120), (170, 10, 70), (226, 28, 16), (255, 120, 0), (255, 205, 20), (226, 28, 16), (70, 8, 120)], (255, 214, 30), (120, 0, 150), (14, 6, 20)),
    "azul": ([(6, 14, 70), (10, 40, 170), (0, 110, 235), (0, 200, 255), (150, 245, 255), (0, 110, 235), (6, 14, 70)], (170, 250, 255), (70, 20, 200), (4, 6, 22)),
    "verde": ([(4, 40, 20), (6, 110, 40), (40, 190, 30), (150, 235, 20), (235, 255, 60), (40, 190, 30), (4, 40, 20)], (240, 255, 90), (0, 120, 90), (4, 14, 8)),
    "rosa": ([(50, 6, 110), (120, 10, 190), (215, 20, 200), (255, 60, 160), (255, 170, 215), (215, 20, 200), (50, 6, 110)], (255, 190, 235), (30, 30, 210), (16, 4, 26)),
    "drops": ([(20, 20, 22), (90, 66, 0), (235, 170, 0), (255, 208, 12), (255, 236, 130), (235, 170, 0), (20, 20, 22)], (255, 255, 255), (60, 60, 64), (8, 8, 9)),
}
LISAS = {"preto": (13, 13, 14), "branco": (228, 228, 226), "mdf": (166, 124, 80)}


def liso(q, w, h):
    """tábua de uma cor só; o MDF cru leva a fibra e o encardido da madeira"""
    v = np.ones((h, w, 3)) * np.array(LISAS[q], float)
    if q == "mdf":
        n = Image.fromarray((rng.random((h, w)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.1))
        g = Image.fromarray((rng.random((h // 8, w // 8)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(9))
        v *= (1 + (np.asarray(n) / 255. - .5) * .55 + (np.asarray(g) / 255. - .5) * .22)[..., None]
    return Image.fromarray(v.clip(0, 255).astype(np.uint8))


def fundo(q, w, h):
    """degradê com fogo e respingo na cor pedida"""
    if q in LISAS:
        return liso(q, w, h)
    faixas, clara, forte, escura = ESTAMPAS[q]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    t = (x / w + .35 * np.sin(y / h * 5 + x / w * 7) * .5 + .15 * np.sin(x / w * 23 + y / h * 9)) % 1.0
    cs = np.array(faixas, float)
    p = t * (len(cs) - 1)
    i = p.astype(int).clip(0, len(cs) - 2)
    a = cs[i] + (cs[i + 1] - cs[i]) * (p - i)[..., None]
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8)).convert("RGB")
    d = ImageDraw.Draw(im)
    for _ in range(int(w * h / 9000)):                       # labaredas pretas e amarelas
        cx, cy, r = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(24, 78)
        ang = rng.uniform(0, 6.28)
        P = []
        for k in range(26):
            f = k / 25
            q = ang + f * 2.2
            L = r * (1 + f * 1.1)
            P.append((cx + math.cos(q) * L, cy + math.sin(q) * L * .6))
        for k in range(25, -1, -1):
            f = k / 25
            q = ang + f * 2.2
            L = r * (1 + f * 1.1) - (1 - f) * r * .42 - 1
            P.append((cx + math.cos(q) * L, cy + math.sin(q) * L * .6))
        d.polygon(P, fill=[escura, escura, clara, forte][rng.integers(4)])
    for _ in range(int(w * h / 1600)):                       # respingos
        cx, cy, r = rng.uniform(0, w), rng.uniform(0, h), abs(rng.normal(0, 3)) + .8
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=[(255, 245, 225), escura, clara][rng.integers(3)])
    return im.filter(ImageFilter.SMOOTH)


def tampa(q):
    """dentro da tampa: a arte grande com a logo da Drops"""
    W, H = 1280, 512
    im = fundo(q, W, H)
    if q not in LISAS:
        v = np.asarray(im).astype(float)
        yy, xx = np.mgrid[0:H, 0:W]
        v *= (1 - .55 * np.exp(-(((xx - W / 2) / 430) ** 2 + ((yy - H / 2) / 170) ** 2)))[..., None]
        im = Image.fromarray(v.astype(np.uint8))
    L = Image.open("imagens/logo_drops_parede.png").convert("RGBA")
    L = L.crop(L.getchannel("A").getbbox())
    k = min(760 / L.width, 400 / L.height)
    L = L.resize((int(L.width * k), int(L.height * k)), Image.LANCZOS)
    som = Image.new("RGBA", im.size, (0, 0, 0, 0))
    som.paste((0, 0, 0, 255), ((W - L.width) // 2 + 8, (H - L.height) // 2 + 10), L)
    im = Image.alpha_composite(im.convert("RGBA"), som.filter(ImageFilter.GaussianBlur(9)))
    im.alpha_composite(L, ((W - L.width) // 2, (H - L.height) // 2))
    return im.convert("RGB")


for q in list(ESTAMPAS) + list(LISAS):
    rng = np.random.default_rng(41)
    fundo(q, *((1024, 512) if q in ESTAMPAS else (512, 256))).save("imagens/som/estampa_%s.webp" % q, quality=88, method=6)
    tampa(q).save("imagens/som/tampa_%s.webp" % q, quality=88, method=6)
