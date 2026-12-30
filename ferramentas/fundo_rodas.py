#!/usr/bin/env python3
"""(30/12) espaço que cada roda deixa pro freio. Grava em modelos/carros/suspensao/medidas.json:
  "rodas": {id: {"b": costas dos raios em cada faixa de raio (FAIXAS), em larguras de roda, "r": raio livre dentro do tambor}}
  "freio": o quanto o freio sai pra fora em cada faixa, em raios do disco (FAIXAS da pinça: 0 a 1,2)
O jogo (scripts/suspensao_carro.gd) empurra o freio pra dentro até nenhuma faixa encostar. Rodar quando entrar roda nova; com --prova
mostra a menor folga de cada uma. As caixas de roda dos carros ("carros") vêm de ferramentas/medir_caixa_roda.gd."""
import glob
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_io import GLB  # noqa: E402

PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "modelos")
ARQ = os.path.join(PASTA, "carros", "suspensao", "medidas.json")
N = 24                                   # faixas de 0 a 1 (raio da roda) e de 0 a 1,2 (raio do disco)


def pontos(T, passo=0.012):
    """pontos espalhados nos triângulos (pra faixa nenhuma ficar sem amostra) e a normal de cada um"""
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    a = np.linalg.norm(n, axis=1)
    n = n / np.maximum(a, 1e-12)[:, None]
    q = np.minimum(np.ceil(a / 2 / passo ** 2).astype(int), 400)
    i = np.repeat(np.arange(len(T)), q)
    rng = np.random.default_rng(1)
    u, v = rng.random(len(i)), rng.random(len(i))
    f = u + v > 1
    u[f], v[f] = 1 - u[f], 1 - v[f]
    P = T[i, 0] + (T[i, 1] - T[i, 0]) * u[:, None] + (T[i, 2] - T[i, 0]) * v[:, None]
    return np.concatenate([P, T.reshape(-1, 3)]), np.concatenate([n[i], np.repeat(n, 3, 0)])


def medir(arq):
    g = GLB(arq)
    P, M = [], []
    for p in g.primitivas():
        a, b = pontos(p["pw"][p["idx"].reshape(-1, 3)].astype(float))
        P.append(a); M.append(b)
    P, M = np.concatenate(P), np.concatenate(M)
    r = np.hypot(P[:, 1], P[:, 2])
    th = ((np.arctan2(P[:, 2], P[:, 1]) / (2 * np.pi) + 0.5) * 240).astype(int) % 240
    rad = np.abs(M[:, 0]) < 0.45                 # parede do tambor: olha pro eixo
    # tambor: em cada x, o raio onde a volta inteira é parede
    livre = 1.0
    for x0 in np.arange(-0.5, 0.3, 0.05):
        q = rad & (P[:, 0] >= x0) & (P[:, 0] < x0 + 0.05) & (r > 0.6) & (r < 0.97)
        for r0 in np.arange(0.6, 0.97, 0.02):
            s = q & (r >= r0) & (r < r0 + 0.02)
            if len(np.unique(th[s])) > 200:
                livre = min(livre, r0)
                break
    b = np.full(N, 9.0)
    frente = np.full((N, 240), -9.0)
    k = np.minimum((r * N).astype(int), N - 1)
    np.maximum.at(frente, (k, th), P[:, 0])
    # costas: de cada pedaço (faixa, ângulo) da face, o ponto mais fundo que ainda é do raio (até 0,28 da frente dele); parede de tambor não conta
    ok = (P[:, 0] > frente[k, th] - 0.28) & ~(rad & (r > livre - 0.03))
    np.minimum.at(b, k[ok], P[ok, 0])
    tem = frente > -9
    # pedaço onde só se vê o tambor/fundo (vão entre os raios) não é raio
    return b, float(livre), frente, tem


def freio():
    g = GLB(os.path.join(PASTA, "carros", "suspensao", "freio.glb"))
    F = np.concatenate([pontos(p["pw"][p["idx"].reshape(-1, 3)].astype(float))[0] for p in g.primitivas()])
    r = np.hypot(F[:, 1], F[:, 2])
    out = np.full(N, -9.0)
    np.maximum.at(out, np.minimum((r / 1.2 * N).astype(int), N - 1), F[:, 0])
    return out


def tamanho(ra, livre):
    return min(max((ra * min(0.90, livre - 0.02) - 0.008) / 1.17, 0.08), 0.165)


def entra(b, fr, ra, L, R):
    """quanto o meio do disco entra (m) a partir do meio da roda"""
    d = -0.01
    for i in range(N):
        if fr[i] < -5:
            continue
        r0, r1 = i / N * 1.2 * R / ra, (i + 1) / N * 1.2 * R / ra
        for k in range(int(r0 * N), min(int(np.ceil(r1 * N)), N)):
            if b[k] < 5:
                d = max(d, fr[i] * R - b[k] * L + 0.006)
    return min(d, L * 0.5 + 0.06)


if __name__ == "__main__":
    m = json.load(open(ARQ)) if os.path.exists(ARQ) else {}
    fr = freio()
    m["freio"] = [round(float(x), 3) for x in fr]
    m["rodas"] = {}
    ruim = []
    for f in sorted(glob.glob(os.path.join(PASTA, "rodas", "*.glb"))):
        c = os.path.basename(f)[:-4]
        if c.endswith("_web"):
            continue
        b, livre, frente, tem = medir(f)
        m["rodas"][c] = {"b": [round(float(x), 3) for x in b], "r": round(livre, 3)}
        pior, dmax = 9.0, 0.0
        for aro in (13, 15, 17, 19, 22):
            for tala in (5.5, 7.5, 10.0):
                ra, L = aro * 0.0127, tala * 0.0254
                R = tamanho(ra, livre)
                d = entra(b, fr, ra, L, R)
                dmax = max(dmax, d - L * 0.5)
                for i in range(N):                       # prova: a frente do raio tem que ficar na frente do freio
                    if fr[i] < -5:
                        continue
                    for k in range(int(i / 20 * R / ra * N), min(int(np.ceil((i + 1) / 20 * R / ra * N)), N)):
                        if tem[k].any():
                            pior = min(pior, (frente[k][tem[k]].min() * L - (fr[i] * R - d)) * 1000)
        ruim.append((round(pior, 1), c, round(livre, 2), round(dmax * 1000)))
    json.dump(m, open(ARQ, "w"), indent=0, sort_keys=True)
    ruim.sort()
    print(len(ruim), "rodas; menor folga (mm):", ruim[:40] if "--prova" in sys.argv else ruim[:5])
