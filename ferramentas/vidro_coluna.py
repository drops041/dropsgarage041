"""(18/12) G5 (1): vidrinho da coluna atrás da porta ficou na carroceria (a porta tem outro igual por cima).
Com a porta tirada ele ficava solto, com a beirada serrilhada à mostra. Aqui os triângulos de vidro da
carroceria que ficam do lado de fora, logo atrás de cada porta, vão pra um nó "<PORTA>__vidro_coluna".
(2) cópia do forro: alguns triângulos do forro tinham uma cópia (do avesso) na carroceria; o forros.py levou
uma e a outra ficava atravessada na abertura da porta (linha comprida). Vão pra "<PORTA>__forro_copia".
Uso: python3 ferramentas/vidro_coluna.py saveirog5"""
import json
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB  # noqa: E402
from forros import pref_no  # noqa: E402
from separar_portas import add_acc  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def chaves(T):
    return [tuple(sorted(tuple(np.round(v, 3)) for v in t)) for t in T]


def main(cid):
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    j = g.j
    prims = [p for p in g.primitivas() if "indices" in p["prim"]]
    forro = {}
    for p in prims:
        if p["nome"].split("/")[-1].endswith("__forro"):
            forro.setdefault(pref_no(p["nome"]), set()).update(chaves(p["pw"][p["idx"].reshape(-1, 3)]))
    mover(g, prims, "__vidro_coluna", lambda pf, p, nm, T, C, lo, hi: nm.startswith("GLASS") and (
        (np.sign(C[:, 0]) == (-1.0 if pf == "PFL" else 1.0)) & (np.abs(C[:, 0]) > 0.5) & (C[:, 1] > lo[1]) & (C[:, 1] < hi[1])
        & (C[:, 2] > lo[2] - 0.22) & (C[:, 2] < hi[2])))
    if forro:
        prims = [p for p in g.primitivas() if "indices" in p["prim"]]
        mover(g, prims, "__forro_copia", lambda pf, p, nm, T, C, lo, hi: pf in forro and np.array(
            [k in forro[pf] for k in chaves(T)]))
    g.salvar(arq)


def mover(g, prims, sufixo, criterio):
    j = g.j
    cx = {}
    for p in prims:
        pf = pref_no(p["nome"])
        if pf in ("PFL", "PFR"):
            cx.setdefault(pf, []).append(p["pw"][p["idx"]])
    cx = {pf: (np.percentile(np.concatenate(l), 1, 0), np.percentile(np.concatenate(l), 99, 0)) for pf, l in cx.items()}
    novos = {pf: [] for pf in cx}
    tirar = {}
    for pi, p in enumerate(prims):
        mi = p["prim"].get("material")
        nm = j["materials"][mi].get("name", "") if mi is not None else ""
        if pref_no(p["nome"]):
            continue
        T = p["pw"][p["idx"].reshape(-1, 3)]
        C = T.mean(1)
        for pf, (lo, hi) in cx.items():
            m = criterio(pf, p, nm, T, C, lo, hi)
            if m is False or not np.any(m):
                continue
            m = np.asarray(m, bool) & ~tirar.get(pi, np.zeros(len(C), bool))
            if m.any():
                novos[pf].append((pi, m))
                tirar.setdefault(pi, np.zeros(len(C), bool))
                tirar[pi] |= m
    for pf, lst in novos.items():
        print(pf, sufixo, sum(int(m.sum()) for _, m in lst), "triângulos")
        if not lst:
            continue
        prs = []
        for pi, m in lst:
            p = prims[pi]
            I = p["idx"].reshape(-1, 3)[m]
            usados, inv = np.unique(I.ravel(), return_inverse=True)
            at = p["prim"]["attributes"]
            novo = {"POSITION": add_acc(g, p["pw"][usados], "VEC3")}
            Wm = p["W"][:3, :3]
            if "NORMAL" in at:
                Nn = g.accessor(at["NORMAL"]).astype(np.float64)[usados] @ np.linalg.inv(Wm).T
                Nn /= np.linalg.norm(Nn, axis=1, keepdims=True) + 1e-12
                novo["NORMAL"] = add_acc(g, Nn, "VEC3")
            if "TEXCOORD_0" in at and j["accessors"][at["TEXCOORD_0"]].get("componentType") == 5126:
                novo["TEXCOORD_0"] = add_acc(g, g.accessor(at["TEXCOORD_0"])[usados], "VEC2")
            idx = inv.astype(np.uint32)
            if np.linalg.det(Wm) < 0:
                idx = idx.reshape(-1, 3)[:, ::-1].ravel().copy()
            vi = g.add_view(idx.tobytes(), 34963)
            j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(idx)), "type": "SCALAR"})
            prs.append({"attributes": novo, "indices": len(j["accessors"]) - 1, "material": p["prim"]["material"]})
        j["meshes"].append({"name": pf + sufixo, "primitives": prs})
        j["nodes"].append({"name": pf + sufixo, "mesh": len(j["meshes"]) - 1})
        j["scenes"][j.get("scene", 0)]["nodes"].append(len(j["nodes"]) - 1)
    por_no = {}
    for pi in tirar:
        por_no.setdefault(prims[pi]["no"], []).append(pi)
    for no_i, pis in por_no.items():
        no = j["nodes"][no_i]
        malha = json.loads(json.dumps(j["meshes"][no["mesh"]]))
        for pi in pis:
            p = prims[pi]
            resto = p["idx"].reshape(-1, 3)[~tirar[pi]].astype(np.uint32).ravel()
            vi = g.add_view(resto.tobytes(), 34963)
            j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(resto)), "type": "SCALAR"})
            malha["primitives"][p["k"]]["indices"] = len(j["accessors"]) - 1
        j["meshes"].append(malha)
        no["mesh"] = len(j["meshes"]) - 1


if __name__ == "__main__":
    main(sys.argv[1])
