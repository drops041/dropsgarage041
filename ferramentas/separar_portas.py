"""SEPARAR PORTAS (18/12) — em vários modelos a porta já é uma peça solta (não encosta na lataria), mas veio
grudada no mesmo nó/malha da carroceria, sem nome de porta. Aqui:
  1. acha na pintura (material PAINT*) as peças soltas do tamanho e no lugar de uma porta
  2. junta com ela tudo que está dentro da caixa da porta (vidro, maçaneta, forro de dentro, borracha)
  3. tira esses triângulos das malhas originais e cria nós novos "door_<lado><n>" (coordenadas do carro)
Depois rode  python3 ferramentas/portas.py <id>  que acha os nós "door" e grava a dobradiça no carros.json.
Uso: python3 ferramentas/separar_portas.py onix sandero ... [--salvar]"""
import json
import os
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
FOLGA = 0.03     # m em volta da caixa da porta pra pegar maçaneta/borracha
DENTRO = 0.9     # parte dos vértices de uma peça que tem que estar na caixa pra ir junto com a porta


def componentes(V, I):
    k = np.round(V / 0.0005).astype(np.int64)
    _, u = np.unique(k, axis=0, return_inverse=True)
    u = u.ravel()
    T = u[I]
    n = int(u.max()) + 1
    r = np.concatenate([T[:, 0], T[:, 1], T[:, 2]])
    c = np.concatenate([T[:, 1], T[:, 2], T[:, 0]])
    _, lab = connected_components(coo_matrix((np.ones(len(r)), (r, c)), shape=(n, n)), directed=False)
    return lab[T[:, 0]]


def add_acc(g, arr, tipo, alvo=34962):
    arr = np.ascontiguousarray(arr, np.float32)
    vi = g.add_view(arr.tobytes(), alvo)
    acc = {"bufferView": vi, "componentType": 5126, "count": int(len(arr)), "type": tipo}
    if tipo == "VEC3":
        acc["min"] = arr.min(0).tolist()
        acc["max"] = arr.max(0).tolist()
    g.j["accessors"].append(acc)
    return len(g.j["accessors"]) - 1


def processar(cid, salvar, cortar=False):
    c = [x for x in json.load(open(os.path.join(RAIZ, "carros.json"), encoding="utf8")) if x["id"] == cid][0]
    W, axF, axR = float(c["W"]), float(c["axF"]), float(c["axR"])
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    j = g.j
    nomes = [m.get("name") or "" for m in j.get("materials", [])]
    prims = [p for p in g.primitivas() if "indices" in p["prim"]]
    # 1) peças de pintura com cara de porta
    caixas = []
    info = []
    for pi, p in enumerate(prims):
        I = p["idx"].reshape(-1, 3)
        lab = componentes(p["pw"], I)
        info.append(lab)
        mi = p["prim"].get("material")
        if mi is None or not nomes[mi].startswith("PAINT"):
            continue
        for L in np.unique(lab):
            m = lab == L
            if m.sum() < 200:
                continue
            P = p["pw"][I[m]].reshape(-1, 3)
            a, b = P.min(0), P.max(0)
            if abs(P[:, 0].mean()) > W / 2 - 0.35 and 0.6 < b[2] - a[2] < 1.6 and 0.5 < b[1] - a[1] < 1.3 \
                    and a[2] > axR - 0.2 and b[2] < axF + 0.2:
                caixas.append([np.sign(P[:, 0].mean()), a, b])
    # tira caixas repetidas (malha com dois materiais PAINT, peças sobrepostas)
    unicas = []
    for cx in sorted(caixas, key=lambda cx: -(cx[2] - cx[1]).prod()):
        if not any(u[0] == cx[0] and abs((u[1][2] + u[2][2]) - (cx[1][2] + cx[2][2])) < 0.5 for u in unicas):
            unicas.append(cx)
    if not unicas:
        print(cid, "nenhuma porta solta")
        return
    # nome de cada porta: lado e ordem (da frente pra trás)
    portas = []
    for lado in (-1, 1):
        ls = sorted([u for u in unicas if u[0] == lado], key=lambda u: -(u[1][2] + u[2][2]))
        for k, u in enumerate(ls[:2]):
            portas.append(("door_%s%d" % ("R" if lado > 0 else "L", k + 1), lado, u[1] - FOLGA, u[2] + FOLGA))
    # 2) cada peça (de qualquer material) que cabe numa caixa vai pra porta
    novos = {nm: [] for nm, *_ in portas}
    tirar = {}
    for pi, p in enumerate(prims):
        I = p["idx"].reshape(-1, 3)
        lab = info[pi]
        for L in np.unique(lab):
            m = lab == L
            P = p["pw"][I[m]].reshape(-1, 3)
            for nm, lado, a, b in portas:
                if np.sign(P[:, 0].mean()) != lado or abs(P[:, 0].mean()) < W / 2 - 0.4:
                    continue
                dentro = np.all((P >= a) & (P <= b), axis=1).mean()
                if dentro >= DENTRO:
                    novos[nm].append((pi, m))
                    tirar.setdefault(pi, np.zeros(len(I), bool))
                    tirar[pi] |= m
                    break
                if cortar and dentro > 0.05:
                    # forro da porta grudado no "casco" do interior: corta só os triângulos colados na lateral
                    C = p["pw"][I].mean(1)
                    corte = m & np.all((C >= a) & (C <= b), axis=1) & (np.abs(C[:, 0]) > W / 2 - 0.22)
                    if corte.sum() > 10:
                        novos[nm].append((pi, corte))
                        tirar.setdefault(pi, np.zeros(len(I), bool))
                        tirar[pi] |= corte
                        break
    for nm, lado, a, b in portas:
        n = sum(int(m.sum()) for _, m in novos[nm])
        print("  %s %s: %d triângulos em %d peças, z %.2f..%.2f" % (cid, nm, n, len(novos[nm]), a[2], b[2]))
    if not salvar:
        return
    # 3) malhas novas (em coordenadas do carro) e tira das malhas antigas
    for nm, *_ in portas:
        prs = []
        for pi, m in novos[nm]:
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
            for chave, tipo in (("TEXCOORD_0", "VEC2"), ("TEXCOORD_1", "VEC2"), ("COLOR_0", None)):
                if chave in at:
                    acc = j["accessors"][at[chave]]
                    if acc.get("componentType") != 5126:
                        continue
                    novo[chave] = add_acc(g, g.accessor(at[chave])[usados], tipo or acc["type"])
            idx = inv.astype(np.uint32)
            if np.linalg.det(Wm) < 0:   # nó espelhado: a ordem dos cantos inverte
                idx = idx.reshape(-1, 3)[:, ::-1].ravel().copy()
            vi = g.add_view(idx.tobytes(), 34963)
            j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(idx)), "type": "SCALAR"})
            pr = {"attributes": novo, "indices": len(j["accessors"]) - 1}
            if p["prim"].get("material") is not None:
                pr["material"] = p["prim"]["material"]
            prs.append(pr)
        j["meshes"].append({"name": nm, "primitives": prs})
        j["nodes"].append({"name": nm, "mesh": len(j["meshes"]) - 1})
        j["scenes"][j.get("scene", 0)]["nodes"].append(len(j["nodes"]) - 1)
    # a malha original pode estar em mais de um nó (espelhada): cada nó mexido ganha a sua cópia
    por_no = {}
    for pi, m in tirar.items():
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
    for cid in [x for x in a if not x.startswith("--")]:
        processar(cid, "--salvar" in a, "--cortar" in a)
