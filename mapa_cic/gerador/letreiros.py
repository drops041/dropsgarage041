"""testeiras, faixas, cavaletes e placas de transito das ruas reais. Nomes INVENTADOS (nenhuma loja de verdade).
atlas 2048 x 4096 em faixas de 128 ou 256 de altura, casa de 128 a 1024 de largura conforme a proporcao -> blocos/tex/real/letreiros.png"""
import os, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
PF = R + "/ferramentas/fontes/letreiros/"
FONTES = {k: PF + k + ".ttf" for k in ("archivo-black", "oswald", "permanent-marker", "passion-one", "alfa-slab-one", "righteous", "anton", "bangers", "lobster")}
AW, AH = 2048, 4096
PLACAS = []          # [x, y, w, h, proporcao, desenho]
_faixa, _y = {}, [0]          # altura -> [x livre, y]; proximo y vazio


def nova(prop, desenho, linhas=1):
    """reserva a casa e devolve o retangulo de uv (u0, v0, u1, v1), v pra baixo"""
    if prop < 1.6: linhas = 2
    h = 128 * linhas; w = next(q for q in (128, 256, 384, 512, 768, 1024) if q >= min(1024, prop * h * .88))
    f = _faixa.get(h)
    if f is None or f[0] + w > AW: f = _faixa[h] = [0, _y[0]]; _y[0] += h
    if f[1] + h > AH: raise SystemExit("atlas de letreiros cheio")
    x, y = f; f[0] += w; PLACAS.append((x, y, w, h, prop, desenho)); e = .7
    return ((x + e) / AW, (y + e) / AH, (x + w - e) / AW, (y + h - e) / AH)


def fonte(nome, t): return ImageFont.truetype(FONTES[nome], int(t))


def escreve(d, t, cx, cy, larg, alt, cor, nome="anton", sombra=None, contorno=None, borda=0):
    """texto centrado que cabe em larg x alt"""
    s = alt * 1.35; f = fonte(nome, s)
    b = d.textbbox((0, 0), t, font=f, stroke_width=borda); k = min(larg / max(1, b[2] - b[0]), alt / max(1, b[3] - b[1])); f = fonte(nome, max(6, s * k)); b = d.textbbox((0, 0), t, font=f, stroke_width=borda)
    x, y = cx - (b[0] + b[2]) / 2, cy - (b[1] + b[3]) / 2
    if sombra: d.text((x + alt * .045, y + alt * .05), t, font=f, fill=sombra, stroke_width=borda, stroke_fill=sombra)
    d.text((x, y), t, font=f, fill=cor, stroke_width=borda, stroke_fill=contorno or cor); return b[2] - b[0]


# ------------------------------------------------------------------ desenhinhos (feitos aqui, sem marca)
def icone(d, nome, x, y, t, a, b):
    """desenho dentro do quadrado (x, y, t). a = cor principal, b = cor de fundo/detalhe"""
    P = lambda *q: [(x + u * t, y + v * t) for u, v in q]; E = lambda u0, v0, u1, v1, c: d.ellipse([x + u0 * t, y + v0 * t, x + u1 * t, y + v1 * t], fill=c); L = lambda q, c, w: d.line(P(*q), fill=c, width=max(1, int(w * t)), joint="curve")
    if nome == "pao":
        E(.05, .28, .95, .78, a)
        for k in range(4): L([(.22 + k * .17, .36), (.3 + k * .17, .62)], b, .05)
    elif nome == "tesoura": L([(.2, .15), (.68, .7)], a, .08); L([(.8, .15), (.32, .7)], a, .08); E(.12, .64, .42, .94, a); E(.58, .64, .88, .94, a); E(.2, .72, .34, .86, b); E(.66, .72, .8, .86, b)
    elif nome == "cruz": d.polygon(P((.35, .08), (.65, .08), (.65, .35), (.92, .35), (.92, .65), (.65, .65), (.65, .92), (.35, .92), (.35, .65), (.08, .65), (.08, .35), (.35, .35)), fill=a)
    elif nome == "carro": d.polygon(P((.04, .66), (.06, .5), (.24, .45), (.36, .28), (.7, .28), (.84, .46), (.96, .5), (.96, .66)), fill=a); E(.16, .54, .36, .76, b); E(.66, .54, .86, .76, b); E(.2, .58, .32, .72, a); E(.7, .58, .82, .72, a)
    elif nome == "celular": d.rounded_rectangle([x + .28 * t, y + .06 * t, x + .72 * t, y + .94 * t], t * .07, fill=a); d.rectangle([x + .33 * t, y + .16 * t, x + .67 * t, y + .78 * t], fill=b); E(.46, .82, .54, .9, b)
    elif nome == "pizza":
        d.polygon(P((.08, .2), (.92, .2), (.5, .95)), fill=a); d.rounded_rectangle([x + .04 * t, y + .12 * t, x + .96 * t, y + .26 * t], t * .06, fill=b)
        for u, v in ((.35, .4), (.6, .38), (.48, .6)): E(u - .07, v - .07, u + .07, v + .07, (180, 30, 24))
    elif nome == "cabide": L([(.5, .3), (.5, .22), (.58, .14), (.48, .08), (.42, .14)], a, .05); L([(.5, .3), (.06, .72), (.94, .72), (.5, .3)], a, .06)
    elif nome == "fruta": E(.16, .3, .6, .82, a); E(.4, .3, .84, .82, a); L([(.5, .34), (.56, .1)], (70, 48, 30), .05); d.polygon(P((.56, .2), (.82, .08), (.72, .28)), fill=(60, 140, 50))
    elif nome == "boi": E(.22, .3, .78, .9, a); d.polygon(P((.26, .42), (.04, .2), (.1, .46)), fill=a); d.polygon(P((.74, .42), (.96, .2), (.9, .46)), fill=a); E(.34, .62, .66, .88, b); E(.4, .7, .47, .78, a); E(.53, .7, .6, .78, a)
    elif nome == "galinha": E(.2, .38, .78, .86, a); E(.58, .16, .86, .46, a); d.polygon(P((.84, .28), (.98, .33), (.84, .38)), fill=(240, 160, 30)); d.polygon(P((.62, .18), (.66, .04), (.72, .14), (.78, .03), (.82, .18)), fill=(214, 40, 34)); d.polygon(P((.24, .56), (.02, .26), (.14, .7)), fill=a)
    elif nome == "raio": d.polygon(P((.58, .04), (.2, .56), (.46, .56), (.36, .96), (.8, .4), (.52, .4)), fill=a)
    elif nome == "volante":
        E(.06, .06, .94, .94, a); E(.2, .2, .8, .8, b); E(.38, .38, .62, .62, a)
        for q in ((.16, .5), (.84, .5), (.5, .86)): L([(.5, .5), q], a, .1)
    elif nome == "copo": d.polygon(P((.26, .2), (.74, .2), (.66, .94), (.34, .94)), fill=a); L([(.56, .2), (.7, .02)], a, .05); d.rectangle([x + .3 * t, y + .34 * t, x + .7 * t, y + .44 * t], fill=b)
    elif nome == "chave": E(.06, .06, .44, .44, a); E(.17, .17, .33, .33, b); L([(.36, .36), (.92, .92)], a, .12); L([(.72, .72), (.84, .6)], a, .08)
    elif nome == "sorvete": d.polygon(P((.3, .5), (.7, .5), (.5, .97)), fill=(206, 150, 90)); E(.26, .16, .74, .6, a); E(.38, .02, .66, .3, b)
    elif nome == "casa": d.polygon(P((.04, .5), (.5, .1), (.96, .5)), fill=a); d.rectangle([x + .18 * t, y + .48 * t, x + .82 * t, y + .92 * t], fill=a); d.rectangle([x + .42 * t, y + .62 * t, x + .58 * t, y + .92 * t], fill=b)
    elif nome == "gas": d.rounded_rectangle([x + .2 * t, y + .3 * t, x + .8 * t, y + .94 * t], t * .16, fill=a); d.rectangle([x + .34 * t, y + .12 * t, x + .66 * t, y + .3 * t], outline=a, width=max(2, int(t * .05))); d.rectangle([x + .2 * t, y + .56 * t, x + .8 * t, y + .64 * t], fill=b)


# ------------------------------------------------------------------ tipos de letreiro
def loja(texto, fundo, letra, sub=None, nome="anton", ic=None, icor=None, faixa=None, lado="e", sombra=None, borda=None, fundo2=None, zebra=None):
    """testeira comum: texto grande, linha pequena embaixo, desenho do lado, faixa colorida"""
    def f(w, h):
        im = Image.new("RGB", (w, h), fundo); d = ImageDraw.Draw(im)
        if fundo2:       # degrade na diagonal, como lona impressa
            g = np.clip(np.linspace(-.2, 1.2, w)[None, :] + np.linspace(-.15, .15, h)[:, None], 0, 1)[..., None]; im = Image.fromarray((np.array(fundo) * (1 - g) + np.array(fundo2) * g).astype("uint8")); d = ImageDraw.Draw(im)
        if faixa: d.rectangle([0, h * (.74 if sub else .86), w, h], fill=faixa)
        if zebra:
            for q in range(-1, int(w / h * 5) + 2):
                for y0, y1 in ((0, .11), (.89, 1)): d.polygon([(q * h * .2, y1 * h), (q * h * .2 + h * .1, y1 * h), (q * h * .2 + h * .2, y0 * h), (q * h * .2 + h * .1, y0 * h)], fill=zebra)
        if borda: d.rectangle([h * .04, h * .04, w - h * .04, h - h * .04], outline=borda, width=max(2, int(h * .035)))
        x0, x1 = h * .12, w - h * .12
        if ic:
            t = h * .78; q = ic if isinstance(ic, (list, tuple)) else [ic]
            for i, n in enumerate(q):
                if i == 0 and lado == "e": icone(d, n, x0, h * .1, t, icor or letra, fundo); x0 += t + h * .1
                else: icone(d, n, x1 - t, h * .1, t, icor or letra, fundo); x1 -= t + h * .1
        cx, lw = (x0 + x1) / 2, (x1 - x0) * .97
        escreve(d, texto, cx, h * (.36 if sub else .49), lw, h * (.5 if sub else .62), letra, nome, sombra)
        if sub: escreve(d, sub, cx, h * (.865 if faixa else .81), lw, h * (.17 if faixa else .16), letra if not faixa else ((255, 255, 255) if sum(faixa) < 420 else (20, 20, 20)), "archivo-black")
        return im
    return f


def cartaz(linhas, fundo, letra, nome="permanent-marker", topo=None):
    """cavalete/cartaz escrito a mao"""
    def f(w, h):
        im = Image.new("RGB", (w, h), fundo); d = ImageDraw.Draw(im); n = len(linhas); y = 0
        if topo: d.rectangle([0, 0, w, h * .2], fill=topo)
        for i, t in enumerate(linhas): escreve(d, t, w / 2, h * (i + .5 + .04) / n, w * .86, h / n * .66, letra if not (topo and i == 0) else fundo, nome)
        d.rectangle([2, 2, w - 3, h - 3], outline=(60, 60, 60), width=3); return im
    return f


def grafite(texto, cores, sem=3, fundo=(176, 172, 160)):
    """mural de spray na parede (letra gorda, contorno, brilho, respingo)"""
    def f(w, h):
        r = random.Random(sem); im = Image.new("RGB", (w, h), fundo); d = ImageDraw.Draw(im)
        for _ in range(26):
            c = r.choice(cores[2:]); x, y, q = r.uniform(-.1, 1.05) * w, r.uniform(0, 1.05) * h, r.uniform(.1, .34) * h; d.ellipse([x - q, y - q, x + q, y + q], fill=c)
        for _ in range(9):
            x = r.uniform(0, w); d.arc([x - h * .4, r.uniform(-.2, .6) * h, x + h * .5, r.uniform(.7, 1.2) * h], r.uniform(0, 180), r.uniform(200, 360), fill=cores[1], width=int(h * .025))
        im = im.filter(ImageFilter.GaussianBlur(h * .02)); d = ImageDraw.Draw(im); fo = fonte("bangers", h * .8); L = [d.textlength(t, font=fo) for t in texto]; k = min(1, w * .82 / sum(L)); fo = fonte("bangers", h * .8 * k); x = (w - sum(d.textlength(t, font=fo) for t in texto) * 1.02) / 2
        for i, t in enumerate(texto):
            g = Image.new("L", (w, h), 0); e = ImageDraw.Draw(g); y = h * .1 + (h * .8 - h * .8 * k) / 2 + r.uniform(-.05, .05) * h; b = int(h * .035)
            for (o, s, c) in ((h * .05, b, cores[1]), (0, b, cores[1]), (0, int(b * .35), cores[2 + i % 2])):
                m = Image.new("L", (w, h), 0); ImageDraw.Draw(m).text((x + o, y + o), t, font=fo, fill=255, stroke_width=s); m = m.rotate(r.uniform(-1, 1), center=(x, y)); im.paste(Image.new("RGB", (w, h), c), (0, 0), m)
            m = Image.new("L", (w, h), 0); ImageDraw.Draw(m).text((x, y), t, font=fo, fill=255); gr = Image.fromarray((np.array(cores[2 + i % 2]) * np.linspace(1.15, .55, h)[:, None, None]).clip(0, 255).astype("uint8").repeat(w, 1)); im.paste(gr, (0, 0), m)
            d = ImageDraw.Draw(im); q = d.textlength(t, font=fo); d.ellipse([x + q * .25, y + h * .24 * k, x + q * .34, y + h * .3 * k], fill=cores[0]); x += q * 1.02
        for _ in range(16): x = r.uniform(0, w); y = r.uniform(.6, .85) * h; d.line([x, y, x, y + r.uniform(.05, .2) * h], fill=r.choice(cores[1:]), width=max(1, int(h * .008)))
        return im
    return f


def sinais(w, h):
    """8 placas de transito numa casa: PARE, lombada, 30, estacionamento proibido, vende-se, aluga-se, sentido, preferencial"""
    im = Image.new("RGB", (w, h), (128, 130, 130)); d = ImageDraw.Draw(im); q = w / 8
    def caixa(i): return i * q + q * .02, h * .02, q * .96, h * .96
    x, y, a, b = caixa(0); o = [(x + a / 2 + math.cos(math.radians(22.5 + 45 * k)) * a * .54, y + b / 2 + math.sin(math.radians(22.5 + 45 * k)) * b * .54) for k in range(8)]; d.polygon(o, fill=(240, 240, 238)); o = [(x + a / 2 + math.cos(math.radians(22.5 + 45 * k)) * a * .49, y + b / 2 + math.sin(math.radians(22.5 + 45 * k)) * b * .49) for k in range(8)]; d.polygon(o, fill=(186, 24, 28)); escreve(d, "PARE", x + a / 2, y + b / 2, a * .78, b * .3, (244, 244, 242), "oswald")
    x, y, a, b = caixa(1); c = (x + a / 2, y + b / 2); d.rectangle([x, y, x + a, y + b], fill=(236, 176, 24)); d.rectangle([x + a * .05, y + b * .05, x + a * .95, y + b * .95], outline=(24, 22, 20), width=4); im2 = Image.new("RGB", (int(a), int(b)), (236, 176, 24)); e = ImageDraw.Draw(im2); e.pieslice([a * .14, b * .36, a * .46, b * .72], 180, 360, fill=(24, 22, 20)); e.pieslice([a * .54, b * .36, a * .86, b * .72], 180, 360, fill=(24, 22, 20)); e.rectangle([a * .1, b * .54, a * .9, b * .6], fill=(24, 22, 20)); im2 = im2.rotate(45, fillcolor=(236, 176, 24)); im.paste(im2.crop((int(a * .16), int(b * .16), int(a * .84), int(b * .84))), (int(x + a * .16), int(y + b * .16)))
    for i, t in ((2, "30"), (3, "E")):
        x, y, a, b = caixa(i); d.ellipse([x, y, x + a, y + b], fill=(190, 24, 28)); d.ellipse([x + a * .12, y + b * .12, x + a * .88, y + b * .88], fill=(240, 240, 238)); escreve(d, t, x + a / 2, y + b / 2, a * .5, b * .44, (20, 20, 20), "oswald")
        if t == "E": d.line([x + a * .16, y + b * .16, x + a * .84, y + b * .84], fill=(190, 24, 28), width=int(a * .09))
    for i, (t, c) in ((4, ("VENDE-SE", (196, 30, 28))), (5, ("ALUGA-SE", (24, 70, 150)))):
        x, y, a, b = caixa(i); d.rectangle([x, y, x + a, y + b], fill=(238, 214, 60) if i == 4 else (240, 240, 236)); escreve(d, t, x + a / 2, y + b * .36, a * .88, b * .3, c, "anton"); escreve(d, "TRATAR AQUI", x + a / 2, y + b * .74, a * .8, b * .14, (30, 30, 30), "archivo-black")
    x, y, a, b = caixa(6); d.rectangle([x, y + b * .3, x + a, y + b * .7], fill=(20, 20, 22)); d.polygon([(x + a * .12, y + b * .45), (x + a * .6, y + b * .45), (x + a * .6, y + b * .36), (x + a * .9, y + b * .5), (x + a * .6, y + b * .64), (x + a * .6, y + b * .55), (x + a * .12, y + b * .55)], fill=(240, 240, 238))
    x, y, a, b = caixa(7); d.rectangle([x, y, x + a, y + b], fill=(24, 60, 140)); escreve(d, "P", x + a / 2, y + b / 2, a * .6, b * .7, (240, 240, 238), "oswald"); return im


def rua_nome(nome):
    """placa azul de esquina"""
    def f(w, h):
        im = Image.new("RGB", (w, h), (22, 62, 132)); d = ImageDraw.Draw(im); d.rectangle([4, 4, w - 5, h - 5], outline=(236, 238, 240), width=4); escreve(d, nome, w / 2, h * .5, w * .9, h * .5, (238, 240, 242), "oswald"); return im
    return f


def grava():
    A = Image.new("RGB", (AW, AH), (150, 150, 148))
    for i, (cx, cy, cw, ch, prop, des) in enumerate(PLACAS):
        h = ch * 2; w = max(8, int(h * prop)); im = des(w, h).convert("RGB")
        # sol e chuva: desbota em manchas e escorre um pouco de sujeira de cima pra baixo
        r = np.random.default_rng(i); a = np.asarray(im).astype(float); m = np.asarray(Image.fromarray((r.random((5, 40)) * 255).astype("uint8")).resize((w, h), 3)) / 255.0; a = a * (.84 + .16 * m[..., None]) + 14 * m[..., None]
        e = np.asarray(Image.fromarray((r.random((2, max(8, w // 14))) * 255).astype("uint8")).resize((w, h), 3)) / 255.0; e = np.clip(e - .62, 0, 1) * np.linspace(1, .25, h)[:, None]; a = a * (1 - .5 * e[..., None]) + np.array([64, 58, 48]) * .5 * e[..., None]
        A.paste(Image.fromarray(a.clip(0, 255).astype("uint8")).resize((cw, ch), Image.LANCZOS), (cx, cy))
    A.save(R + "/mapa_cic/blocos/tex/real/letreiros.png"); print("letreiros:", len(PLACAS), "altura usada", _y[0], "de", AH)
