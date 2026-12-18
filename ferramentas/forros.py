"""FORROS DAS PORTAS (18/12) — em quase todos os carros o forro de dentro da porta veio na carroceria, não na
porta: abria a porta e o forro ficava lá, tapando o interior. Aqui, pra cada porta que abre (nós "PFL__" etc.):
  1. peças soltas (componentes) que ficam quase todas na "fatia" logo atrás da porta fechada -> vão pra porta
  2. se o forro é parte de um casco grande (o interior inteiro numa peça só), só os triângulos dessa fatia
     virados pra dentro do carro vão pra porta
Os triângulos saem da malha da carroceria e viram um nó novo "<PORTA>__forro" (o jogo prende no pivô da porta).
Uso: python3 ferramentas/forros.py saveirog5 s10 ... | --todos   [--salvar]"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB  # noqa: E402
from separar_portas import componentes, add_acc  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PORTAS = ("PFL", "PFR", "PRL", "PRR")
FATIA = 0.13       # m pra dentro da face de dentro da porta
NAO = ("GLASS", "VIDRO", "LENTE")


def pref_no(nome):
    for parte in reversed(nome.split("/")):
        if len(parte) > 4 and parte[3:5] == "__":
            return parte[:3]
    return ""


def processar(cid, salvar):
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    j = g.j
    nomes = [m.get("name") or "" for m in j.get("materials", [])]
    prims = [p for p in g.primitivas() if "indices" in p["prim"]]
    # caixa de cada porta (fechada)
    caixas = {}
    for p in prims:
        pf = pref_no(p["nome"])
        if pf in PORTAS:
            caixas.setdefault(pf, []).append(p["pw"][p["idx"]])
    if not caixas:
        print(cid, "sem portas separadas")
        return
    fat = {}
    for pf, lst in caixas.items():
        P = np.concatenate(lst)
        lado = float(np.sign(P[:, 0].mean()))
        ax = np.abs(P[:, 0])
        xi = float(np.percentile(ax, 2))          # face de dentro da porta
        xo = float(np.percentile(ax, 99.5))       # face de fora
        lo, hi = np.percentile(P, 1, 0), np.percentile(P, 99, 0)
        fat[pf] = (lado, xi, lo, hi, xo)
    novos = {pf: [] for pf in fat}
    tirar = {}
    for pi, p in enumerate(prims):
        if pref_no(p["nome"]) != "":
            continue
        mi = p["prim"].get("material")
        mn = (nomes[mi] if mi is not None else "").upper()
        if any(k in mn for k in NAO):
            continue
        I = p["idx"].reshape(-1, 3)
        V = p["pw"]
        T = V[I]
        C = T.mean(1)
        n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        lab = None
        for pf, (lado, xi, lo, hi, xo) in fat.items():
            # fatia = de um pouco pra dentro da porta até a pele de fora dela (pega também painel/forro duplicado
            # que o modelo deixou na carroceria no lugar da porta)
            def na_fatia(Q, folga=0.0):
                return (np.sign(Q[:, 0]) == lado) & (np.abs(Q[:, 0]) > xi - FATIA - folga) & (np.abs(Q[:, 0]) < xo + 0.01) \
                    & (Q[:, 1] > lo[1] - folga) & (Q[:, 1] < hi[1] + folga) & (Q[:, 2] > lo[2] - folga) & (Q[:, 2] < hi[2] + folga)
            cand = na_fatia(C)
            if not cand.any():
                continue
            if lab is None:
                lab = componentes(V, I)
            pega = np.zeros(len(I), bool)
            for L in np.unique(lab[cand]):
                m = lab == L
                Q = T[m].reshape(-1, 3)
                dentro = na_fatia(Q, 0.02).mean()
                fina = (np.abs(Q[:, 0]).max() - np.abs(Q[:, 0]).min()) < 0.16   # forro é fino (banco não)
                if dentro >= 0.85 and fina:
                    pega |= m                     # peça solta do forro (puxador, painel, alto-falante...)
            # casco grande: só o que está na fatia, bem dentro da caixa da porta, virado pra dentro do carro
            # (só a parte "em pé" do casco, bem dentro do contorno da porta: menos pedaço rasgado indo junto)
            casco = cand & ~pega & (np.abs(n[:, 0]) > 0.7) & (C[:, 1] > lo[1] + 0.07) & (C[:, 1] < hi[1] - 0.07) \
                & (C[:, 2] > lo[2] + 0.07) & (C[:, 2] < hi[2] - 0.07) & (np.abs(C[:, 0]) > xi - 0.07)
            pega |= casco
            pega &= ~tirar.get(pi, np.zeros(len(I), bool))
            if pega.any():
                novos[pf].append((pi, pega))
                tirar.setdefault(pi, np.zeros(len(I), bool))
                tirar[pi] |= pega
    for pf in sorted(novos):
        print("  %s %s: forro %d triângulos" % (cid, pf, sum(int(m.sum()) for _, m in novos[pf])))
    if not salvar:
        return
    for pf, lst in novos.items():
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
            for chave, tipo in (("TEXCOORD_0", "VEC2"), ("TEXCOORD_1", "VEC2")):
                if chave in at and j["accessors"][at[chave]].get("componentType") == 5126:
                    novo[chave] = add_acc(g, g.accessor(at[chave])[usados], tipo)
            idx = inv.astype(np.uint32)
            if np.linalg.det(Wm) < 0:
                idx = idx.reshape(-1, 3)[:, ::-1].ravel().copy()
            vi = g.add_view(idx.tobytes(), 34963)
            j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(idx)), "type": "SCALAR"})
            pr = {"attributes": novo, "indices": len(j["accessors"]) - 1}
            if p["prim"].get("material") is not None:
                pr["material"] = p["prim"]["material"]
            prs.append(pr)
        j["meshes"].append({"name": pf + "__forro", "primitives": prs})
        j["nodes"].append({"name": pf + "__forro", "mesh": len(j["meshes"]) - 1})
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
            if len(resto) == 0:
                resto = np.zeros(3, np.uint32)
            vi = g.add_view(resto.tobytes(), 34963)
            j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(resto)), "type": "SCALAR"})
            malha["primitives"][p["k"]]["indices"] = len(j["accessors"]) - 1
        j["meshes"].append(malha)
        no["mesh"] = len(j["meshes"]) - 1
    g.salvar(arq)
    print("  gravou", arq)


if __name__ == "__main__":
    a = sys.argv[1:]
    ids = [x for x in a if not x.startswith("--")]
    if "--todos" in a:
        ids = [c["id"] for c in json.load(open(os.path.join(RAIZ, "carros.json"), encoding="utf8"))
               if (c.get("partes") or {}).get("portas")]
    for cid in ids:
        processar(cid, "--salvar" in a)
