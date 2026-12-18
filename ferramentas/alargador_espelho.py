"""ALARGADOR DA FRENTE REFEITO (18/12) — no modelo da G5 Cross o alargador da frente veio quebrado (arco fino,
pedaço torto saindo do para-lama, lataria branca por cima). O de trás está certo. Aqui:
  1. tira da frente os pedaços do alargador (plástico Color_008 e o arco "INTERIOR__escuro" virado pra fora)
  2. copia o alargador de trás pra roda da frente, espelhado (o lado que encosta na porta continua do lado da
     porta) e encaixado na curva do para-lama da frente (mesma folga que ele tem em cima da lataria de trás)
  3. depois rode o alargador_preto.py --salvar (a lataria que fica dentro do alargador novo vira plástico)
Uso: python3 ferramentas/alargador_espelho.py saveirog5 --plastico Color_008 [--escuro INTERIOR__escuro] [--salvar]"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB, normais_lisas  # noqa: E402
from alargador_preto import rasterizar, CEL  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
Z0, Y0, NZ, NY = -3.5, -0.2, 700, 200
ANG = (2.0, 178.0)       # graus em volta do eixo (0 = pra frente do carro, 90 = em cima): só o arco
RAIO_MAX = 0.70          # (mais que isso pega para-choque e santantônio)
Y_MAX = 0.55             # m acima do eixo


def angulo(C, ax, wy):
    a = np.degrees(np.arctan2(C[:, 1] - wy, C[:, 2] - ax))
    return np.where(a < -90, a + 360, a)


def main():
    a = sys.argv[1:]
    cid = a[0]
    plast = a[a.index("--plastico") + 1]
    escuro = a[a.index("--escuro") + 1] if "--escuro" in a else "INTERIOR__escuro"
    c = [x for x in json.load(open(os.path.join(RAIZ, "carros.json"), encoding="utf8")) if x["id"] == cid][0]
    W, wy, axF, axR = float(c["W"]), float(c["wy"]), float(c["axF"]), float(c["axR"])
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    j = g.j
    nomes = [m.get("name") or "" for m in j["materials"]]
    mi_p = nomes.index(plast)
    mi_e = nomes.index(escuro) if escuro in nomes else -1
    prims, vistos = [], set()
    for p in g.primitivas():
        if id(p["prim"]) in vistos or "indices" not in p["prim"] or p["prim"].get("material") is None:
            continue
        vistos.add(id(p["prim"]))
        prims.append(p)
    # lataria vista de lado: |x| da pele de fora em cada célula (pra encaixar o alargador na curva)
    pele = {}
    for lado in (1, -1):
        gr = np.full((NZ, NY), -1.0)
        for p in prims:
            if not nomes[p["prim"]["material"]].startswith("PAINT"):
                continue
            T = p["pw"][p["idx"].reshape(-1, 3)]
            C = T.mean(1)
            rasterizar(T[(np.sign(C[:, 0]) == lado) & (np.abs(C[:, 0]) > W / 2 - 0.3)], gr, Z0, Y0, NZ, NY)
        pele[lado] = gr

    def x_pele(lado, y, z):
        i = np.clip(((z - Z0) / CEL).astype(int), 0, NZ - 1)
        k = np.clip(((y - Y0) / CEL).astype(int), 0, NY - 1)
        return pele[lado][i, k]

    def x_pele_v(lados, y, z):
        i = np.clip(((z - Z0) / CEL).astype(int), 0, NZ - 1)
        k = np.clip(((y - Y0) / CEL).astype(int), 0, NY - 1)
        return np.where(lados > 0, pele[1][i, k], pele[-1][i, k])

    # 1) tira os pedaços da frente  2) junta os de trás
    novos_T = []
    tirados = 0
    for p in prims:
        mat = p["prim"]["material"]
        if mat not in (mi_p, mi_e):
            continue
        idx = p["idx"].reshape(-1, 3)
        T = p["pw"][idx]
        C = T.mean(1)
        n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        lado = np.sign(C[:, 0])
        fora = (np.abs(C[:, 0]) > W / 2 - 0.25) & (n[:, 0] * lado > (0.2 if mat == mi_e else -0.3))
        rF = np.hypot(C[:, 2] - axF, C[:, 1] - wy)
        aF = angulo(C, axF, wy)
        tira = fora & (rF > 0.85 * wy) & (rF < RAIO_MAX) & (aF > ANG[0]) & (aF < ANG[1]) & (C[:, 1] < wy + Y_MAX)
        if mat == mi_p:
            # o "bico" torto do canto do para-choque: plástico da frente que sai mais de 3,5 cm pra fora da lataria
            xp = np.array([x_pele(int(s), np.array([cc[1]]), np.array([cc[2]]))[0] for s, cc in zip(lado, C)])
            espinho = (rF < 0.85) & (aF > -70.0) & (aF <= ANG[0]) & (xp > 0) & (np.abs(C[:, 0]) - xp > 0.035)
            tira |= espinho
        if mat in (mi_p, mi_e):
            # qualquer sobra na frente que fique espetada mais de 4 cm pra fora da lataria
            xp = x_pele_v(lado, C[:, 1], C[:, 2])
            tira |= (np.abs(C[:, 2] - axF) < 0.85) & (xp > 0) & (np.abs(C[:, 0]) - xp > 0.04) & (C[:, 1] > 0.0)
        if mat == mi_p:
            rR = np.hypot(C[:, 2] - axR, C[:, 1] - wy)
            aR = angulo(C, axR, wy)
            copia = fora & (rR > 0.85 * wy) & (rR < RAIO_MAX) & (aR > ANG[0]) & (aR < ANG[1]) & (C[:, 1] < wy + Y_MAX)
            if copia.any():
                novos_T.append(T[copia])
        if tira.any():
            tirados += int(tira.sum())
            if "--salvar" in a:
                resto = idx[~tira].astype(np.uint32).ravel()
                if len(resto) == 0:
                    resto = np.zeros(3, np.uint32)
                vi = g.add_view(resto.tobytes(), 34963)
                j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(resto)), "type": "SCALAR"})
                p["prim"]["indices"] = len(j["accessors"]) - 1
    T = np.concatenate(novos_T)
    print("tirou %d triângulos da frente; copia %d de trás" % (tirados, len(T)))
    # espelha em z em volta do meio dos eixos, mantendo a folga em cima da lataria
    V = T.reshape(-1, 3).copy()
    lado = np.sign(V[:, 0])
    z_novo = axF - (V[:, 2] - axR)
    folga = np.zeros(len(V))
    xr = np.abs(V[:, 0])
    for s in (1, -1):
        m = lado == s
        xp_tras = x_pele(s, V[m, 1], V[m, 2])
        xp_frente = x_pele(s, V[m, 1], z_novo[m])
        ok = (xp_tras > 0) & (xp_frente > 0)
        f = np.clip(xr[m] - xp_tras, -0.02, 0.10)
        xr_m = xr[m].copy()
        xr_m[ok] = xp_frente[ok] + f[ok]
        xr[m] = xr_m
        folga[m] = np.where(ok, f, np.nan)
    print("folga média do alargador em cima da lataria: %.3f m" % np.nanmean(folga))
    V[:, 0] = lado * xr
    V[:, 2] = z_novo
    tris = np.arange(len(V)).reshape(-1, 3)[:, ::-1].copy()   # espelhou: inverte a ordem (face pra fora)
    # a ponta do alargador de trás encosta no para-choque de trás, que é mais largo: na frente ela fica espetada
    xpv = x_pele_v(lado, V[:, 1], V[:, 2])
    sai = np.where(xpv > 0, np.abs(V[:, 0]) - xpv, 0.0).reshape(-1, 3).max(1)
    bom = (sai < 0.075) & (V[:, 2].reshape(-1, 3).max(1) < axF + 0.62)
    print("pontas espetadas tiradas do alargador novo:", int((~bom).sum()))
    tris = tris[bom]
    # junta vértices iguais pra normal lisa
    chave = np.round(V / 0.0005).astype(np.int64)
    _, unico, inv = np.unique(chave, axis=0, return_index=True, return_inverse=True)
    Vu = V[unico]
    tris = inv.ravel()[tris]
    N = normais_lisas(Vu, tris)
    if "--salvar" not in a:
        return
    pa = g.add_accessor_vec3(Vu)
    na = g.add_accessor_vec3(N)
    dados = tris.astype(np.uint32).ravel()
    vi = g.add_view(dados.tobytes(), 34963)
    j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(dados)), "type": "SCALAR"})
    j["meshes"].append({"name": "ALARGADOR_FRENTE", "primitives": [{"attributes": {"POSITION": pa, "NORMAL": na},
                                                                      "indices": len(j["accessors"]) - 1, "material": mi_p}]})
    j["nodes"].append({"name": "ALARGADOR_FRENTE", "mesh": len(j["meshes"]) - 1})
    j["scenes"][j.get("scene", 0)]["nodes"].append(len(j["nodes"]) - 1)
    g.salvar(arq)
    print("gravou", arq)


if __name__ == "__main__":
    main()
