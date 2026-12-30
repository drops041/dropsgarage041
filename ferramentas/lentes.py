#!/usr/bin/env python3
"""(30/12) LENTES DESENHADAS: farol e lanterna que no modelo eram uma chapa de uma cor só ganham o desenho do carro de verdade
(conferido em foto do modelo real): janelas, gomos, refletor redondo, favo do olho de gato, divisórias.
  1. desenha imagens/luzes/<id>_t.webp / _f.webp (cor + máscara do que acende) e *_n.webp (relevo de dentro + metal);
  2. no .glb do carro, as peças da lanterna/farol viram o material TAIL__lente_d / LUZ__lente_d com UV novo:
     u = 0 no lado de dentro do carro -> 1 do lado de fora (dá a volta na lateral), v = 0 embaixo -> 1 em cima.
O jogo usa scripts/shaders/lente_desenho.gdshader (CarroVisual._lente_desenhada). uso: lentes.py [ids]   (--so-desenho: não mexe no .glb)
Backup do modelo antes de mexer: /tmp/lentes_antes/<id>.glb (roda sempre a partir dele)."""
import json, os, shutil, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_io import GLB
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
N = 512
COR = {"verm": (.62, .012, .02), "vermesc": (.24, .006, .012), "ambar": (.95, .36, .03), "claro": (.86, .88, .90), "fume": (.30, .30, .31), "preto": (.015, .015, .018), "vfume": (.34, .02, .03),
       "gelo": (.93, .90, .88)}
METAL = {"verm": .55, "vermesc": .35, "ambar": .5, "claro": .95, "fume": .8, "preto": .1, "vfume": .4, "gelo": .6}
ACENDE = {"verm": .55, "vermesc": .22, "ambar": 0., "claro": 0., "fume": 0., "preto": 0., "vfume": .35, "gelo": 0.}


class Tela:
    """X, Y em metros a partir do canto de baixo do lado de dentro"""
    def __init__(s, w, h, borda="preto"):
        s.w, s.h = w, h
        v, u = np.mgrid[N - 1:-1:-1, 0:N]
        s.U, s.V = (u + .5) / N, (v + .5) / N
        s.X, s.Y = s.U * w, s.V * h
        s.cor = np.zeros((N, N, 3)); s.cor[:] = COR[borda]
        s.alt = np.zeros((N, N)); s.met = np.full((N, N), .1); s.em = np.zeros((N, N))

    def sdf(s, f):
        t = f[0]
        if t == "tudo":
            return np.full((N, N), -1.0)
        if t == "ret":                                     # u0 v0 u1 v1 raio(m)
            x0, y0, x1, y1 = f[1] * s.w, f[2] * s.h, f[3] * s.w, f[4] * s.h
            r = f[5] if len(f) > 5 else .004
            qx = np.abs(s.X - (x0 + x1) / 2) - (x1 - x0) / 2 + r; qy = np.abs(s.Y - (y0 + y1) / 2) - (y1 - y0) / 2 + r
            return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r
        if t == "elip":                                    # uc vc rx(m) ry(m)
            dx, dy = (s.X - f[1] * s.w) / f[3], (s.Y - f[2] * s.h) / f[4]
            return (np.hypot(dx, dy) - 1) * min(f[3], f[4])
        if t == "pol":                                     # lista de (u, v)
            p = np.array(f[1], float) * [s.w, s.h]; d = np.full((N, N), 1e9); den = np.zeros((N, N), bool)
            for i in range(len(p)):
                a, b = p[i], p[i - 1]; e = b - a; wx, wy = s.X - a[0], s.Y - a[1]
                k = np.clip((wx * e[0] + wy * e[1]) / (e @ e + 1e-12), 0, 1)
                d = np.minimum(d, np.hypot(wx - e[0] * k, wy - e[1] * k))
                c = ((a[1] > s.Y) != (b[1] > s.Y)) & (s.X < (b[0] - a[0]) * (s.Y - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
                den ^= c
            return np.where(den, -d, d)
        raise ValueError(t)

    def zona(s, forma, tinta, *padroes, borda=.0016, funda=.004, acende=None, tom=1.0):
        d = s.sdf(forma)
        m = np.clip(.5 - d / .0006, 0, 1)
        base = np.array(COR[tinta]) * tom
        alt = np.zeros((N, N)); brilho = np.ones((N, N)); em = np.full((N, N), ACENDE[tinta] if acende is None else acende)
        for p in padroes:
            k = p[0]
            if k in ("gv", "gh"):                          # gomos em pé / deitados: passo (m), força
                c = s.X if k == "gv" else s.Y
                f = (c / p[1]) % 1.0; q = p[2] if len(p) > 2 else 1.0
                alt += q * p[1] * .30 * np.sin(np.pi * f); brilho *= 1 - .20 * q * (1 - np.sin(np.pi * f)) ** 2
            elif k == "favo":                              # olho de gato: hexágonos com três faces
                e = p[1]; a = s.X / e; b = s.Y / (e * .866)
                li = np.floor(b); a2 = a + .5 * (li % 2); fx = (a2 % 1) - .5; fy = (b % 1) - .5
                cel = np.sin(np.floor(a2) * 12.99 + li * 78.2) * 43758.5; cel -= np.floor(cel)
                g = np.arctan2(fy, fx); face = np.floor((g / (2 * np.pi) + .5) * 3)
                alt += e * .35 * (1 - np.maximum(np.abs(fx), np.abs(fy)) * 2)
                brilho *= .74 + .20 * face / 2 + .22 * cel
            elif k == "quad":                              # quadriculado miúdo (vidro de farol antigo)
                e = p[1]; alt += e * .25 * (np.sin(np.pi * ((s.X / e) % 1)) + np.sin(np.pi * ((s.Y / e) % 1)))
            elif k == "bojo":                              # refletor redondo: uc vc raio(m) [lâmpada acende]
                dx, dy = s.X - p[1] * s.w, s.Y - p[2] * s.h; r = np.hypot(dx, dy) / p[3]
                den = np.clip((1 - r) / .03, 0, 1)
                alt = alt * (1 - .6 * den) + np.where(r < 1, p[3] * .55 * r ** 2, p[3] * .55) * 1.0
                brilho *= 1 - .45 * np.exp(-((r - 1) / .035) ** 2)
                brilho *= 1 + .25 * den * np.clip(-dy / p[3], -1, 1)
                lamp = np.exp(-(r / .20) ** 2)
                base = base[None, None] if base.ndim == 1 else base
                base = base * (1 - .55 * np.exp(-((r - .17) / .05) ** 2))[..., None]
                base = base + (lamp * .35)[..., None] * np.array([1, .97, .92]) * (np.array(COR[tinta]) + .15)
                q = p[4] if len(p) > 4 else 1.0
                em = np.maximum(em, q * (np.exp(-(r / .62) ** 2)) * (r < 1)) if q > 0 else em
            elif k == "sombra":                            # escurece em cima (fundo da peça)
                brilho *= 1 - p[1] * s.V
            elif k == "led":                               # risco aceso: u0 v0 u1 v1 largura(m)
                pass
        if base.ndim == 1:
            base = np.broadcast_to(base, (N, N, 3))
        fio = np.exp(-(d / borda) ** 2)                   # divisória entre as peças
        dentro = np.clip(-d / funda, 0, 1)
        c = base * (brilho * (.55 + .45 * dentro) * (1 - .6 * fio))[..., None]
        a = m[..., None]
        s.cor = s.cor * (1 - a) + c * a
        s.alt = s.alt * (1 - m) + (alt + .0025 * dentro) * m
        s.met = s.met * (1 - m) + METAL[tinta] * m; s.em = s.em * (1 - m) + em * m * (1 - .8 * fio)
        return s

    def risco(s, pts, larg, tinta="verm", acende=1.0, tom=1.5):
        """fio de LED / friso: linha de pontos (u, v)"""
        p = np.array(pts, float) * [s.w, s.h]; d = np.full((N, N), 1e9)
        for a, b in zip(p[:-1], p[1:]):
            e = b - a; k = np.clip(((s.X - a[0]) * e[0] + (s.Y - a[1]) * e[1]) / (e @ e + 1e-12), 0, 1)
            d = np.minimum(d, np.hypot(s.X - a[0] - e[0] * k, s.Y - a[1] - e[1] * k))
        m = np.clip(.5 - (d - larg / 2) / .0008, 0, 1); a = m[..., None]
        s.cor = s.cor * (1 - a) + np.clip(np.array(COR[tinta]) * tom, 0, 1) * a; s.em = s.em * (1 - m) + acende * m
        s.met = s.met * (1 - m) + .2 * m; s.alt = s.alt + .0015 * m
        return s

    def gravar(s, nome):
        px, py = s.w / N, s.h / N
        gy, gx = np.gradient(s.alt); nx = -gx / px; ny = gy / py                 # linha 0 = em cima
        n = np.stack([nx, ny, np.ones_like(nx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        luz = np.clip(.62 + .55 * (n @ np.array([-.25, .72, .55])) , .35, 1.35)   # um tanto de luz de cima já no desenho
        c = np.clip(s.cor * luz[..., None], 0, 1)
        srgb = np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)
        im = np.dstack([srgb, np.clip(s.em, 0, 1)]); im2 = np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, s.met])
        Image.fromarray((im * 255 + .5).astype("uint8"), "RGBA").save(os.path.join(RAIZ, "imagens/luzes", nome + ".webp"), quality=93, exact=True, method=6)
        Image.fromarray((np.clip(im2, 0, 1) * 255 + .5).astype("uint8")).save(os.path.join(RAIZ, "imagens/luzes", nome + "_n.webp"), quality=94, method=6)


# ------------------------------------------------------------------ desenho de cada carro (u: dentro -> fora, v: baixo -> cima)
def g5_t(t):          # Saveiro G5 2010: toda vermelha, faixa de fora mais escura com três frisos, janelinha cromada no meio do lado de dentro
    t.zona(("tudo",), "vermesc", ("gh", .010, .5))
    t.zona(("ret", .02, .655, .60, .985, .012), "verm", ("gv", .0055, .6), ("bojo", .30, .83, .040, .9))
    t.zona(("ret", .02, .015, .60, .335, .012), "verm", ("gv", .0055, .6), ("bojo", .30, .17, .040, .9))
    t.zona(("ret", .02, .335, .60, .655, .003), "verm", ("gh", .006, .5), tom=.85)
    t.zona(("ret", .055, .365, .555, .635, .007), "claro", ("gv", .0065, .8), ("bojo", .30, .5, .030, 0), borda=.0022)
    for v in (.42, .50, .58):
        t.risco([(.70, v), (.93, v)], .0022, "verm", .5, 1.3)


def g3_t(t):          # Saveiro G3: vermelha em cima, pisca laranja embaixo, filete claro da ré na base
    t.zona(("ret", .0, .47, 1, 1, .010), "verm", ("gh", .0055, .8), ("bojo", .45, .73, .046, .9))
    t.zona(("ret", .0, .15, 1, .47, .003), "ambar", ("gv", .0065, .9), ("bojo", .45, .31, .036, 0))
    t.zona(("ret", .0, .0, 1, .15, .008), "gelo", ("gv", .0065, .8))


def golg4_t(t):       # Gol G4: refletor redondo grande em cima, faixa clara dividida em duas embaixo
    t.zona(("tudo",), "verm", ("gh", .009, .35), tom=.8)
    t.zona(("elip", .44, .63, .078, .078), "verm", ("bojo", .44, .63, .076, 1.0), ("favo", .0050), borda=.003, tom=1.1)
    t.zona(("elip", .44, .63, .040, .040), "verm", ("bojo", .44, .63, .038, 1.0), tom=1.25)
    t.zona(("ret", .05, .035, .55, .235, .006), "claro", ("gv", .0075, .9))
    t.zona(("ret", .57, .035, .95, .235, .006), "claro", ("gh", .0060, .8))


def g6_t(t):          # Saveiro G6: faixa de fora fumê, miolo vermelho, janela fumê no meio
    t.zona(("tudo",), "vermesc", ("gv", .012, .3), tom=.75)
    t.zona(("ret", .02, .02, .62, .98, .016), "verm", ("gh", .0075, .6), ("bojo", .32, .80, .042, .9))
    t.zona(("ret", .02, .02, .62, .33, .014), "verm", ("gh", .0075, .4), ("bojo", .32, .175, .038, .8))
    t.zona(("ret", .10, .36, .54, .62, .008), "fume", ("gv", .0065, .9), ("bojo", .32, .49, .028, 0), borda=.0024)


def golg2_t(t):       # Gol bola: vermelha em cima, pisca âmbar fumê no meio, ré embaixo
    t.zona(("ret", 0, .48, 1, 1, .012), "verm", ("gv", .0070, .7), ("bojo", .42, .75, .046, .9))
    t.zona(("ret", 0, .20, 1, .48, .003), "ambar", ("gv", .0070, .8), ("bojo", .42, .34, .032, 0), tom=.8)
    t.zona(("ret", 0, 0, 1, .20, .010), "claro", ("gv", .0070, .8), tom=.85)


def corsa_t(t):       # Corsa: arredondada, vermelha, janela fumê deitada no meio
    t.zona(("tudo",), "verm", ("gh", .0070, .5), tom=.75)
    t.zona(("ret", .10, .60, .88, .95, .030), "verm", ("gh", .0055, .6), ("bojo", .48, .77, .044, 1.0), tom=1.15)
    t.zona(("ret", .10, .295, .90, .555, .016), "gelo", ("gv", .0065, .9), ("bojo", .55, .42, .026, 0), borda=.0024, tom=.78)
    t.zona(("ret", .06, .02, .94, .25, .008), "verm", ("favo", .0048), tom=.9)


def bora_t(t):        # Bora: vermelha riscada deitada, pisca rosado em cima, janela clara embaixo do lado de dentro
    t.zona(("tudo",), "verm", ("gh", .0062, 1.0), ("bojo", .40, .52, .050, .9))
    t.zona(("ret", .03, .80, .72, .985, .004), "gelo", ("gh", .0062, 1.0), ("bojo", .40, .89, .030, 0), tom=.80)
    t.zona(("ret", .03, .035, .30, .275, .004), "claro", ("quad", .0050))
    t.zona(("ret", .31, .035, .70, .275, .004), "gelo", ("gh", .0036, 1.0), tom=.9)


def uno_t(t):         # Uno antigo: pisca em cima, vermelho no meio, ré na base
    t.zona(("ret", 0, .68, 1, 1, .004), "ambar", ("gh", .0060, .9), ("bojo", .5, .84, .034, 0))
    t.zona(("ret", 0, .27, 1, .68, .003), "verm", ("gh", .0060, .9), ("bojo", .5, .47, .046, 1.0))
    t.zona(("ret", 0, 0, 1, .27, .004), "claro", ("gh", .0060, .9), ("bojo", .5, .14, .030, 0))


def civic_t(t):       # Civic hatch 98: vermelha alta, pisca âmbar e ré no pé
    t.zona(("tudo",), "verm", ("gh", .0070, .7), ("bojo", .45, .66, .055, 1.0))
    t.zona(("ret", .04, .20, .96, .38, .005), "ambar", ("gv", .0070, .9), tom=.9)
    t.zona(("ret", .04, .03, .96, .19, .005), "claro", ("gv", .0070, .9))


def sandero_t(t):     # Sandero: vermelha alta afinando em cima, bola clara no meio pra dentro com a gota vermelha
    t.zona(("tudo",), "verm", ("gh", .0080, .45), ("bojo", .55, .74, .040, .9), tom=.95)
    t.zona(("elip", .40, .36, .085, .080), "claro", ("bojo", .40, .40, .070, 0), ("gv", .0080, .5), borda=.0026)
    t.zona(("elip", .52, .27, .050, .028), "verm", ("favo", .0045), tom=1.05)


def polo_t(t):        # Polo: vermelho escuro com os riscos de LED em L
    t.zona(("tudo",), "vermesc", ("gh", .010, .3), tom=.8)
    t.zona(("pol", [(.02, .55), (.45, .58), (.95, .66), (.97, .92), (.45, .88), (.02, .86)]), "verm", ("gv", .010, .5), tom=.8, acende=.35)
    for a, b in ((.80, .70), (.62, .54)):
        t.risco([(.06, a - .04), (.50, a), (.90, a + .08), (.93, b - .22)], .0042, "verm", 1.0, 1.6)
    t.zona(("ret", .10, .18, .46, .36, .004), "gelo", ("gv", .0070, .7), tom=.7)


# ---- faróis
def g3_f(t):          # G3: refletor grande do lado de dentro, pisca cristal na ponta
    t.zona(("tudo",), "claro", ("gv", .012, .35), tom=.62)
    t.zona(("ret", .03, .05, .60, .95, .016), "claro", ("bojo", .33, .52, .058, 1.0), ("gv", .009, .45), borda=.0024)
    t.zona(("ret", .62, .06, .80, .94, .010), "claro", ("bojo", .71, .5, .034, 0), ("gv", .007, .7), tom=.9)
    t.zona(("ret", .82, .08, .99, .92, .010), "ambar", ("gv", .007, .9), tom=.55)


def golg2_f(t):       # Gol bola: vidro canelado com refletor retangular e pisca na quina
    t.zona(("ret", 0, 0, .66, 1, .008), "claro", ("bojo", .34, .5, .062, 1.0), ("gv", .0085, .9), tom=.95)
    t.zona(("ret", .67, 0, 1, 1, .008), "gelo", ("gv", .0075, 1.0), ("bojo", .80, .5, .038, 0), tom=.85)


def corsa_f(t):       # Corsa: gota de vidro canelado, pisca na ponta de fora
    t.zona(("tudo",), "claro", ("gv", .010, .8), ("bojo", .42, .50, .064, 1.0), tom=.92)
    t.zona(("pol", [(.80, 0), (1, 0), (1, 1), (.86, 1)]), "ambar", ("gv", .0075, .9), tom=.8)


def bora_f(t):        # Bora: refletor grande por fora, luz de posição e pisca redondos empilhados do lado de dentro
    t.zona(("tudo",), "claro", ("gh", .02, .15), tom=.55)
    t.zona(("ret", .36, .06, .98, .94, .014), "claro", ("bojo", .66, .50, .060, 1.0), tom=.95, borda=.0024)
    t.zona(("elip", .20, .72, .030, .030), "claro", ("bojo", .20, .72, .029, .7), borda=.0022)
    t.zona(("elip", .20, .28, .030, .030), "ambar", ("bojo", .20, .28, .029, 0), borda=.0022, tom=.75)


def sandero_f(t):     # Sandero: dois refletores redondos, pisca na ponta
    t.zona(("tudo",), "claro", ("gv", .02, .15), tom=.5)
    t.zona(("elip", .38, .46, .064, .064), "claro", ("bojo", .38, .46, .062, 1.0), borda=.0026)
    t.zona(("elip", .70, .56, .046, .046), "claro", ("bojo", .70, .56, .044, .5), borda=.0024)
    t.zona(("ret", .86, .30, .99, .85, .010), "ambar", ("gv", .007, .9), tom=.7)


def cerato_f(t):      # Cerato: máscara escura, projetor redondo, risco de luz embaixo
    t.zona(("tudo",), "fume", ("gh", .02, .2), tom=.30)
    t.zona(("elip", .40, .50, .034, .034), "claro", ("bojo", .40, .50, .033, 1.0), borda=.0030)
    t.zona(("elip", .66, .55, .028, .028), "claro", ("bojo", .66, .55, .027, .6), borda=.0030)
    t.risco([(.10, .16), (.55, .14), (.93, .40)], .0060, "claro", 1.0, 1.0)


def clio_t(t):        # Clio: vermelha, faixa clara arredondada no meio
    t.zona(("tudo",), "verm", ("gh", .0075, .5), tom=.85)
    t.zona(("ret", .12, .64, .86, .95, .030), "verm", ("bojo", .48, .80, .034, 1.0), ("gh", .0060, .5), tom=1.1)
    t.zona(("ret", .10, .30, .88, .59, .022), "claro", ("bojo", .48, .45, .030, 0), ("gv", .0065, .7), borda=.0024)
    t.zona(("ret", .10, .04, .88, .26, .010), "verm", ("favo", .0046))


def logan_t(t):       # Logan: vermelha em cima e embaixo, faixa clara com pisca e ré no meio
    t.zona(("tudo",), "verm", ("gh", .0080, .5), tom=.85)
    t.zona(("ret", .08, .60, .92, .95, .014), "verm", ("bojo", .5, .77, .050, 1.0), ("gh", .0060, .6), tom=1.1)
    t.zona(("ret", .08, .33, .92, .56, .008), "claro", ("bojo", .5, .445, .032, 0), ("gv", .0070, .8), borda=.0024)
    t.zona(("ret", .08, .05, .92, .29, .008), "verm", ("favo", .0048), tom=.95)


def s10_f(t):         # S10 2001: refletor retangular facetado com a lâmpada no meio
    t.zona(("tudo",), "claro", ("gv", .011, .8), tom=.75)
    t.zona(("ret", .05, .08, .66, .92, .010), "claro", ("bojo", .355, .50, .052, 1.0), ("gv", .0085, .9), borda=.0022)
    t.zona(("ret", .69, .08, .97, .92, .010), "claro", ("bojo", .83, .50, .036, .4), ("quad", .0060), borda=.0022, tom=.85)


def s10_p(t):         # S10: pisca âmbar embaixo do farol
    t.zona(("tudo",), "ambar", ("gv", .0080, .9), acende=.05, tom=.9)
    t.zona(("ret", .72, 0, 1, 1, .004), "ambar", ("quad", .0055), acende=.05, tom=.7)


def bmw_t(t):         # sedã alemão: corpo vermelho escuro com dois "L" de luz e barra fumê embaixo
    t.zona(("tudo",), "vermesc", ("gh", .010, .15), tom=.95)
    t.zona(("ret", .06, .40, .95, .90, .020), "verm", ("gv", .0060, .35), tom=.62, borda=.0016)
    t.zona(("ret", .10, .10, .90, .30, .010), "fume", ("favo", .0060), tom=.8, borda=.0016)
    t.risco([(.12, .80), (.44, .74), (.47, .44), (.14, .47)], .0085, "verm", 1.0, 1.7)
    t.risco([(.56, .74), (.86, .80), (.90, .46), (.59, .43)], .0085, "verm", 1.0, 1.7)


def cerato_t(t):      # sedã coreano: vermelha com fio de luz acompanhando a borda
    t.zona(("tudo",), "verm", ("gh", .0070, .35), tom=.68)
    t.risco([(.06, .47), (.50, .60), (.93, .84)], .0070, "verm", 1.0, 1.7)
    t.risco([(.10, .62), (.50, .74), (.90, .94)], .0035, "verm", .8, 1.5)


def cerato_r(t):      # faixa clara de baixo (ré)
    t.zona(("tudo",), "claro", ("gv", .0070, .9), tom=.80)


# id: {lado: (desenho, [materiais que viram a lente], [materiais que somem na caixa])}   caixa = em volta da luz da ficha (carros.json "luzes")
CARROS = {
    "saveirog5": {"t": (g5_t, ["TAIL__vermelho", "RE__lente", "LENTE__lanterna"], ["REFLETOR__lanterna", "PISCA__ambar"])},
    "saveirog3": {"t": (g3_t, ["TAIL__TRAS_Area", "GLASS__lente_tras"], []), "f": (g3_f, ["LUZ_head__farol_dianteiro", "GLASS__farol_vidro"], [])},
    "golg4": {"t": (golg4_t, ["TAIL__tras", "TAIL__tras_redonda", "RE__tras", "LENTE__frente"], [])},
    "golg4p4": {"t": (golg4_t, ["TAIL__tras", "TAIL__tras_redonda", "RE__tras", "LENTE__frente"], [])},
    "saveiro": {"t": (g6_t, ["vermelho.png|ffffff", "TAILGLASS", "GLASS", "LUZ_luz.png|ffffff", "LUZ_luz.png|b8ff00"], [])},
    "golg2": {"t": (golg2_t, ["Material.001"], []), "f": (golg2_f, ["Gol_cornerlight", "Gol_headlight"], [])},
    "corsa": {"t": (corsa_t, ["TAIL", "LUZ_orange", "LUZ_glass"], ["chrome", "black"]), "f": (corsa_f, ["LUZ_orange", "LUZ_glass"], [])},
    "bora": {"t": (bora_t, ["TAIL", "LUZ_head", "LUZ_orange"], []), "f": (bora_f, ["LUZ_head", "LUZ_orange"], [])},
    "uno": {"t": (uno_t, ["TAIL__tras"], [])},
    "civic98": {"t": (civic_t, ["TAIL__tras"], [])},
    "sandero": {"t": (sandero_t, ["TAIL__taillight__spec_1", "GLASS__Color_A10", "Color_A11"], []), "f": (sandero_f, ["headligths__spec1", "GLASS__window__env_50_s1"], [])},
    "clio": {"t": (clio_t, ["loonz_red", "TAILGLASS__ClioIV_glass_tint.001", "TAILGLASS__ClioIV_glass_tint.002", "GLASS__CT5_glass"], [])},
    "logan": {"t": (logan_t, ["TAIL__Taillights0011Mtl", "GLASS__Windowmask1Mtl"], [])},
    "cerato": {"t": (cerato_t, ["TAILGLASS"], []), "r": (cerato_r, ["LUZ_glass"], []), "f": (cerato_f, ["LUZ_glass", "orangeglass"], [])},
    "s10": {"f": (s10_f, ["material_16"], []), "p": (s10_p, ["material_2"], [])},
    "bmw": {"t": (bmw_t, ["TAIL"], [])},
    "polar": {"t": (polo_t, ["TAIL__tras", "TAIL__lente"], [])},
}
CAIXA = {"t": (.26, .23, .42), "f": (.30, .13, .42), "p": (.30, .20, .42), "r": (.26, .23, .42)}         # meia caixa em volta da luz (|x|, y, z)

ALTURA = {"clio_t": (.44, .712)}     # limite de altura (m) quando tem vidro do mesmo material perto


FUNDO = {"corsa_t", "corsa_f"}       # lente furada/quebrada no modelo original: a face é refeita lisa, por cima do mesmo volume


def _altura(tris, xs, ys, sz):
    """z mais pra fora em cada ponto da grade (nan = não tem nada ali)."""
    a, b, c = tris[:, 0], tris[:, 1], tris[:, 2]
    Z = np.full((len(ys), len(xs)), np.nan)
    d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1]); d = np.where(np.abs(d) < 1e-12, 1e-12, d)
    for i, y in enumerate(ys):
        for k, x in enumerate(xs):
            u = ((b[:, 1] - c[:, 1]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (y - c[:, 1])) / d
            v = ((c[:, 1] - a[:, 1]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (y - c[:, 1])) / d
            h = (u >= 0) & (v >= 0) & (u + v <= 1)
            if h.any():
                Z[i, k] = ((u * a[:, 2] + v * b[:, 2] + (1 - u - v) * c[:, 2])[h] * sz).max()
    return Z


def chapa(tris, sz, lata, passo=.004, liso=3):
    """Tapa os buracos: varre a lente de frente, preenche os vãos e devolve a malha (pontos, normais, índices)."""
    f = 5 * passo
    xs = np.arange(tris[:, :, 0].min() - f, tris[:, :, 0].max() + f, passo); ys = np.arange(tris[:, :, 1].min() - f, tris[:, :, 1].max() + f, passo)
    Z = _altura(tris, xs, ys, sz)
    L = _altura(lata, xs, ys, sz)
    B = np.pad(np.where(np.isnan(L), np.inf, L), 1, constant_values=np.inf)
    Lm = np.min([np.roll(np.roll(B, i, 0), k, 1) for i in (-1, 0, 1) for k in (-1, 0, 1)], 0)[1:-1, 1:-1]
    tem = ~np.isnan(Z)
    lin = np.maximum.accumulate(tem, 1) & np.maximum.accumulate(tem[:, ::-1], 1)[:, ::-1]
    col = np.maximum.accumulate(tem, 0) & np.maximum.accumulate(tem[::-1], 0)[::-1]
    m = lin & col
    for i in range(len(ys)):                                           # preenche na horizontal
        if tem[i].sum() > 1:
            Z[i] = np.interp(xs, xs[tem[i]], Z[i][tem[i]])
    m &= ~np.isnan(Z)
    Zm = np.where(m, Z, 0.0); W = m.astype(float)
    for _ in range(liso * 2):                                          # alisa sem puxar a borda
        s = w = 0
        for i, k in ((0, 0), (0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            s = s + np.roll(np.roll(np.pad(Zm * W, 1), i, 0), k, 1); w = w + np.roll(np.roll(np.pad(W, 1), i, 0), k, 1)
        Zm = np.where(m, (s / np.maximum(w, 1e-9))[1:-1, 1:-1], 0.0)
    Zm = Zm + .0015
    for v in range(4):                                                 # sobra por trás da lata: fecha a emenda sem passar por cima dela
        s = w = 0
        for i in (-1, 0, 1):
            for k in (-1, 0, 1):
                s = s + np.roll(np.roll(np.pad(np.where(m, Zm, 0), 1), i, 0), k, 1); w = w + np.roll(np.roll(np.pad(m.astype(float), 1), i, 0), k, 1)
        s, w = s[1:-1, 1:-1], w[1:-1, 1:-1]; novo = ~m & (w > 0)
        novo &= ~np.isnan(L)
        Zm = np.where(novo, np.minimum(s / np.maximum(w, 1e-9), Lm - .004), Zm); m = m | novo
    ide = np.full(m.shape, -1); ide[m] = np.arange(m.sum())
    I, K = np.nonzero(m); P = np.stack([xs[K], ys[I], Zm[I, K] * sz], -1)
    T = []
    for i in range(len(ys) - 1):
        for k in range(len(xs) - 1):
            q = [ide[i, k], ide[i, k + 1], ide[i + 1, k + 1], ide[i + 1, k]]
            if min(q) >= 0:
                T += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if sz > 0 else [[q[0], q[2], q[1]], [q[0], q[3], q[2]]]
    N = np.zeros_like(P); T = np.array(T)
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    for e in range(3):
        np.add.at(N, T[:, e], n)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    return P, N, T


def carro(cid, ficha, glb=True):
    orig = "/tmp/lentes_antes/%s.glb" % cid
    arq = os.path.join(RAIZ, "modelos/carros", cid + ".glb")
    os.makedirs("/tmp/lentes_antes", exist_ok=True)
    if not os.path.exists(orig):
        shutil.copy(arq, orig)
    g = GLB(orig); j = g.j; M = j["materials"]
    for lado, (des, mats, somem) in CARROS[cid].items():
        q = ficha["luzes"]["tras" if lado in "tr" else "farol"][0]
        prs = g.primitivas()
        def na_caixa(p):
            T = p["idx"].reshape(-1, 3); c = p["pw"][T].mean(1); cx = CAIXA[lado]
            return T, (np.abs(np.abs(c[:, 0]) - abs(q[0])) < cx[0]) & (np.abs(c[:, 1] - q[1]) < cx[1]) & (np.abs(c[:, 2] - q[4]) < cx[2]) & (c[:, 1] > ALTURA.get("%s_%s" % (cid, lado), (-9, 9))[0]) & (c[:, 1] < ALTURA.get("%s_%s" % (cid, lado), (-9, 9))[1])
        esc = [(p, *na_caixa(p)) for p in prs if p["mat"] is not None and M[p["mat"]]["name"] in mats]
        esc = [(p, T, m) for p, T, m in esc if m.any()]
        if not esc:
            print("  !!", cid, lado, "sem peça"); continue
        P = np.concatenate([p["pw"][T[m]].reshape(-1, 3) for p, T, m in esc])
        sz = 1.0 if q[4] > 0 else -1.0
        ponta = np.percentile(P[:, 2] * sz, 99.8)                      # o ponto mais pra fora (frente ou traseira)
        S = lambda a: np.abs(a[:, 0]) + (ponta - a[:, 2] * sz)          # caminho: pra fora e depois dobrando na lateral
        s0, s1 = np.percentile(S(P), [.3, 99.7]); y0, y1 = np.percentile(P[:, 1], [.2, 99.8])
        t = Tela(max(s1 - s0, .05), max(y1 - y0, .05)); des(t); t.gravar("%s_%s" % (cid, lado))
        print("  %s_%s  %.0f x %.0f cm, %d peças" % (cid, lado, (s1 - s0) * 100, (y1 - y0) * 100, len(esc)))
        if not glb:
            continue
        M.append({"name": ("TAIL" if lado in "tr" else "LUZ") + ("__" + lado if lado in "rp" else "") + "__lente_d", "pbrMetallicRoughness": {"baseColorFactor": [.6, .02, .02, 1] if lado == "t" else [.9, .9, .92, 1], "metallicFactor": 0, "roughnessFactor": .2}})
        novo = len(M) - 1
        if "%s_%s" % (cid, lado) in FUNDO:
            todos = np.concatenate([p["pw"][T[m]] for p, T, m in esc])
            for p, T, m in esc:                                        # da peça original fica só o que dobra pra lateral
                w = p["pw"][T]; n = np.cross(w[:, 1] - w[:, 0], w[:, 2] - w[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
                p["prim"]["indices"] = None if m.all() else p["prim"]["indices"]
                m_lat = m & (np.abs(n[:, 0]) > .75)
                p["lat"] = m_lat
        for p, T, m in esc:
            if "lat" in p:
                fora = T[~m]
                p["prim"]["indices"] = _ind(g, fora) if len(fora) else None
                T, m = T[p["lat"]], np.ones(int(p["lat"].sum()), bool)
                if not len(T):
                    continue
            uv = np.stack([(S(p["pw"]) - s0) / (s1 - s0), 1 - (p["pw"][:, 1] - y0) / (y1 - y0)], -1).astype(np.float32)
            vi = g.add_view(uv.tobytes(), 34962)
            j["accessors"].append({"bufferView": vi, "componentType": 5126, "count": len(uv), "type": "VEC2"}); au = len(j["accessors"]) - 1
            pr = dict(p["prim"]); at = {k: v for k, v in pr["attributes"].items() if k in ("POSITION", "NORMAL")}; at["TEXCOORD_0"] = au
            pr = {"attributes": at, "indices": _ind(g, T[m]), "material": novo, "mode": 4}
            j["meshes"][p["malha"]]["primitives"].append(pr)
            if "lat" in p:
                continue
            resto = T[~m]
            p["prim"]["indices"] = _ind(g, resto) if len(resto) else None
        if "%s_%s" % (cid, lado) in FUNDO:
            t3 = todos
            prim = []
            for l in (1, -1):
                w = t3[t3[:, :, 0].mean(1) * l > 0]
                la = np.concatenate([p["pw"][p["idx"].reshape(-1, 3)] for p in prs if p["mat"] is not None and M[p["mat"]]["name"] not in mats + somem + ["GLASS", "interior"]] + [np.zeros((1, 3, 3))])
                la = la[(np.abs(la.mean(1) - w.reshape(-1, 3).mean(0)) < [.45, .35, .5]).all(1)]
                Pf, Nf, Tf = chapa(w, sz, la)
                uv = np.stack([(S(Pf) - s0) / (s1 - s0), 1 - (Pf[:, 1] - y0) / (y1 - y0)], -1)
                at = {}
                for nome, d, tp in (("POSITION", Pf, "VEC3"), ("NORMAL", Nf, "VEC3"), ("TEXCOORD_0", uv, "VEC2")):
                    d = d.astype(np.float32); vi = g.add_view(np.ascontiguousarray(d).tobytes(), 34962)
                    ac = {"bufferView": vi, "componentType": 5126, "count": len(d), "type": tp}
                    if nome == "POSITION":
                        ac["min"] = d.min(0).tolist(); ac["max"] = d.max(0).tolist()
                    j["accessors"].append(ac); at[nome] = len(j["accessors"]) - 1
                prim.append({"attributes": at, "indices": _ind(g, Tf), "material": novo, "mode": 4})
            j["meshes"].append({"name": "fundo_lente_" + lado, "primitives": prim})
            j["nodes"].append({"name": "fundo_lente_" + lado, "mesh": len(j["meshes"]) - 1})
            j["scenes"][j.get("scene", 0)]["nodes"].append(len(j["nodes"]) - 1)
        for p in prs:
            if p["mat"] is not None and M[p["mat"]]["name"] in somem:
                T, m = na_caixa(p)
                c = p["pw"][T].mean(1); A = np.abs(P[:, 0])
                m &= (np.abs(c[:, 0]) > A.min() + .006) & (np.abs(c[:, 0]) < A.max() - .004) & (c[:, 1] > y0 + .008) & (c[:, 1] < y1 - .008)
                if m.any():
                    p["prim"]["indices"] = _ind(g, T[~m]) if (~m).any() else None
        for me in j["meshes"]:
            me["primitives"] = [p for p in me["primitives"] if p.get("indices", 0) is not None]
    if glb:
        for no in j["nodes"]:
            if "mesh" in no and not j["meshes"][no["mesh"]]["primitives"]:
                del no["mesh"]
        g.salvar(arq)


def _ind(g, T):
    b = np.ascontiguousarray(T.reshape(-1), np.uint32)
    vi = g.add_view(b.tobytes(), 34963)
    g.j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": len(b), "type": "SCALAR"})
    return len(g.j["accessors"]) - 1


# material que veio com nome errado: o jogo tratava como plástico fechado (o farol da Ranger era uma chapa)
RENOME = {"ranger": {"Plastic_Clear_Rainbow": "LENTE__farol"}}


def renomeia(cid):
    arq = os.path.join(RAIZ, "modelos/carros", cid + ".glb"); g = GLB(arq); n = 0
    for m in g.j["materials"]:
        if m.get("name") in RENOME[cid]:
            m["name"] = RENOME[cid][m["name"]]; n += 1
    if n:
        g.salvar(arq)
    print("  renomeados:", n)


if __name__ == "__main__":
    F = {c["id"]: c for c in json.load(open(os.path.join(RAIZ, "carros.json"), encoding="utf8"))}
    a = [x for x in sys.argv[1:] if not x.startswith("--")] or list(CARROS)
    for cid in a:
        print(cid)
        if cid in RENOME:
            renomeia(cid)
        if cid not in CARROS:
            continue
        carro(cid, F[cid], "--so-desenho" not in sys.argv)
