"""FALANTES DO TRIO GOIANO (30/12): desenho do sub de 12" e do 6x9 vistos de cima. Tudo feito aqui.
Sai em imagens/som/: *_cor.webp (cor), *_orm.webp (sombra, aspereza, metal) e *_n.webp (relevo). Uso: python3 ferramentas/falante_arte.py"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 2
F = lambda t: ImageFont.truetype("fontes/Rajdhani-Bold.ttf", t)


class Peca:
    """camadas: cor, aspereza, metal e altura (pro relevo), num quadro w x h; r = 1 é a beirada"""

    def __init__(s, w, h):
        s.w, s.h = w * S, h * S
        y, x = np.mgrid[0:s.h, 0:s.w].astype(np.float32)
        s.x, s.y = (x - s.w / 2) / (s.w / 2), (y - s.h / 2) / (s.h / 2)
        s.r, s.a = np.hypot(s.x, s.y), np.arctan2(s.y, s.x)
        s.cor = np.zeros((s.h, s.w, 3), np.float32)
        s.asp = np.full((s.h, s.w), .6, np.float32)
        s.met = np.zeros((s.h, s.w), np.float32)
        s.alt = np.zeros((s.h, s.w), np.float32)
        s.ao = np.ones((s.h, s.w), np.float32)

    def anel(s, r0, r1, cor, asp, met=0.0):
        k = (s.r >= r0) & (s.r < r1)
        s.cor[k] = cor if not callable(cor) else cor(s)[k]
        s.asp[k], s.met[k] = asp, met
        return k

    def mascara(s, im, cor, asp, met, alt):
        """im: imagem L do tamanho do quadro"""
        m = np.asarray(im, np.float32)[..., None] / 255
        s.cor = s.cor * (1 - m) + np.array(cor, np.float32) * m
        m = m[..., 0]
        s.asp, s.met = s.asp * (1 - m) + asp * m, s.met * (1 - m) + met * m
        s.alt += alt * m

    def letreiro(s, txt, raio, tam, meio, cor, alt=1.2, asp=.45, baixo=False):
        """texto em volta, no raio dado; meio = ângulo do centro (graus, -90 = em cima)"""
        im = Image.new("L", (s.w, s.h), 0)
        f = F(int(tam * S))
        larg = [f.getlength(c) for c in txt]
        R = raio * s.w / 2
        esp = 1.10
        total = sum(larg) * esp / R
        a = math.radians(meio) - (total / 2 if not baixo else -total / 2)
        for c, l in zip(txt, larg):
            passo = l * esp / R
            a += (passo / 2) * (1 if not baixo else -1)
            q = Image.new("L", (int(tam * S * 2), int(tam * S * 2)), 0)
            ImageDraw.Draw(q).text((q.width / 2, q.height / 2), c, font=f, fill=255, anchor="mm")
            q = q.rotate(-math.degrees(a) - 90 + (180 if baixo else 0), Image.BICUBIC)
            px, py = s.w / 2 + math.cos(a) * R, s.h / 2 + math.sin(a) * R * s.h / s.w
            im.paste(255, (int(px - q.width / 2), int(py - q.height / 2)), q)
            a += (passo / 2) * (1 if not baixo else -1)
        s.mascara(im, cor, asp, 0.0, alt)

    def salva(s, nome):
        t = (s.w // S, s.h // S)
        red = lambda a: np.asarray(Image.fromarray(a.astype(np.float32), "F").resize(t, Image.LANCZOS))
        c = Image.fromarray(s.cor.clip(0, 255).astype(np.uint8)).resize(t, Image.LANCZOS)
        c.save("imagens/som/%s_cor.webp" % nome, quality=92, method=6)
        o = np.stack([red(s.ao), red(s.asp), red(s.met)], -1).clip(0, 1) * 255
        Image.fromarray(o.astype(np.uint8)).save("imagens/som/%s_orm.webp" % nome, quality=90, method=6)
        h = red(np.asarray(Image.fromarray(s.alt, "F").filter(ImageFilter.GaussianBlur(1.6)) if False else s.alt))
        gx, gy = np.gradient(h, axis=1), np.gradient(h, axis=0)
        n = np.stack([-gx, gy, np.ones_like(gx)], -1)
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save("imagens/som/%s_n.webp" % nome, quality=94, method=6)


def trama(s, passo):
    """fibra de carbono: quadradinhos em diagonal"""
    u = ((s.x + s.y) * s.w / 2 / passo)
    v = ((s.x - s.y) * s.w / 2 / passo)
    q = (np.floor(u) + np.floor(v)) % 2
    brilho = np.where(q > 0, np.abs(np.mod(u, 1) - .5), np.abs(np.mod(v, 1) - .5))
    return 1 - brilho * 1.5


def parafusos(s, n, raio, r, giro=0.0):
    im = Image.new("L", (s.w, s.h), 0)
    furo = Image.new("L", (s.w, s.h), 0)
    d, e = ImageDraw.Draw(im), ImageDraw.Draw(furo)
    for k in range(n):
        a = 2 * math.pi * (k + giro) / n
        x, y, q = s.w / 2 + math.cos(a) * raio * s.w / 2, s.h / 2 + math.sin(a) * raio * s.h / 2, r * s.w / 2
        d.ellipse([x - q, y - q, x + q, y + q], fill=255)
        e.polygon([(x + math.cos(b) * q * .52, y + math.sin(b) * q * .52) for b in np.linspace(0, 2 * math.pi, 7)], fill=255)
    s.mascara(im, (176, 178, 184), .28, 1.0, 5.0)
    s.mascara(furo, (14, 14, 15), .7, 0.3, -7.0)


def logo(s, larg, alt=1.5):
    L = Image.open("imagens/logo_drops_parede.png").convert("RGBA")
    L = L.crop(L.getchannel("A").getbbox())
    w = int(larg * s.w)
    L = L.resize((w, int(w * L.height / L.width)), Image.LANCZOS)
    c = Image.new("RGBA", (s.w, s.h), (0, 0, 0, 0))
    c.paste(L, ((s.w - L.width) // 2, (s.h - L.height) // 2), L)
    a = np.asarray(c, np.float32)
    m = a[..., 3:] / 255
    s.cor = s.cor * (1 - m) + a[..., :3] * m
    s.asp = s.asp * (1 - m[..., 0]) + .32 * m[..., 0]
    s.alt += alt * m[..., 0]


D_FORA = [(127, 577), (131, 597), (150, 628), (376, 527), (475, 293), (365, 124), (191, 82), (137, 104), (212, 210)]      # cantos do D da logo da Drops
D_FURO = [(296, 180), (362, 300), (312, 445), (228, 502)]


def letra_d(s, larg, alt=2.0):
    """o D da logo da Drops, sozinho: letra branca com a volta amarela"""
    from shapely.geometry import Polygon
    p = Polygon(D_FORA, [D_FURO])
    cx, cy = p.envelope.centroid.coords[0]
    e = larg * s.w / 348
    pt = lambda L: [(s.w / 2 + (x - cx) * e, s.h / 2 + (y - cy) * e) for x, y in L]
    for q, cor in ((Polygon(D_FORA).buffer(42, join_style=2, mitre_limit=2.2), (255, 200, 0)), (p, (246, 246, 246))):
        im = Image.new("L", (s.w, s.h), 0)
        d = ImageDraw.Draw(im)
        d.polygon(pt(q.exterior.coords), fill=255)
        for f in q.interiors:
            d.polygon(pt(f.coords), fill=0)
        s.mascara(im, cor, .3, 0.0, alt)


def sub():
    s = Peca(1024, 1024)
    s.anel(0.915, 1.2, (30, 31, 34), .34, .9)                     # aro de alumínio preto
    k = s.anel(0.925, 0.932, (255, 176, 0), .4)                    # filete amarelo
    k = s.anel(0.985, 1.2, (92, 94, 100), .25, 1.0)                 # quina polida
    parafusos(s, 8, .957, .022)
    k = s.anel(0.70, 0.915, (13, 13, 14), .62)                      # borda de borracha
    s.alt[k] += (np.sin((s.r[k] - .70) / .215 * math.pi * 2) * 1.2)
    k = (s.r < .70)                                                 # cone liso acetinado, uma peça só com o miolo
    s.cor[k] = (20, 20, 22)
    s.asp[k], s.met[k] = .30, 0.0
    s.anel(0.69, 0.705, (7, 7, 8), .8)                               # emenda com a borda
    s.anel(0.435, 0.450, (9, 9, 10), .5)                             # volta do miolo
    letra_d(s, .20)
    s.ao = np.clip(np.where(s.r < .70, .55 + .45 * np.abs(s.r - .44) / .26, 1), .5, 1).astype(np.float32)
    s.ao[s.r < .42] = 1
    s.salva("sub")


def oval():
    s = Peca(768, 536)
    s.anel(0.90, 1.3, (30, 31, 34), .34, .9)
    s.anel(0.905, 0.915, (255, 60, 20), .4)
    s.anel(0.975, 1.3, (84, 86, 92), .25, 1.0)
    parafusos(s, 4, .945, .024, .5)
    k = s.anel(0.77, 0.90, (15, 15, 16), .7)                        # borda sanfonada de tecido
    s.alt[k] += np.sin((s.r[k] - .77) / .13 * math.pi * 6) * 2.2
    k = (s.r < .77) & (s.r >= .0)                                   # cone de papel com nervuras
    s.cor[k] = np.array([[30, 30, 32]]) + 9 * np.sin(s.r[k] * 60)[:, None]
    s.asp[k] = .78
    s.alt[k] += np.sin(s.r[k] * 60) * 1.1
    s.ao = np.clip(.45 + .75 * s.r, .45, 1).astype(np.float32)
    s.salva("oval")


if __name__ == "__main__":
    sub()
    oval()
