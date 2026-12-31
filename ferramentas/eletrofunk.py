#!/usr/bin/env python3
"""ELETROFUNK DA CASA (30/12): três músicas feitas só com conta, sem amostra de ninguém, pra tocar no jogo sem problema de direito autoral.
uso: python3 ferramentas/eletrofunk.py pasta   ->  fervo_na_cic.wav, paredao_da_drops.wav, rebaixada.wav"""
import os
import sys

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
rng = np.random.default_rng(41)
hz = lambda m: 440.0 * 2 ** ((np.asarray(m, float) - 69) / 12)
T = lambda s: np.arange(int(s * SR)) / SR


def filtro(x, tipo, f, ordem=2):
    f = np.clip(np.atleast_1d(f) / (SR / 2), 1e-4, .99)
    return sosfilt(butter(ordem, f if len(f) > 1 else f[0], tipo, output="sos"), x, axis=0)


def serra(f, n, fase=0.0):
    """dente de serra sem chiado de quina (polyBLEP)"""
    dt = np.broadcast_to(np.asarray(f, float) / SR, (n,))
    p = (fase + np.cumsum(dt)) % 1.0
    y = 2 * p - 1
    a, b = p < dt, p > 1 - dt
    t = np.where(a, p / dt, 0)
    y -= np.where(a, t + t - t * t - 1, 0)
    t = np.where(b, (p - 1) / dt, 0)
    return y - np.where(b, t * t + t + t + 1, 0)


def quadrada(f, n, fase=0.0):
    return (serra(f, n, fase) - serra(f, n, fase + .5)) * .5


def env(n, a, d, s=0.0, r=.02):
    t = np.arange(n) / SR
    e = np.minimum(t / a, 1) * (s + (1 - s) * np.exp(-np.maximum(t - a, 0) / d))
    k = int(r * SR)
    e[-k:] *= np.linspace(1, 0, k)
    return e


# ---------------------------------------------------------------- bateria
def bumbo(peso=1.0):
    t = T(.42)
    f = 46 + 170 * np.exp(-t * 38) + 60 * np.exp(-t * 9)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7.5)
    x = np.tanh(x * (2.2 + peso)) * .9
    c = rng.normal(0, 1, len(t)) * np.exp(-t * 420)
    return x + filtro(c, "high", 2500) * .25


def palma():
    t = T(.28)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 190), 0) for d in (0, .010, .021)) + np.where(t >= .028, np.exp(-(t - .028) * 22), 0) * .8
    return filtro(rng.normal(0, 1, len(t)) * e, "band", [900, 4200]) * .85


def caixa(tom=190):
    """a caixa seca do tamborzão: pele afinada com chiado curto"""
    t = T(.20)
    f = tom * (1 + .7 * np.exp(-t * 60))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 26)
    r = filtro(rng.normal(0, 1, len(t)), "band", [1500, 8000]) * np.exp(-t * 34)
    return np.tanh((x * .9 + r * .8) * 1.8) * .7


def atabaque(tom):
    t = T(.22)
    f = tom * (1 + .35 * np.exp(-t * 45))
    return np.tanh(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 17) * 1.6) * .6


def chimbal(aberto=False):
    t = T(.22 if aberto else .05)
    x = sum(quadrada(f, len(t), rng.random()) for f in (3170, 4020, 5480, 6230, 7110)) * .15 + rng.normal(0, .5, len(t))
    return filtro(x * np.exp(-t * (16 if aberto else 95)), "high", 7500) * .5


def prato():
    t = T(2.2)
    return filtro(rng.normal(0, 1, len(t)) * np.exp(-t * 2.2), "high", 4500) * .4


def subida(s):
    t = T(s)
    x = rng.normal(0, 1, len(t))
    o = np.zeros_like(x)
    k = 24
    for i in range(k):
        a, b = i * len(t) // k, (i + 1) * len(t) // k
        f = 500 * (16 ** (i / k))
        o[a:b] = filtro(x[max(0, a - 400):b], "band", [f, min(f * 2.2, 18000)])[-(b - a):]
    return o * (t / s) ** 2 * .7


# ---------------------------------------------------------------- vozes
def super_serra(m, dur, brilho=1.0, solta=.16):
    n = int(dur * SR)
    L, R = np.zeros(n), np.zeros(n)
    for i, c in enumerate((-.17, -.10, -.045, 0, .05, .11, .18)):
        s = serra(hz(m + c), n, rng.random())
        p = .5 + .42 * (1 if i % 2 else -1) * (abs(c) / .18)
        L += s * (1 - p)
        R += s * p
    x = np.stack([L, R], 1) * .30
    cheio, escuro = filtro(x, "low", 9000 * brilho), filtro(x, "low", 900)
    e = np.exp(-np.arange(n) / SR / solta)[:, None]
    return (cheio * e + escuro * (1 - e)) * env(n, .004, solta * 2.2, .25)[:, None]


def buzina(m, dur):
    """cornetinha do funk: quadrada com vibrato e ataque de baixo pra cima"""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(m) * 2 ** ((-1.2 * np.exp(-t * 55) + .10 * np.sin(2 * np.pi * 6.2 * t) * np.minimum(t * 5, 1)) / 12)
    x = quadrada(f, n) * .6 + serra(f * 1.004, n, .3) * .4 + quadrada(f * 2.003, n, .1) * .18
    x = np.tanh(filtro(filtro(x, "low", 5200), "high", 260) * 1.5) * env(n, .005, .22, .45, .03)
    return np.stack([x, np.roll(x, 210)], 1) * .5


def sineta(m, dur):
    """sineta (cowbell) afinada, a do phonk"""
    n = int(dur * SR)
    f = hz(m)
    x = quadrada(f, n) + quadrada(f * 1.4836, n, .2) * .75
    x = filtro(x, "band", [max(f * .8, 200), 6500]) * env(n, .002, .13, .05)
    x = np.tanh(x * 2.4) * .5
    return np.stack([x, np.roll(x, 130)], 1)


def voz(m, dur, vogal="e", desce=0.0):
    """grito picotado: serra passando por duas ressonâncias de vogal"""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(m) * 2 ** ((-2.0 * np.exp(-t * 40) - desce * t / dur + .12 * np.sin(2 * np.pi * 5.5 * t)) / 12)
    x = serra(f, n) + serra(f * 1.007, n, .4) * .6 + rng.normal(0, .06, n)
    o = sum(g * filtro(x, "band", [c * .88, c * 1.13]) for c, g in {"e": [(480, 1), (1900, .8), (2600, .5)], "a": [(760, 1), (1250, .8), (2600, .35)], "o": [(480, 1), (880, .8), (2500, .2)]}[vogal])
    o = np.tanh(o * 1.6) * env(n, .008, .20, .5, .03)
    return np.stack([o, np.roll(o, 330)], 1) * .8


def grave(m, dur, sujo=1.6, cai=.5):
    """808: seno que escorrega, com sujeira pra aparecer até em caixinha"""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(m) * (1 + .9 * np.exp(-t * 50))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR)
    x = np.tanh(x * sujo) / np.tanh(sujo) * env(n, .003, cai, .15, .03)
    return x * .9 + filtro(np.tanh(x * 6), "band", [160, 900]) * .16


# ---------------------------------------------------------------- mesa
class Musica:
    def __init__(self, bpm, compassos):
        self.p = 60 / bpm / 4                          # duração de um dezesseis avos
        self.n = int((compassos * 16 * self.p + 3) * SR)
        self.c = {k: np.zeros((self.n, 2)) for k in ("bat", "bumbo", "grave", "mel", "fundo", "efx")}
        self.bombeia = np.ones(self.n)

    def poe(self, canal, x, comp, passo, vol=1.0, pan=0.0):
        i = int(round((comp * 16 + passo) * self.p * SR))
        if x.ndim == 1:
            x = np.stack([x * min(1, 1 - pan), x * min(1, 1 + pan)], 1)
        f = min(self.n, i + len(x))
        if i < f:
            self.c[canal][i:f] += x[:f - i] * vol
        if canal == "bumbo":                           # o bumbo abre espaço: tudo abaixa e volta (o "puxa" do eletrofunk)
            k = min(self.n - i, int(.26 * SR))
            self.bombeia[i:i + k] = np.minimum(self.bombeia[i:i + k], .18 + .82 * (np.arange(k) / (.26 * SR)) ** 1.3)

    def fecha(self):
        b = self.bombeia[:, None]
        eco = np.zeros_like(self.c["mel"])
        d = int(self.p * 3 * SR)
        s = self.c["mel"] * .28
        for _ in range(4):
            s = np.roll(s[:, ::-1], d, 0)
            s[:d] = 0
            s = filtro(s, "low", 4200) * .55
            eco += s
        t = T(1.1)
        ir = np.stack([rng.normal(0, 1, len(t)), rng.normal(0, 1, len(t))], 1) * np.exp(-t * 5.5)[:, None]
        ir = filtro(filtro(ir, "low", 6500), "high", 350)
        ir /= np.sqrt((ir ** 2).sum(0))
        seco = self.c["mel"] * .55 + self.c["fundo"] * .5 + self.c["bat"] * .22 + self.c["efx"] * .3
        sala = np.stack([fftconvolve(seco[:, k], ir[:, k])[:self.n] for k in (0, 1)], 1) * .55
        fundo, gr = filtro(self.c["fundo"], "high", 240), self.c["grave"]
        gr = gr - filtro(gr, "band", [115, 260]) * .55                        # tira o embolado entre o grave e o médio
        mel = self.c["mel"] + filtro(self.c["mel"], "band", [1500, 6500]) * .45  # melodia na frente
        x = self.c["bumbo"] * .95 + self.c["bat"] * .62 + gr * .78 * (.35 + .65 * b) + (mel * .80 + eco * .9) * (.45 + .55 * b) + (fundo * .62 + sala) * b + self.c["efx"] * .55
        x = filtro(x, "high", 28)
        x = x / np.percentile(np.abs(x), 99.6) * .72
        # compressor de todas as frequências e teto macio
        e = np.sqrt(filtro((x ** 2).mean(1), "low", 9).clip(1e-9))
        x *= (np.minimum(1, (.30 / e.clip(1e-4)) ** .35))[:, None]
        x = np.tanh(x * 1.1)
        x /= np.abs(x).max() / .97
        k = int(1.6 * SR)
        fim = np.where(np.abs(x).max(1) > .004)[0][-1]
        x = x[:min(fim + 1, len(x))]
        x[-k:] *= np.linspace(1, 0, k)[:, None]
        return x


def batida(m, c, tipo, forte=True, virada=False):
    """um compasso de bateria. 'reto' = bumbo em todos os tempos; 'tambor' = tamborzão; 'mega' = os dois juntos"""
    if tipo in ("reto", "mega"):
        for s in (0, 4, 8, 12):
            m.poe("bumbo", BUMBO, c, s)
    if tipo == "tambor":
        for s in (0, 8, 10) if c % 2 else (0, 6, 8):
            m.poe("bumbo", BUMBO, c, s)
    if tipo in ("tambor", "mega"):
        for s, v in ((3, .8), (6, .95), (11, .7), (14, .95)) if c % 2 == 0 else ((3, .8), (6, .95), (10, .6), (12, .95), (14, .5)):
            m.poe("bat", CAIXA, c, s, v * .9)
        for s, f, v in ((2, 0, .35), (5, 1, .4), (7, 0, .3), (9, 1, .4), (13, 0, .4), (15, 1, .45)):
            m.poe("bat", TAMB[f], c, s, v, -.4 if f else .4)
    if forte:
        for s in (4, 12):
            m.poe("bat", PALMA, c, s, .9)
        for s in (2, 6, 10, 14):
            m.poe("bat", ABERTO, c, s, .55)
    for s in range(16):
        m.poe("bat", FECHADO, c, s, (.42 if s % 4 == 0 else .22 + .14 * rng.random()), .25)
    if virada:
        for i, s in enumerate(np.r_[8:12:1, 12:16:.5]):
            m.poe("bat", CAIXA, c, s, .35 + .05 * i)


BUMBO, PALMA, CAIXA, ABERTO, FECHADO = bumbo(), palma(), caixa(), chimbal(True), chimbal()
TAMB = [atabaque(330), atabaque(245)]


def tocar(m, canal, som, c, notas, vol=1.0, oit=0, dur=1.7, **k):
    for s, n in notas:
        m.poe(canal, som(n + oit, dur * m.p, **k), c, s, vol)


def fervo():
    """130 bpm, lá menor, alegre: supersserra puxada e cornetinha"""
    m = Musica(130, 60)
    ac = [(57, 60, 64), (53, 57, 60), (48, 55, 64), (55, 59, 62)]
    bx = [33, 29, 36, 31]
    r = [[(0, 81), (3, 81), (6, 84), (8, 83), (11, 79), (14, 76)], [(0, 81), (3, 81), (6, 84), (8, 81), (11, 79), (14, 77)],
         [(0, 79), (3, 79), (6, 84), (8, 83), (11, 79), (14, 76)], [(0, 83), (3, 83), (6, 86), (8, 83), (11, 81), (12, 79), (14, 74)]]
    r2 = [[(0, 76), (2, 76), (3, 81), (6, 81), (8, 84), (10, 83), (11, 81), (14, 79)], [(0, 77), (2, 77), (3, 81), (6, 81), (8, 84), (10, 83), (11, 81), (14, 77)],
          [(0, 76), (2, 76), (3, 79), (6, 79), (8, 84), (10, 86), (11, 84), (14, 83)], [(0, 74), (2, 74), (3, 79), (6, 79), (8, 83), (10, 86), (12, 83), (14, 80)]]

    def fundo(c, v):
        for n in ac[c % 4]:
            m.poe("fundo", super_serra(n, 15.5 * m.p, .45, .9), c, 0, v)

    def baixo(c, v=1.0):
        for s in (2, 3, 6, 7, 10, 11, 14, 15):
            m.poe("grave", grave(bx[c % 4] + (12 if s % 4 == 3 else 0), .95 * m.p, 2.4, .16), c, s, v * (.8 if s % 4 == 3 else 1))
    for c in range(0, 8):
        tocar(m, "mel", super_serra, c, r[c % 4], .35 + .05 * c, 0, 1.5, brilho=.18 + .10 * c, solta=.10)
        fundo(c, .25)
        if c >= 4:
            batida(m, c, "reto", False)
    for c in range(8, 12):
        tocar(m, "mel", super_serra, c, r[c % 4], .7, 0, 1.4)
        for s in np.arange(0, 16, 4 if c < 9 else 2 if c < 11 else 1):
            m.poe("bat", CAIXA, c, s, .3 + .1 * (c - 8))
    m.poe("efx", subida(4 * 16 * m.p), 8, 0)
    for ini, mel in ((12, r), (40, r2)):
        m.poe("efx", prato(), ini, 0)
        for c in range(ini, ini + 16):
            q = c - ini
            batida(m, c, "reto" if q < 8 else "mega", True, q in (7, 15))
            baixo(c)
            fundo(c, .55)
            tocar(m, "mel", super_serra, c, mel[c % 4], .85, 0, 1.6)
            if q >= 8:
                tocar(m, "mel", buzina, c, (r2 if mel is r else r)[c % 4], .38, 0, 1.4)
            if q % 4 == 3:
                m.poe("mel", voz(69, 1.6 * m.p, "e"), c, 12, .8)
                m.poe("mel", voz(72, 1.8 * m.p, "e"), c, 14, .8)
            if q == 8:
                m.poe("efx", prato(), c, 0, .8)
    for c in range(28, 40):
        q = c - 28
        fundo(c, .7)
        tocar(m, "mel", buzina, c, r2[c % 4], .55, -12 if q < 4 else 0, 1.8)
        if 4 <= q < 8:
            batida(m, c, "tambor", False)
        if q >= 8:
            for s in np.arange(0, 16, 4 if q < 9 else 2 if q < 11 else 1):
                m.poe("bat", CAIXA, c, s, .3 + .1 * (q - 8))
    m.poe("efx", subida(4 * 16 * m.p), 36, 0)
    for c in range(56, 60):
        batida(m, c, "reto", c < 58)
        tocar(m, "mel", super_serra, c, r[c % 4], .6 - .1 * (c - 56), 0, 1.4, brilho=.6 - .13 * (c - 56))
    m.poe("bumbo", BUMBO, 60, 0)
    m.poe("efx", prato(), 60, 0)
    return m.fecha()


def paredao():
    """132 bpm, fá menor, pesado: tamborzão, 808 suja e sineta. Feito pro sub trabalhar"""
    m = Musica(132, 56)
    r = [[(0, 77), (2, 77), (3, 80), (6, 77), (8, 78), (10, 77), (12, 75), (14, 77)], [(0, 77), (2, 77), (3, 80), (6, 82), (8, 80), (10, 78), (12, 77), (14, 73)]]
    r2 = [[(0, 65), (3, 65), (6, 68), (8, 66), (11, 65), (14, 63)], [(0, 65), (3, 65), (6, 70), (8, 68), (11, 66), (14, 61)]]
    g = [[(0, 29), (3, 29), (6, 32), (8, 30), (11, 29), (14, 27)], [(0, 29), (3, 29), (6, 34), (8, 32), (10, 30), (12, 25), (14, 27)]]

    def base(c, v=1.0):
        for s, n in g[c % 2]:
            m.poe("grave", grave(n, 2.7 * m.p, 3.2, .30), c, s, v)
    for c in range(0, 8):
        tocar(m, "mel", sineta, c, r[c % 2], .35 + .05 * c, 0, 1.6)
        if c >= 4:
            batida(m, c, "tambor", False, c == 7)
        if c % 4 == 3:
            m.poe("mel", voz(65, 3 * m.p, "a", 3), c, 12, .8)
    m.poe("efx", subida(4 * 16 * m.p), 4, 0)
    for ini in (8, 36):
        m.poe("efx", prato(), ini, 0)
        for c in range(ini, ini + 16):
            q = c - ini
            batida(m, c, "tambor" if q < 8 else "mega", q >= 8, q in (7, 15))
            base(c)
            if q % 8 < 4 or q >= 8:
                tocar(m, "mel", sineta, c, r[c % 2], .75, 0, 1.6)
            if q >= 4:
                tocar(m, "mel", buzina, c, r2[c % 2], .55, 0 if ini == 8 else 12, 2.2)
            for s, v in ((4, "e"), (7, "a")) if q % 4 == 1 else ((12, "o"), (14, "o")) if q % 4 == 3 else ():
                m.poe("mel", voz(65, 1.7 * m.p, v), c, s, .85)
            if q == 8:
                m.poe("efx", prato(), c, 0, .8)
    for c in range(24, 36):
        q = c - 24
        tocar(m, "mel", buzina, c, r2[c % 2], .6, 0, 2.2)
        for n in (53, 56, 60):
            m.poe("fundo", super_serra(n - (2 if c % 4 == 3 else 0), 15.5 * m.p, .35, 1.0), c, 0, .6)
        if q >= 4:
            tocar(m, "mel", sineta, c, r[c % 2], .3 + .05 * q, 0, 1.6)
        if q >= 8:
            for s in np.arange(0, 16, 4 if q < 9 else 2 if q < 11 else 1):
                m.poe("bat", CAIXA, c, s, .3 + .1 * (q - 8))
        elif q >= 4:
            base(c, .8)
    m.poe("efx", subida(4 * 16 * m.p), 32, 0)
    for c in range(52, 56):
        batida(m, c, "tambor", False, c == 55)
        base(c, .9)
    m.poe("bumbo", BUMBO, 56, 0)
    m.poe("efx", prato(), 56, 0)
    return m.fecha()


def rebaixada():
    """128 bpm, sol menor, de rolê: baixo no contratempo, acorde picotado e melodia aberta"""
    m = Musica(128, 60)
    ac = [(55, 58, 62, 65), (51, 55, 58, 62), (46, 53, 58, 62), (53, 57, 60, 65)]
    bx = [31, 27, 34, 29]
    pic = (0, 3, 6, 10, 12)
    r = [[(0, 74), (4, 77), (6, 79), (10, 77), (12, 74)], [(0, 75), (4, 77), (6, 79), (10, 82), (12, 79)], [(0, 77), (4, 74), (6, 77), (10, 79), (12, 77)], [(0, 72), (4, 74), (6, 77), (10, 76), (12, 72), (14, 70)]]

    def acorde(c, v, b=.6):
        for s in pic:
            for n in ac[c % 4]:
                m.poe("fundo", super_serra(n + 12, 1.9 * m.p, b, .12), c, s, v * .55)

    def baixo(c):
        for s in (2, 6, 10, 14):
            m.poe("grave", grave(bx[c % 4], 1.9 * m.p, 2.2, .25), c, s)
        m.poe("grave", grave(bx[c % 4] + 12, .9 * m.p, 2.2, .12), c, 15, .7)
    for c in range(0, 8):
        acorde(c, .5 + .05 * c, .2 + .06 * c)
        if c >= 4:
            batida(m, c, "reto", False, c == 7)
            tocar(m, "mel", super_serra, c, r[c % 4], .3 + .06 * c, 0, 2.6, brilho=.35, solta=.25)
    m.poe("efx", subida(4 * 16 * m.p), 4, 0)
    for ini in (8, 40):
        m.poe("efx", prato(), ini, 0)
        for c in range(ini, ini + 16):
            q = c - ini
            batida(m, c, "reto" if q < 8 else "mega", True, q in (7, 15))
            baixo(c)
            acorde(c, .9)
            tocar(m, "mel", super_serra, c, r[c % 4], .8, 0, 3.0, solta=.28)
            if q >= 8:
                tocar(m, "mel", buzina, c, r[c % 4], .30, 12 if ini == 40 else 0, 2.0)
            if q % 8 == 7:
                for s, n in ((8, 67), (10, 67), (12, 70), (14, 72)):
                    m.poe("mel", voz(n, 1.7 * m.p, "a"), c, s, .8)
    for c in range(24, 40):
        q = c - 24
        for n in ac[c % 4]:
            m.poe("fundo", super_serra(n, 15.6 * m.p, .4, 1.1), c, 0, .6)
        tocar(m, "mel", buzina if q < 8 else super_serra, c, r[c % 4], .6, 0, 3.4)
        if 4 <= q < 12:
            batida(m, c, "tambor", False, q == 11)
        if q >= 12:
            for s in np.arange(0, 16, 4 if q < 13 else 2 if q < 15 else 1):
                m.poe("bat", CAIXA, c, s, .3 + .1 * (q - 12))
    m.poe("efx", subida(4 * 16 * m.p), 36, 0)
    for c in range(56, 60):
        batida(m, c, "reto", c < 58)
        acorde(c, .8 - .15 * (c - 56), .6 - .12 * (c - 56))
    m.poe("bumbo", BUMBO, 60, 0)
    m.poe("efx", prato(), 60, 0)
    return m.fecha()


if __name__ == "__main__":
    import wave
    pasta = sys.argv[1]
    os.makedirs(pasta, exist_ok=True)
    for nome, f in (("fervo_na_cic", fervo), ("paredao_da_drops", paredao), ("rebaixada", rebaixada)):
        x = f()
        with wave.open(os.path.join(pasta, nome + ".wav"), "wb") as w:
            w.setnchannels(2), w.setsampwidth(2), w.setframerate(SR)
            w.writeframes((x * 32000).astype("<i2").tobytes())
        print(nome, "%.1f s" % (len(x) / SR))
