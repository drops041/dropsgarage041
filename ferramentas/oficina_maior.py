"""(18/12 noite) OFICINA MAIOR E MAIS ALTA — mexe no drops_garage.glb que está no jogo (o gerador do repositório
não bate mais com ele, então não dá pra só gerar de novo):
  1. tira a parede velha da esquerda da oficina (de quem olha da rua; no modelo x ≈ +4,6) — o muro do corredor
     volta pelo drops_anexo.glb, só até a oficina
  2. sobe 1,1 m tudo da oficina que estava a partir de ~2,9 m (paredes, viga, caibros, tubos de luz, telhado)
     — a casa da frente, a laje e o telhado de fibro da casa não mexem
Uso: python3 ferramentas/oficina_maior.py base.glb saida.glb
"""
import sys
import numpy as np
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from glb_io import GLB

DH = 1.1          # quanto sobe (3,4 -> 4,5 m)
Z_OF = 13.3       # daqui pro fundo é oficina


def main(ent, sai):
    g = GLB(ent)
    j = g.j
    no = next(n for n in j["nodes"] if n.get("name") == "Casa-col")
    malha = j["meshes"][no["mesh"]]
    tirou = subiu = 0
    for prim in malha["primitives"]:
        nm = j["materials"][prim["material"]]["name"]
        ai = prim["attributes"]["POSITION"]
        P = g.accessor(ai).astype(np.float64)
        I = g.accessor(prim["indices"]).ravel().astype(np.int64)
        T = I.reshape(-1, 3)
        # 1) parede velha da esquerda: o lado de dentro (preto) na faixa da oficina e o muro de reboco inteiro
        X = P[T][:, :, 0]
        Zc = P[T][:, :, 2].mean(1)
        na_parede = (X.min(1) > 4.55) & (X.max(1) < 4.85)
        tira = np.zeros(len(T), bool)
        if nm == "cor":
            tira = na_parede & (Zc > Z_OF)
        elif nm == "reboco":
            tira = na_parede   # muro alto da esquerda (ia de 0,22 até o fundo): volta mais curto no anexo
        tirou += int(tira.sum())
        T = T[~tira]
        # 2) sobe o que é da oficina e está no alto
        y, z = P[:, 1], P[:, 2]
        casa = (nm in ("fibro", "reboco", "forro", "cor", "laje")) & (z <= 13.52) & (y <= 3.41)
        sobe = (y >= 2.9) & (z >= Z_OF) & ~casa
        if nm == "reboco":
            sobe &= y >= 3.3                     # parede de fora da direita (3,0 m) fica; o anexo completa por cima
        if nm in ("azulejo", "drops_logo"):
            sobe[:] = False                       # cabine de azulejo e o logo do fundo continuam como estavam
        P[sobe, 1] += DH
        subiu += int(sobe.sum())
        a = j["accessors"][ai]
        P32 = P.astype(np.float32)
        g.extra_views[a["bufferView"]] = np.ascontiguousarray(P32).tobytes()
        a["byteOffset"] = 0
        a["min"] = P32.min(0).tolist()
        a["max"] = P32.max(0).tolist()
        j["bufferViews"][a["bufferView"]].pop("byteStride", None)
        nova = T.astype(np.uint32).ravel()
        vi = g.add_view(nova.tobytes(), 34963)
        j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(nova)), "type": "SCALAR"})
        prim["indices"] = len(j["accessors"]) - 1
    print("triângulos tirados:", tirou, " vértices que subiram:", subiu)
    g.salvar(sai)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
