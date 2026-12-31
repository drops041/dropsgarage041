"""PORTA COM SOM (30/12): mede o forro das portas da frente pra encaixar o painel de 6x9 do trio goiano.
Grava scripts/portas_som.json: id -> {"PFL": [z0, z1, y0, y1, x do painel, x da chapa], ...} (metros, porta fechada).
Uso: python3 ferramentas/medir_porta_som.py            (todos os carros com porta que abre)"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_io import GLB  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PASSO = 0.02
FUNDO_MAX = 0.24         # caixa mais grossa que isso entra na perna do motorista


def mapa(T, zs, ys, sinal):
    """pra cada (z, y): o x mais perto do meio do carro e o mais longe"""
    den = np.full((len(zs), len(ys)), np.nan)
    fora = np.full_like(den, np.nan)
    for t in T:
        z, y, x = t[:, 2], t[:, 1], t[:, 0] * sinal
        i0, i1 = np.searchsorted(zs, z.min()), np.searchsorted(zs, z.max())
        k0, k1 = np.searchsorted(ys, y.min()), np.searchsorted(ys, y.max())
        if i0 == i1 or k0 == k1:
            continue
        Z, Y = np.meshgrid(zs[i0:i1], ys[k0:k1], indexing="ij")
        d = (y[1] - y[2]) * (z[0] - z[2]) + (z[2] - z[1]) * (y[0] - y[2])
        if abs(d) < 1e-12:
            continue
        a = ((y[1] - y[2]) * (Z - z[2]) + (z[2] - z[1]) * (Y - y[2])) / d
        b = ((y[2] - y[0]) * (Z - z[2]) + (z[0] - z[2]) * (Y - y[2])) / d
        c = 1 - a - b
        ok = (a >= 0) & (b >= 0) & (c >= 0)
        X = np.where(ok, a * x[0] + b * x[1] + c * x[2], np.nan)
        den[i0:i1, k0:k1] = np.fmin(den[i0:i1, k0:k1], X)
        fora[i0:i1, k0:k1] = np.fmax(fora[i0:i1, k0:k1], X)
    return den, fora


saida = {}
for c in json.load(open(os.path.join(RAIZ, "carros.json"), encoding="utf8")):
    pp = (c.get("partes") or {}).get("portas")
    if not pp:
        continue
    g = GLB(os.path.join(RAIZ, "modelos", "carros", c["id"] + ".glb"))
    ms = [m.get("name") or "" for m in g.j["materials"]]
    prims = [p for p in g.primitivas() if len(p["idx"]) >= 3]
    r = {}
    for item in pp["p"]:
        k = item[0]
        if k not in ("PFL", "PFR"):
            continue
        s = 1.0 if item[1][0] > 0 else -1.0
        T, V = [], []
        for p in prims:
            if k + "__" in p["nome"]:
                t = p["pw"][p["idx"].reshape(-1, 3)]
                (V if ms[p["mat"]].startswith("GLASS") else T).append(t)
        if not T:
            continue
        T = np.concatenate(T)
        lo, hi = T.reshape(-1, 3).min(0), T.reshape(-1, 3).max(0)
        zs, ys = np.arange(lo[2], hi[2], PASSO), np.arange(lo[1], hi[1], PASSO)
        den, fora = mapa(T, zs, ys, s)
        cheio = ~np.isnan(fora)
        vid = min(v.reshape(-1, 3)[:, 1].min() for v in V) if V else hi[1]
        # cintura: última altura em que a porta é cheia de ponta a ponta
        larg = cheio.mean(0)
        melhor = (0, 0)                              # maior trecho seguido em que a porta é cheia
        i = 0
        while i < len(ys):
            f = i
            while f < len(ys) and larg[f] > .72:
                f += 1
            if f - i > melhor[1] - melhor[0]:
                melhor = (i, f)
            i = f + 1
        k0, k1 = melhor[0], melhor[1] - 1
        y1 = min(ys[k1], lo[1] + .62 * (hi[1] - lo[1])) - .05
        y0 = ys[k0] + .06
        lin = cheio[:, (ys > y0) & (ys < y1)].mean(1) > .9
        zok = zs[lin]
        if not len(zok) or y1 - y0 < .25:
            print(c["id"], k, "não coube", round(y0, 2), round(y1, 2))
            continue
        z0, z1 = zok.min() + .05, zok.max() - .07
        q = (zs > z0) & (zs < z1)
        w = (ys > y0) & (ys < y1)
        x_ch = np.nanmedian(fora[np.ix_(q, w)])
        x_in = max(np.nanpercentile(den[np.ix_(q, w)], .7) - .008, x_ch - FUNDO_MAX)
        r[k] = [round(float(v), 3) for v in (z0, z1, y0, y1, x_in * s, x_ch * s)]
        print("%-13s %s  z %.2f..%.2f (%.2f m)  y %.2f..%.2f (%.2f m)  painel x %.3f chapa %.3f" % (c["id"], k, z0, z1, z1 - z0, y0, y1, y1 - y0, x_in, x_ch))
    if r:
        saida[c["id"]] = r
open(os.path.join(RAIZ, "scripts", "portas_som.json"), "w").write("{\n" + ",\n".join('"%s": %s' % (k, json.dumps(v)) for k, v in saida.items()) + "\n}\n")
