"""CORTAR TAMPA (30/12) — a tampa da caçamba que veio na mesma chapa do carro vira peça (PTR) e passa a abrir pra baixo.
A receita é o retângulo da tampa visto de trás: meia largura, altura de baixo e de cima (metros). Faz também a grossura da tampa,
a chapa de dentro e a beirada do vão. Uso: python3 ferramentas/cortar_tampa.py saveirog5"""
import json
import os
import sys

import numpy as np
from shapely.geometry import Polygon, box

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carros_novos_2912 import compactar, material, nova_malha  # noqa: E402
from g4_4portas import Peca, recortar  # noqa: E402
from glb_io import GLB  # noqa: E402
from portas import quat  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
# id: meia largura, y de baixo, y de cima, até que z é tampa (daí pra frente é caçamba), grossura
RECEITA = {"saveirog5": (0.583, 0.534, 1.0, -1.99, 0.045)}
FORA = ("GLASS", "TAIL", "LUZ", "LENTE")


def vira(T):       # (x, y, z) do carro -> (fundura pra trás, y, x): o recorte das portas trabalha em (z, y)
    return np.stack([-T[..., 2], T[..., 1], T[..., 0]], -1)


def desvira(T):
    return np.stack([T[..., 2], T[..., 1], -T[..., 0]], -1)


def main(cid):
    mx, y0, y1, zl, grossa = RECEITA[cid]
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    ms = g.j["materials"]
    if any("PTR__" in (n.get("name") or "") for n in g.j["nodes"]):
        sys.exit(cid + ": a tampa já foi cortada")
    pecas = [Peca(g, p) for p in g.primitivas() if len(p["idx"]) >= 3]
    vao = box(-mx, y0, mx, y1)
    tampa = vao.buffer(-0.003, join_style=2)
    escuro = material(g, "INTERIOR__porta_dentro", (0.045, 0.045, 0.048), 0, 0.8)
    pint = next(i for i, m in enumerate(ms) if m["name"].startswith("PAINT") and "liso" in m["name"])
    novas = {}

    def poe(onde, mat, T, N):
        if len(T):
            novas.setdefault((onde, mat), []).append((T, N))

    fora_z = []
    for q in pecas:
        if q.mn.split("__")[0] in FORA:
            continue
        T = vira(q.T)
        c = T.mean(1)
        s = (c[:, 0] > -zl) & (T[:, :, 1].max(1) > y0) & (T[:, :, 1].min(1) < y1) & (T[:, :, 2].max(1) > -mx) & (T[:, :, 2].min(1) < mx)
        if not s.any():
            continue
        N = vira(q.N)
        # vira() inverte a mão do triângulo? (x,y,z)->(-z,y,x) é giro puro: não inverte
        dt, dn = recortar(T[s], N[s], tampa, True)
        ft, fn = recortar(T[s], N[s], vao, False)
        if q.mn.startswith("PAINT"):
            fora_z.append(dt)
        poe("PTR", q.mat, desvira(dt), desvira(dn))
        q.T = np.concatenate([q.T[~s], desvira(ft)])
        q.N = np.concatenate([q.N[~s], desvira(fn)])
        q.mudou = True
        print("  %-28s %5d triângulos na tampa" % (q.mn[:28], len(dt)))
    P = np.concatenate(fora_z).reshape(-1, 3)

    # chapa de fora alisada: a fundura muda pouco com a largura e mais com a altura (as pontas dos triângulos deixavam ondulado)
    base = lambda x, y: np.stack([np.ones_like(x), x ** 2, y, y ** 2, y ** 3, x ** 2 * y], -1)
    Q = P[P[:, 0] > np.percentile(P[:, 0], 5) - .02]
    for _ in range(3):
        k_ = np.linalg.lstsq(base(Q[:, 2], Q[:, 1]), Q[:, 0], rcond=None)[0]
        r_ = Q[:, 0] - base(Q[:, 2], Q[:, 1]) @ k_
        Q = Q[r_ > -.012]                 # fica com a chapa de fora (o que está mais fundo é dobra)

    def fundo(x, y):
        return float(base(np.array(x, float), np.array(y, float)) @ k_)

    def faixa(onde, mat, pts, prof, n_fora):
        """beirada: do contorno até 'prof' pra dentro do carro"""
        T, N = [], []
        for (x0, ya), (x1, yb) in zip(pts, pts[1:]):
            za, zb = -fundo(x0, ya) + .001, -fundo(x1, yb) + .001
            a, b = np.array([x0, ya, za]), np.array([x1, yb, zb])
            c, d = b + [0, 0, prof], a + [0, 0, prof]
            n = np.array([yb - ya, -(x1 - x0), 0.0])
            n /= np.linalg.norm(n) + 1e-9
            m = np.array([(x0 + x1) / 2, (ya + yb) / 2, 0]) - [0, (y0 + y1) / 2, 0]
            if (n @ m > 0) != n_fora:
                n = -n
            for t in ([a, b, c], [a, c, d]):
                t = np.array(t)
                if np.cross(t[1] - t[0], t[2] - t[0]) @ n < 0:
                    t = t[::-1]
                T.append(t), N.append(np.tile(n, (3, 1)))
        poe(onde, mat, np.array(T), np.array(N))

    def volta(p):
        c = np.array(p.exterior.coords)
        L = [c[0]]
        for a, b in zip(c, c[1:]):
            n = max(1, int(np.hypot(*(b - a)) / .05))
            L += [a + (b - a) * k / n for k in range(1, n + 1)]
        return [tuple(v) for v in L]

    faixa("PTR", pint, volta(tampa), grossa, True)
    faixa("vao_tampa", pint, volta(vao), .06, False)
    # chapa de dentro da tampa (olha pra frente do carro)
    xs, ys = np.linspace(-mx + .003, mx - .003, 13), np.linspace(y0 + .003, y1 - .003, 6)
    Z = np.array([[-fundo(x, y) + grossa for x in xs] for y in ys])
    T, N = [], []
    for i in range(5):
        for k in range(12):
            a, b, c, d = ([xs[k + u], ys[i + v], Z[i + v, k + u]] for u, v in ((0, 0), (1, 0), (1, 1), (0, 1)))
            for t in ([a, b, c], [a, c, d]):
                t = np.array(t)
                n = np.cross(t[1] - t[0], t[2] - t[0])
                T.append(t if n[2] > 0 else t[::-1]), N.append(np.tile([0, 0, 1.0], (3, 1)))
    poe("PTR", escuro, np.array(T), np.array(N))
    for q in pecas:
        if q.mudou:
            q.gravar(g)
    for (onde, mat), L in novas.items():
        T, N = np.concatenate([a for a, _ in L]), np.concatenate([b for _, b in L])
        nova_malha(g, ("%s__%s" if onde == "PTR" else "%s_%s") % (onde, ms[mat]["name"].replace("__", "_")[:24]), T.reshape(-1, 3), np.arange(len(T) * 3).reshape(-1, 3), mat, N.reshape(-1, 3))
    compactar(g)
    g.salvar(arq)
    cj = os.path.join(RAIZ, "carros.json")
    carros = json.load(open(cj, encoding="utf8"))
    e = next(c for c in carros if c["id"] == cid)
    zb = -fundo(0, y0)
    e.setdefault("partes", {})["tras"] = {"nome": "tampa da caçamba", "p": [["PTR", [0.0, round(y0, 3), round(float(zb), 3)], quat([1, 0, 0], -88)]]}
    print("cole no carros.json, em partes:", json.dumps(e["partes"]["tras"], ensure_ascii=False))    # o arquivo tem listas numa linha só: não regrava inteiro
    print(cid, "tampa cortada; dobradiça em z", round(float(zb), 3), "dentro em z", Z.min().round(3), Z.max().round(3))


if __name__ == "__main__":
    for i in sys.argv[1:]:
        main(i)
