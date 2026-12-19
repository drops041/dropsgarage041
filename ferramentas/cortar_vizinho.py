"""(18/12 noite) a oficina cresceu pro terreno da esquerda: some do bloco do mapa o pedaço do galpão vizinho
(dados da prefeitura) e as árvores baixas que ficavam onde agora é o anexo / encostadas no telhado novo.
Uso: python3 ferramentas/cortar_vizinho.py mapa_cic/blocos/bloco_6_7.glb"""
import json, math, sys
import numpy as np
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from glb_io import GLB

RAIZ = __file__.rsplit("/", 2)[0]
CORTES = {"Construcoes": (3.5, 8.6, 12.4, 31.9), "Arvores": (-2.0, 11.0, 25.5, 33.0)}   # x0, x1, z0, z1 (coordenadas da Drops)


def main(arq):
    d = json.load(open(RAIZ + "/mapa_cic/mapa_cic.json"))
    pos = np.array(d["drops_garage"]["pos"])
    yaw = d["drops_garage"]["yaw"]
    X = np.array([math.cos(yaw), 0, -math.sin(yaw)])
    Z = np.array([math.sin(yaw), 0, math.cos(yaw)])
    g = GLB(arq)
    j = g.j
    for p in g.primitivas():
        if "Construcoes" in p["nome"]:
            # galpão vizinho: os vértices que caem dentro do anexo vão pra fora da parede nova (x = 8,62)
            x0, x1, z0, z1 = CORTES["Construcoes"]
            rel = p["pw"] - pos
            lx, lz = rel @ X, rel @ Z
            m = (lx > x0) & (lx < x1) & (lz > z0) & (lz < z1)
            if m.any():
                W = p["W"]
                novo = p["pw"].copy()
                novo[m] += np.outer(8.62 - lx[m], X)
                loc = (novo - W[:3, 3]) @ np.linalg.inv(W[:3, :3]).T
                ai = p["prim"]["attributes"]["POSITION"]
                a = j["accessors"][ai]
                L32 = loc.astype(np.float32)
                g.extra_views[a["bufferView"]] = np.ascontiguousarray(L32).tobytes()
                a["byteOffset"] = 0
                a["min"] = L32.min(0).tolist()
                a["max"] = L32.max(0).tolist()
                j["bufferViews"][a["bufferView"]].pop("byteStride", None)
                print(p["nome"][-30:], "empurrou", int(m.sum()), "vértices")
            continue
        corte = next((c for k, c in CORTES.items() if k in p["nome"]), None)
        if corte is None:
            continue
        T = p["idx"].reshape(-1, 3)
        C = p["pw"][T].mean(1) - pos
        lx, lz = C @ X, C @ Z
        x0, x1, z0, z1 = corte
        m = (lx > x0) & (lx < x1) & (lz > z0) & (lz < z1)
        if not m.any():
            continue
        resto = T[~m].astype(np.uint32).ravel()
        if len(resto) == 0:
            resto = np.zeros(3, np.uint32)
        vi = g.add_view(resto.tobytes(), 34963)
        j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(resto)), "type": "SCALAR"})
        p["prim"]["indices"] = len(j["accessors"]) - 1
        print(p["nome"][-30:], "tirou", int(m.sum()), "triângulos")
    g.salvar(arq)


if __name__ == "__main__":
    main(sys.argv[1])
