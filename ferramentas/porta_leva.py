#!/usr/bin/env python3
"""(30/12) tira de dentro da porta o que é do carro: na Saveiro G5 o cinto, o trilho e a lateral do banco, a saída de ar e a ponta do
painel e os vidros vizinhos estavam no nó da porta e abriam junto com ela. Cada pedaço solto que obedece a regra vai pra um nó fixo
(mesma posição, mesmos materiais; só os índices mudam de malha). uso: porta_leva.py saveirog5"""
import json
import os
import struct
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carros_novos_2912 import componentes  # noqa: E402
from glb_io import GLB  # noqa: E402

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def saveirog5(no, a, b):
    """a, b = caixa do pedaço com o x sempre contado pra fora (0 = meio do carro, 0,85 = lataria)"""
    dentro = a[0]                       # o quanto ele chega perto do meio do carro
    if "forro" in no:
        return (dentro < 0.585 and b[1] < 1.1) or (a[2] > 0.70 and b[0] < 0.645 and a[1] > 0.5 and b[1] < 0.9) or (a[1] > 1.0 and dentro < 0.54)
    if "vidro" in no:
        return b[2] < -0.24             # vidrinho lateral de trás
    if no.endswith(("left_1", "left_2", "right_1", "right_2")) or "door_front" in no and "GLASS" in no:
        return (a[2] > 0.45 and dentro < 0.45) or b[2] < -0.24
    return False


REGRAS = {"saveirog5": saveirog5}


def main(cid):
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    j, dado = g.j, open(arq, "rb").read()
    nj = struct.unpack("<I", dado[12:16])[0]
    bin0 = 20 + nj + 8
    buf = bytearray(dado[bin0:bin0 + struct.unpack("<I", dado[20 + nj:24 + nj])[0]])

    def indices(ix):
        while len(buf) % 4:
            buf.append(0)
        b = ix.astype(np.uint32).tobytes()
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(b), "target": 34963})
        j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": 5125, "count": len(ix), "type": "SCALAR"})
        buf.extend(b)
        return len(j["accessors"]) - 1

    novos, tot, onde = {}, 0, {}
    for p in list(g.primitivas()):
        onde[p["no"]] = p["W"]
        no = j["nodes"][p["no"]]["name"]
        if not no.startswith(("PFL__", "PFR__")):
            continue
        s = -1.0 if p["pw"][:, 0].mean() < 0 else 1.0
        T = p["idx"].reshape(-1, 3)
        lab = componentes(p["pw"], T)
        sai = np.zeros(len(T), bool)
        for c in np.unique(lab):
            q = p["pw"][T[lab == c]].reshape(-1, 3) * [s, 1, 1]
            if REGRAS[cid](no, q.min(0), q.max(0)):
                sai |= lab == c
        if not sai.any():
            continue
        tot += int(sai.sum())
        novos.setdefault(p["no"], []).append((p["prim"], {**{k: v for k, v in p["prim"].items() if k != "indices"}, "indices": indices(T[sai].ravel())}, T[~sai].ravel()))
    raiz = j["scenes"][j.get("scene", 0)]["nodes"]
    for no, lista in novos.items():
        W = onde[no]
        j["meshes"].append({"name": "fixo_" + j["nodes"][no]["name"], "primitives": [n for _, n, _ in lista]})
        j["nodes"].append({"name": "fixo_" + j["nodes"][no]["name"].replace("PF", "p"), "mesh": len(j["meshes"]) - 1, "matrix": np.asarray(W).T.ravel().tolist()})
        raiz.append(len(j["nodes"]) - 1)
        for velho, _, resto in lista:
            if len(resto):
                velho["indices"] = indices(resto)
            else:
                for m in j["meshes"]:
                    m["primitives"] = [q for q in m["primitives"] if q is not velho]
    for n in j["nodes"]:                             # malha que ficou vazia não pode ir pro arquivo
        if "mesh" in n and not j["meshes"][n["mesh"]]["primitives"]:
            del n["mesh"]
    vazias = [i for i, m in enumerate(j["meshes"]) if not m["primitives"]]
    for i in reversed(vazias):
        j["meshes"].pop(i)
        for n in j["nodes"]:
            if n.get("mesh", -1) > i:
                n["mesh"] -= 1
    j["buffers"][0]["byteLength"] = len(buf)
    while len(buf) % 4:
        buf.append(0)
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    open(arq, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(buf)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(buf), b"BIN\0") + buf)
    print(cid, tot, "triângulos saíram das portas;", len(novos), "nós fixos")


if __name__ == "__main__":
    main(sys.argv[1])
