#!/usr/bin/env python3
"""NORMAIS DAS PORTAS (29/12) — separar_portas/forros/vidro_coluna gravavam as normais giradas pro lado errado quando o
modelo vinha deitado (eixo Z pra cima): a porta ficava com um tom diferente do resto da lataria, como se fosse de outra cor.
Aqui cada malha em coordenadas do carro cuja normal não bate com a face é testada com a volta certa (1,-1,-1) e corrigida.
uso: normais_portas.py [ids]  (sem id = todos)"""
import glob
import itertools
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def acordo(V, T, N):
    fn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    a = np.linalg.norm(fn, axis=1)
    return float(np.abs((fn[:, None] * N[T]).sum(2)).sum() / 3 / max(a.sum(), 1e-12)), float((fn[:, None] * N[T]).sum() / 3 / max(a.sum(), 1e-12))


GIROS = [m for perm in itertools.permutations(range(3)) for sg in itertools.product((1, -1), repeat=3)
         for m in [np.eye(3)[list(perm)] * np.array(sg)] if np.linalg.det(m) > 0]

for cid in sys.argv[1:] or sorted(os.path.basename(x)[:-4] for x in glob.glob(os.path.join(RAIZ, "modelos", "carros", "*.glb"))):
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    n = 0
    for p in g.primitivas():
        if not np.allclose(p["W"], np.eye(4)) or "/P" not in "/" + p["nome"] or "NORMAL" not in p["prim"]["attributes"]:
            continue
        N = g.accessor(p["prim"]["attributes"]["NORMAL"]).astype(np.float64)
        T = p["idx"].reshape(-1, 3)
        antes = acordo(p["pw"], T, N)
        if antes[0] > 0.93:
            continue
        virada = N * (1, -1, -1)
        depois = acordo(p["pw"], T, virada)
        if depois[0] < antes[0] + 0.02 and antes[0] < 0.5 and len(T) > 40:       # o modelo vinha deitado de outro jeito
            virada = max((N @ m for m in GIROS), key=lambda x: acordo(p["pw"], T, x)[0])
            depois = acordo(p["pw"], T, virada)
            if depois[0] < 0.85:
                continue
        if depois[0] > antes[0] + 0.02:
            N2 = np.ascontiguousarray(virada if depois[1] >= 0 or abs(depois[1]) < 0.3 else -virada, np.float32)
            vi = g.add_view(N2.tobytes(), 34962)
            g.j["accessors"].append({"bufferView": vi, "componentType": 5126, "count": len(N2), "type": "VEC3"})
            p["prim"]["attributes"]["NORMAL"] = len(g.j["accessors"]) - 1
            n += len(T)
    if n:
        g.limpar()
        g.salvar(arq)
        print(cid, "normais acertadas em %d triângulos" % n)
