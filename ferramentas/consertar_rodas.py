#!/usr/bin/env python3
"""(30/12) conserta roda antiga com o tambor serrilhado ou a beirada mastigada: fica a face do modelo, e a aba e o tambor viram peças
torneadas lisas. Lê de uma pasta com os .glb de antes e grava em modelos/rodas. uso: consertar_rodas.py pasta_de_antes [ids]"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import roda_gota as RG  # noqa: E402
from glb_io import GLB  # noqa: E402
from rodas_2912 import gravar  # noqa: E402

# id -> (raio até onde a face fica, x de onde pra trás a parede de fora sai, quanto a face cresce, tipo do tambor, perfil)
LISA = [(1.0, 0.440), (1.0, 0.488), (0.992, 0.500), (0.972, 0.500), (0.962, 0.488), (0.956, 0.440), (0.952, 0.380)]
FUNDO = [(0.952, 0.380), (0.940, 0.200), (0.915, 0.050), (0.905, -0.250), (0.935, -0.440), (0.952, -0.500), (1.0, -0.500), (1.0, -0.440)]
ABA = [(1.0, 0.440), (1.0, 0.485), (0.990, 0.500), (0.965, 0.500), (0.950, 0.485), (0.935, 0.440), (0.905, 0.405), (0.900, 0.30), (0.880, 0.18), (0.872, -0.02)]     # aba funda
ABA_FUNDO = [(0.872, -0.02), (0.868, -0.250), (0.900, -0.430), (0.952, -0.500), (1.0, -0.500), (1.0, -0.440)]



def tambor_de(r, x):
    return [(r, x), (r + 0.012, x - 0.10), (max(r + 0.02, 0.86), -0.30), (0.925, -0.44), (0.952, -0.500), (1.0, -0.500), (1.0, -0.440)]


RODAS = {
    "f1": (0.945, 0.20, 1.02, LISA, FUNDO), "sdc1": (0.955, 0.25, 1.0, LISA, FUNDO), "sdc3": (0.955, 0.25, 1.0, LISA, FUNDO), "sdc4": (0.955, 0.20, 1.0, LISA, FUNDO),
    "sdc5": (0.965, 0.25, 1.0, LISA, FUNDO), "tsi": (0.965, 0.20, 1.0, LISA, FUNDO), "llanta": (0.955, 0.20, 1.02, LISA, FUNDO), "lambo": (0.965, 0.25, 1.01, LISA, FUNDO),
    "audi": (1.01, 0.20, 0.968, LISA, FUNDO), "vwrim": (1.01, 0.20, 0.968, LISA, FUNDO),
    # só o tambor (a aba do modelo fica): r onde ele encosta na face, x da emenda
    "trancalm": (9, 0.02, 1.0, [], tambor_de(0.846, 0.20)), "rod": (9, None, 1.0, [], tambor_de(0.850, 0.06)), "tranca16": (9, 0.02, 1.0, [], tambor_de(0.850, 0.10)),
    "sv67": (9, 0.05, 1.0, [], tambor_de(0.795, 0.16)), "raptor": (9, 0.04, 1.0, [], tambor_de(0.845, 0.12)),
    "revu": (0.88, 0.30, 1.09, LISA, FUNDO), "magn": (0.835, -0.60, 1.03, ABA, ABA_FUNDO), "work": (0.838, 0.12, 1.04, ABA, ABA_FUNDO), "hre522": (0.945, 0.12, 1.02, LISA, FUNDO),
}


def fazer(pasta, cid):
    corte, xp, cresce, aba, fundo = RODAS[cid]
    g = GLB(os.path.join(pasta, cid + ".glb"))
    V, N, C = [], [], []
    for p in g.primitivas():
        m = g.j["materials"][p["mat"]]["name"].split(".")[0]
        if m == "BARREL":
            continue
        t = p["idx"].reshape(-1, 3)
        T = p["pw"][t].astype(float)
        n = g.accessor(p["prim"]["attributes"]["NORMAL"])[t].astype(float)
        q = np.hypot(T[..., 1], T[..., 2])
        fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        nx = np.abs(fn[:, 0]) / np.maximum(np.linalg.norm(fn, axis=1), 1e-12)
        sai = q.max(1) > corte
        if xp is not None:
            sai |= (nx < 0.5) & (q.min(1) > (0.74 if not aba else 0.78)) & (T[..., 0].min(1) < xp)
            sai |= (q.min(1) > 0.70) & (T[..., 0].max(1) < min(xp, 0.05))
        V.append(T[~sai]); N.append(n[~sai]); C.append(np.full((~sai).sum(), m if m in ("RIM", "LIP", "BOLT") else "RIM"))
        if m == "LIP" and cid in ("magn", "work"):
            V.pop(); N.pop(); C.pop()
    V = [v * [1, cresce, cresce] for v in V]
    for m in RG.MALHAS.values():
        m[0].clear(); m[1].clear()
    if aba:
        RG.torno("LIP", aba, 128, 34)
    RG.torno("BARREL", fundo, 128, 34)
    for k, m in RG.MALHAS.items():
        if m[0]:
            v = np.concatenate(m[0]).reshape(-1, 3, 3)
            V.append(v); N.append(np.concatenate(m[1]).reshape(-1, 3, 3)); C.append(np.full(len(v), k))
    gravar(cid, np.concatenate(V), np.concatenate(N), np.concatenate(C))


if __name__ == "__main__":
    for c in sys.argv[2:] or RODAS:
        fazer(sys.argv[1], c)
