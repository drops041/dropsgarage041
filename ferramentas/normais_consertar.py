"""(19/12) Conserta normais tortas de modelos que vieram assim (Hilux Revo, Lexus NX, Santa Cruz).

Sintoma no jogo: lataria com manchas escuras (o metal refletia o chão), pérola/camaleão trocando de cor
olhando de frente. Causa: o NORMAL do arquivo não bate com a face (virado ou de lado).

O sentido certo vem da ordem dos vértices (a tinta usa cull_back: se a face aparece, a ordem está certa).
Recalcula a normal lisa só nas primitivas em que mais de 8% da área está errada.

uso: python3 ferramentas/normais_consertar.py modelos/carros/hilux.glb [...]
"""
import sys
import os
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB, normais_lisas  # noqa: E402


def consertar(caminho):
    g = GLB(caminho)
    feitos = 0
    vistos = set()
    for m in g.j.get("meshes", []):
        for p in m["primitives"]:
            at = p.get("attributes", {})
            if p.get("mode", 4) != 4 or "POSITION" not in at or "NORMAL" not in at:
                continue
            key = (at["POSITION"], at["NORMAL"], p.get("indices"))
            if key in vistos:
                continue
            vistos.add(key)
            pos = g.accessor(at["POSITION"]).astype(np.float64)
            idx = g.accessor(p["indices"]).ravel().astype(np.int64) if "indices" in p else np.arange(len(pos))
            n = g.accessor(at["NORMAL"]).astype(np.float64)
            t = idx.reshape(-1, 3)
            fn = np.cross(pos[t[:, 1]] - pos[t[:, 0]], pos[t[:, 2]] - pos[t[:, 0]])
            ar = np.linalg.norm(fn, axis=1)
            if ar.sum() <= 0:
                continue
            fu = fn / np.maximum(ar, 1e-12)[:, None]
            vn = n[t].mean(1)
            vn /= np.maximum(np.linalg.norm(vn, axis=1), 1e-12)[:, None]
            d = (fu * vn).sum(1)
            ruim = (ar * (d < 0.3)).sum() / ar.sum()
            if ruim < 0.08:
                continue
            # normal de referência de cada vértice = faces que usam ele (pela ordem dos vértices)
            ref = np.zeros_like(pos)
            for k in range(3):
                np.add.at(ref, t[:, k], fn)
            nova = normais_lisas(pos, idx, ref)
            at["NORMAL"] = g.add_accessor_vec3(nova.astype(np.float32))
            at.pop("TANGENT", None)
            feitos += 1
    if feitos:
        g.limpar()
        g.salvar(caminho)
    print(os.path.basename(caminho), "primitivas consertadas:", feitos)


if __name__ == "__main__":
    for c in sys.argv[1:]:
        consertar(c)
