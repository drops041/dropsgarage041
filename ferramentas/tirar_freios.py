"""TIRAR FREIOS — apaga do modelo do carro tudo que fica dentro da roda (disco, pinça, cubo, mola...),
pra não brigar com as rodas do jogo (que mudam de tamanho e de aro).

Uso: python3 ferramentas/tirar_freios.py [--salvar] id1 id2 ...   (sem --salvar só mostra quanto sairia)
Região apagada (coordenadas do carro): |x| > W/2 - 0.42 e distância até o centro da roda (y=wy, z=eixo) < 0.9 * wy,
só triângulos com os 3 cantos dentro.
(24/12) --pecas: sai também a peça solta inteira que fica no miolo da roda mesmo passando um pouco dessa região (tambor,
cubo, pinça, parafuso): raio < 0,31 m, |x| > W/2 - 0.60. --so-pecas: só elas. Na Hilux, a roda original inteira (raio < 0,40, |x| > W/2 - 0.30).
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB  # noqa: E402
from tirar_disco_roda import pedacos  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def main():
    args = sys.argv[1:]
    salvar = "--salvar" in args
    so_pecas = "--so-pecas" in args
    pecas = so_pecas or "--pecas" in args
    ids = [a for a in args if not a.startswith("--")]
    carros = {c["id"]: c for c in json.load(open(os.path.join(RAIZ, "carros.json"), encoding="utf8"))}
    for cid in ids:
        c = carros[cid]
        arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
        g = GLB(arq)
        j = g.j
        W, wy = float(c["W"]), float(c["wy"])
        eixos = (float(c["axF"]), float(c["axR"]))
        tirados = 0
        total = 0
        feitos = set()
        for p in g.primitivas():
            prim = p["prim"]
            if id(prim) in feitos or "indices" not in prim:
                continue
            feitos.add(id(prim))
            P = p["pw"]
            idx = p["idx"].reshape(-1, 3)
            total += len(idx)
            dentro = np.zeros(len(P), bool)
            for ax in eixos:
                r = np.hypot(P[:, 1] - wy, P[:, 2] - ax)
                dentro |= (np.abs(P[:, 0]) > W / 2 - 0.42) & (r < 0.9 * wy)
            sai = dentro[idx].all(1)
            if so_pecas:                      # carro em que essa região também corta o forro da caixa de roda
                sai[:] = False
            if pecas:
                perto = np.zeros(len(P), bool)
                for ax in eixos:
                    r = np.hypot(P[:, 1] - wy, P[:, 2] - ax)
                    perto |= (np.abs(P[:, 0]) > W / 2 - 0.60) & (r < 0.31)
                    if cid == "hilux":
                        perto |= (np.abs(P[:, 0]) > W / 2 - 0.30) & (r < 0.40)
                cand = perto[idx].all(1)
                if cand.any():
                    comp = pedacos(P, idx)
                    fora = np.unique(comp[~cand])            # pedaço com algum triângulo fora do miolo: fica
                    sai |= cand & ~np.isin(comp, fora)
            n = int(sai.sum())
            if n == 0:
                continue
            tirados += n
            if salvar:
                novo = idx[~sai].astype(np.uint32).ravel()
                if len(novo) == 0:
                    novo = np.zeros(3, np.uint32)
                vi = g.add_view(novo.tobytes(), 34963)
                j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(novo)), "type": "SCALAR"})
                prim["indices"] = len(j["accessors"]) - 1
        if salvar and tirados:
            g.salvar(arq)
        print("%s: %d de %d triângulos dentro das rodas%s" % (cid, tirados, total, " (apagados)" if salvar and tirados else ""))


if __name__ == "__main__":
    main()
