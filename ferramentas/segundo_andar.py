"""(24/12) SEGUNDO ANDAR — mexe nos dois modelos da Drops que já estão no jogo pra caber o andar novo
(mapa_cic/gerador/drops_andar2.py faz as peças novas):
  - tira o telhado de fibro velho (em cima agora é laje)
  - corta os caibros que passavam no buraco do elevador de carro e no da escada caracol
  - tira o tubo de luz que ficava no meio do buraco do elevador
  - gaveteiro vermelho: sai do canto (lá é a escada caracol) e vai pra parede do fundo
Uso: python3 ferramentas/segundo_andar.py mapa_cic/blocos   (rodar uma vez só, em cima dos modelos de antes)
"""
import sys
import numpy as np
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from glb_io import GLB

ELEV = (4.22, 7.22, 14.05, 20.15)
CARACOL = (6.30, 8.12, 26.50, 28.32)
V = 0.12                                   # viga em volta do buraco
GAV = (4.80, 28.5 - 0.03)                  # gaveteiro: centro em x, costas em z


def grava(g, prim, P, T, N=None):
    j = g.j
    for nome, A in (("POSITION", P), ("NORMAL", N)):
        if A is None:
            continue
        a = j["accessors"][prim["attributes"][nome]]
        A32 = A.astype(np.float32)
        g.extra_views[a["bufferView"]] = np.ascontiguousarray(A32).tobytes()
        a["byteOffset"] = 0
        a["componentType"] = 5126
        a.pop("normalized", None)
        if nome == "POSITION":
            a["min"], a["max"] = A32.min(0).tolist(), A32.max(0).tolist()
        j["bufferViews"][a["bufferView"]].pop("byteStride", None)
    nova = T.astype(np.uint32).ravel()
    vi = g.add_view(nova.tobytes(), 34963)
    j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(nova)), "type": "SCALAR"})
    prim["indices"] = len(j["accessors"]) - 1


def main(pasta):
    for arq in ("drops_garage", "drops_anexo"):
        g = GLB(f"{pasta}/{arq}.glb")
        j = g.j
        malha = j["meshes"][next(n for n in j["nodes"] if str(n.get("name")).endswith("-col"))["mesh"]]
        malha["primitives"] = [p for p in malha["primitives"] if j["materials"][p["material"]]["name"] != "fibro"]
        for prim in malha["primitives"]:
            nm = j["materials"][prim["material"]]["name"]
            if nm not in ("madeira", "luz", "cor"):
                continue
            P = g.accessor(prim["attributes"]["POSITION"]).astype(float).copy()
            T = g.accessor(prim["indices"]).ravel().astype(np.int64).reshape(-1, 3)
            N = None
            c = P[T]
            if nm == "madeira":
                for f in (ELEV, CARACOL):
                    zc = c[:, :, 2].mean(1)
                    curto = c[:, :, 2].max(1) - c[:, :, 2].min(1) < 0.3          # caibro atravessado
                    m = np.unique(T[curto & (zc > f[2] - V) & (zc < f[3] + V)])
                    if arq == "drops_garage":                                    # do salão: para na viga da direita
                        if f is ELEV:
                            v = m[P[m, 0] > 4.5]
                            P[v, 0] = f[0] - V
                    elif f is ELEV:                                              # do anexo: só o toco da esquerda
                        v = m[P[m, 0] < 4.7]
                        P[v, 0] = f[1] + V
                    else:
                        v = m[P[m, 0] > 8.1]
                        P[v, 0] = f[0] - V
                if arq == "drops_anexo":                                         # os dois compridos: do buraco pro fundo
                    comp = np.unique(T[(c[:, :, 1].max(1) < 4.39) & (c[:, :, 1].min(1) > 4.24)])
                    comp = comp[(P[comp, 0] > 4.5) & (P[comp, 0] < 6.7)]
                    P[comp[np.abs(P[comp, 2] - 13.5) < 0.01], 2] = ELEV[3] + V
                    d = comp[(np.abs(P[comp, 2] - 28.5) < 0.01) & (P[comp, 0] > 6.4)]
                    P[d, 2] = CARACOL[2] - V
            elif nm == "luz" and arq == "drops_anexo":
                tubo = (c[:, :, 0].max(1) < 7.6) & (np.abs(c[:, :, 2].mean(1) - 16.5) < 0.1)
                print("tubo no buraco:", int(tubo.sum()), "triângulos")
                T = T[~tubo]
            elif nm == "cor" and arq == "drops_garage":
                gv = (c[:, :, 0].min(1) > 7.2) & (c[:, :, 2].min(1) > 26) & (c[:, :, 1].max(1) < 1.6)
                v = np.unique(T[gv])
                assert not np.intersect1d(v, np.unique(T[~gv])).size
                N = g.accessor(prim["attributes"]["NORMAL"]).astype(float).copy()
                lo, hi = P[v].min(0), P[v].max(0)
                cx, cz = (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2
                dx, dz = P[v, 0] - cx, P[v, 2] - cz                              # um quarto de volta: frente (-x) vira (-z)
                P[v, 0], P[v, 2] = GAV[0] - dz, GAV[1] - (hi[0] - lo[0]) / 2 + dx
                nx, nz = N[v, 0].copy(), N[v, 2].copy()
                N[v, 0], N[v, 2] = -nz, nx
                print("gaveteiro:", len(v), "vértices,", P[v].min(0).round(2), P[v].max(0).round(2))
            grava(g, prim, P, T, N)
        g.salvar(f"{pasta}/{arq}.glb")


if __name__ == "__main__":
    main(sys.argv[1])
