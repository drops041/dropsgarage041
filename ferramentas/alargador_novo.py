"""ALARGADORES NOVOS DA G5 CROSS (18/12) — os apliques de para-lama do modelo vieram tortos/quebrados.
Aqui eles são jogados fora e feitos de novo, do jeito do carro de verdade (fotos do drops):
  - faixa preta de ~9 cm em volta da boca do para-lama, saindo ~4 cm da lataria, com a borda de dentro
    arredondada e uma "aba" que entra pra dentro da caixa de roda (não aparece fresta)
  - nas duas pontas ela desce reto até embaixo (na frente até o para-choque, atrás até a saia/para-choque)
  - a curva segue a boca do para-lama do próprio modelo (vista de lado), alisada, igual nos dois lados
Uso: python3 ferramentas/alargador_novo.py saveirog5 --plastico Color_008 [--salvar]
(comece do modelo original: o script não sabe tirar alargadores que ele mesmo fez antes)"""
import json
import os
import sys

import numpy as np
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB, normais_lisas  # noqa: E402
from alargador_preto import rasterizar, CEL  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
Z0, Y0, NZ, NY = -2.6, -0.1, 520, 160
LARG = 0.09        # m: largura da faixa (vista de lado)
SALTO = 0.042      # m: quanto a borda de dentro sai da lataria
ABA = 0.10         # m: aba que entra na caixa de roda
BAIXO = 0.075      # m: altura (do modelo) onde as pontas terminam
N_ARCO = 72
N_PERFIL = 9


def contorno(ocup, ax, wy):
    """raio da boca do para-lama (do eixo até a lataria) pra cada ângulo de 0 (frente) a 180 (trás)"""
    angs = np.radians(np.linspace(0, 180, 181))
    rs = []
    for a in angs:
        r = 0.15
        while r < 1.0:
            z, y = ax + r * np.cos(a), wy + r * np.sin(a)
            i, k = int((z - Z0) / CEL), int((y - Y0) / CEL)
            if 0 <= i < NZ and 0 <= k < NY and ocup[i, k]:
                break
            r += 0.004
        rs.append(r)
    rs = np.array(rs)
    rs = ndimage.median_filter(rs, 15, mode="nearest")
    rs = ndimage.gaussian_filter1d(rs, 6, mode="nearest")
    return np.degrees(angs), rs


def main():
    a = sys.argv[1:]
    cid = a[0]
    plast = a[a.index("--plastico") + 1]
    c = [x for x in json.load(open(os.path.join(RAIZ, "carros.json"), encoding="utf8")) if x["id"] == cid][0]
    W, wy, axF, axR = float(c["W"]), float(c["wy"]), float(c["axF"]), float(c["axR"])
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    j = g.j
    nomes = [m.get("name") or "" for m in j["materials"]]
    mi_p = nomes.index(plast)
    mi_e = nomes.index("INTERIOR__escuro") if "INTERIOR__escuro" in nomes else -1
    prims, vistos = [], set()
    for p in g.primitivas():
        if id(p["prim"]) in vistos or "indices" not in p["prim"] or p["prim"].get("material") is None:
            continue
        vistos.add(id(p["prim"]))
        prims.append(p)
    # vista de lado: lataria (x da pele) e tudo que é carroceria (pra achar a boca do para-lama)
    pele = np.full((NZ, NY), -1.0)
    ocup = np.full((NZ, NY), -1.0)
    for p in prims:
        mn = nomes[p["prim"]["material"]]
        T = p["pw"][p["idx"].reshape(-1, 3)]
        C = T.mean(1)
        T = T[np.abs(C[:, 0]) > W / 2 - 0.3]
        if mn.startswith("PAINT"):
            rasterizar(T, pele, Z0, Y0, NZ, NY)
            rasterizar(T, ocup, Z0, Y0, NZ, NY)
        elif mn == plast:
            rasterizar(T, ocup, Z0, Y0, NZ, NY)
    ocup = ndimage.binary_closing(ocup > 0, iterations=3)
    # onde a lataria aparece de verdade (pintura por fora de tudo): o alargador novo cobre até ali
    plast_g = np.full((NZ, NY), -1.0)
    for p in prims:
        if p["prim"]["material"] != mi_p:
            continue
        T = p["pw"][p["idx"].reshape(-1, 3)]
        C = T.mean(1)
        rasterizar(T[np.abs(C[:, 0]) > W / 2 - 0.25], plast_g, Z0, Y0, NZ, NY)
    lataria_vista = (pele > 0) & (pele > plast_g + 0.003)

    def largura(ax, ang, rs):
        """largura do alargador velho em cada ângulo (até onde a lataria volta a aparecer)"""
        ls = []
        for t, r0 in zip(ang, rs):
            tr = np.radians(t)
            r = r0 + 0.03
            while r < r0 + 0.25:
                z, y = ax + r * np.cos(tr), wy + r * np.sin(tr)
                i, k = int((z - Z0) / CEL), int((y - Y0) / CEL)
                if 0 <= i < NZ and 0 <= k < NY and lataria_vista[i, k] and lataria_vista[min(i + 1, NZ - 1), k]:
                    break
                r += 0.004
            ls.append(r - r0)
        ls = np.clip(ndimage.median_filter(np.array(ls), 21, mode="nearest"), LARG, 0.17)
        return ndimage.gaussian_filter1d(ls, 8, mode="nearest") + 0.012
    # pele com os buracos tapados (embaixo do alargador velho às vezes não tem lataria)
    tem = pele > 0
    idx = ndimage.distance_transform_edt(~tem, return_distances=False, return_indices=True)
    pele_cheia = pele[idx[0], idx[1]]
    pele_cheia = ndimage.gaussian_filter(pele_cheia, 2.0)

    def x_pele(z, y):
        i = np.clip(((np.asarray(z) - Z0) / CEL).astype(int), 0, NZ - 1)
        k = np.clip(((np.asarray(y) - Y0) / CEL).astype(int), 0, NY - 1)
        return pele_cheia[i, k]

    # 1) tira os alargadores velhos (plástico e o arco escuro virado pra fora) em volta das duas rodas
    tirados = 0
    bocas = {}
    for nome, ax in (("frente", axF), ("tras", axR)):
        bocas[nome] = contorno(ocup, ax, wy)
    for p in prims:
        mat = p["prim"]["material"]
        if mat not in (mi_p, mi_e):
            continue
        I = p["idx"].reshape(-1, 3)
        T = p["pw"][I]
        C = T.mean(1)
        n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        lado = np.sign(C[:, 0])
        fora = (np.abs(C[:, 0]) > W / 2 - 0.25) & (n[:, 0] * lado > (0.2 if mat == mi_e else -0.5))
        tira = np.zeros(len(I), bool)
        for nome, ax in (("frente", axF), ("tras", axR)):
            ang, rs = bocas[nome]
            r = np.hypot(C[:, 2] - ax, C[:, 1] - wy)
            t = np.degrees(np.arctan2(C[:, 1] - wy, C[:, 2] - ax))
            ro = np.interp(np.clip(t, 0, 180), ang, rs)
            no_arco = (t > -5) & (t < 185) & (r > ro - 0.06) & (r < ro + LARG + 0.14)
            # em cima do arco o alargador velho de trás era mais alto: tira até mais longe (sem pegar saia/para-choque)
            no_arco |= (t > 15) & (t < 165) & (r > ro - 0.06) & (r < ro + LARG + 0.24)
            # as pontas que descem (embaixo da linha do eixo)
            zf, zt = ax + rs[0], ax - rs[-1]
            ponta = (C[:, 1] < wy + 0.02) & (((C[:, 2] > zf - 0.06) & (C[:, 2] < zf + LARG + 0.06)) |
                                              ((C[:, 2] < zt + 0.06) & (C[:, 2] > zt - LARG - 0.06)))
            tira |= fora & (no_arco | ponta)
            # o avesso do alargador velho de trás (virado pra dentro) aparecia como risco escuro por cima do novo
            avesso = (np.abs(C[:, 0]) > W / 2 - 0.15) & (n[:, 0] * lado < -0.5) & (t > 15) & (t < 165) \
                & (r > ro + 0.02) & (r < ro + LARG + 0.3)
            if nome == "tras":
                tira |= avesso
        if tira.any():
            tirados += int(tira.sum())
            resto = I[~tira].astype(np.uint32).ravel()
            if len(resto) == 0:
                resto = np.zeros(3, np.uint32)
            vi = g.add_view(resto.tobytes(), 34963)
            j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(resto)), "type": "SCALAR"})
            p["prim"]["indices"] = len(j["accessors"]) - 1
    print("tirou %d triângulos dos alargadores velhos" % tirados)

    # 2) faz os novos: caminho (vista de lado) = desce reto na ponta da frente, arco, desce reto na de trás
    V, F = [], []
    perfil_s = np.linspace(0, 1, N_PERFIL)
    # altura da faixa acima da lataria ao longo da largura (borda de dentro alta e arredondada)
    perfil_h = SALTO * (1.0 - perfil_s ** 1.6) * np.clip(0.75 + perfil_s * 2.5, 0, 1) + 0.004
    for nome, ax in (("frente", axF), ("tras", axR)):
        ang, rs = bocas[nome]
        ls = largura(ax, ang, rs)
        print("  %s: largura %.0f..%.0f cm" % (nome, ls.min() * 100, ls.max() * 100))
        cam, dirs, larg = [], [], []
        # ponta da frente (z maior), de baixo pra cima
        r0 = rs[0]
        for y in np.linspace(BAIXO, wy, 8)[:-1]:
            cam.append((ax + r0, y))
            dirs.append((1.0, 0.0))
            larg.append(ls[0])
        for t in np.linspace(0, 180, N_ARCO):
            r = np.interp(t, ang, rs)
            tr = np.radians(t)
            cam.append((ax + r * np.cos(tr), wy + r * np.sin(tr)))
            dirs.append((np.cos(tr), np.sin(tr)))
            larg.append(np.interp(t, ang, ls))
        r1 = rs[-1]
        for y in np.linspace(wy, BAIXO, 8)[1:]:
            cam.append((ax - r1, y))
            dirs.append((-1.0, 0.0))
            larg.append(ls[-1])
        cam, dirs = np.array(cam), np.array(dirs)
        npt = len(cam)
        for lado in (1, -1):
            base = sum(len(v) for v in V)
            pts = []
            for (z, y), (dz, dy), lg in zip(cam, dirs, larg):
                zs = z + dz * (perfil_s * lg - 0.008)
                ys = y + dy * (perfil_s * lg - 0.008)
                xp = x_pele(zs, ys)
                linha = [(lado * (x + h), yy, zz) for x, h, yy, zz in zip(xp, perfil_h, ys, zs)]
                # aba pra dentro da caixa de roda
                zi, yi = z - dz * 0.012, y - dy * 0.012
                xi = xp[0] + perfil_h[0]
                linha = [(lado * (xi - ABA), yi, zi), (lado * (xi - 0.01), yi, zi)] + linha
                pts.append(linha)
            pts = np.array(pts)                     # (npt, nperfil+2, 3)
            # alisa o x ao longo do caminho (sem ondinha)
            pts[:, :, 0] = ndimage.gaussian_filter1d(pts[:, :, 0], 2.0, axis=0, mode="nearest")
            m = pts.shape[1]
            V.append(pts.reshape(-1, 3))
            for i in range(npt - 1):
                for k in range(m - 1):
                    a0 = base + i * m + k
                    b0 = base + (i + 1) * m + k
                    tri = [(a0, b0, a0 + 1), (a0 + 1, b0, b0 + 1)]
                    for t in tri:
                        F.append(t if lado > 0 else t[::-1])
    V = np.concatenate(V)
    F = np.array(F, np.int64)
    # a face tem que apontar pra fora: confere pela média da normal em x
    nv = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    lado_f = np.sign(V[F].mean(1)[:, 0])
    if np.mean(nv[:, 0] * lado_f) < 0:
        F = F[:, ::-1].copy()
    N = normais_lisas(V, F.ravel())
    print("alargadores novos: %d vértices, %d triângulos" % (len(V), len(F)))
    if "--salvar" not in a:
        return
    pa = g.add_accessor_vec3(V)
    na = g.add_accessor_vec3(N)
    dados = F.astype(np.uint32).ravel()
    vi = g.add_view(dados.tobytes(), 34963)
    j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(dados)), "type": "SCALAR"})
    j["meshes"].append({"name": "ALARGADORES", "primitives": [{"attributes": {"POSITION": pa, "NORMAL": na},
                                                                 "indices": len(j["accessors"]) - 1, "material": mi_p}]})
    j["nodes"].append({"name": "ALARGADORES", "mesh": len(j["meshes"]) - 1})
    j["scenes"][j.get("scene", 0)]["nodes"].append(len(j["nodes"]) - 1)
    g.salvar(arq)
    print("gravou", arq)


if __name__ == "__main__":
    main()
