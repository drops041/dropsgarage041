"""CORTAR PORTAS — abre a porta de um carro que veio de chapa única (ou com o corte sujo), pelo risco da porta.

A receita é o contorno de cada porta visto de lado, em metros: [(z, y), ...] (z = pra frente, y = altura). Vale pros dois lados.
O que ele faz em cada porta:
  - corta a chapa, o vidro, a moldura e o forro exatamente nesse contorno (triângulo atravessado é dividido, nada fica dentado)
  - peça pequena (maçaneta, retrovisor, alto-falante, puxador) vai inteira pra porta ou fica inteira no carro
  - banco, painel, assoalho e tudo que entra fundo na cabine fica no carro
  - faz a borda da porta, a chapa de dentro, e no carro a beirada do vão e o batente
Uso dentro de outra ferramenta:  cortar(cid, {"F": [...], "R": [...]}, fica=[(lo, hi), ...])
"""
import json
import os
import sys

import numpy as np
from scipy.interpolate import RegularGridInterpolator
from scipy.ndimage import distance_transform_edt, gaussian_filter1d, median_filter
from shapely.geometry import Point, Polygon
from shapely.prepared import prep

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carros_novos_2912 import compactar, material, nova_malha  # noqa: E402
from g4_4portas import Peca, densa, raio, recortar, saia, sup_n, virar  # noqa: E402
from glb_io import GLB  # noqa: E402
from portas import dobradica, quat  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CASCA = ("PAINT", "GLASS")
FRESTA = 0.0025


def mapa_da_pele(pecas, lado, zr, yr):
    """x da lateral de fora em cada (z, y), sem maçaneta nem retrovisor"""
    L = []
    for q in pecas:
        if q.mn.split("__")[0] not in CASCA:
            continue
        T = q.T * [lado, 1, 1]
        ar = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2
        for c in np.unique(q.c):
            s = q.c == c
            if ar[s].sum() > 0.05:
                t = T[s]
                L.append(t[t[:, :, 0].max(1) > .3])
    T = np.concatenate(L)
    zs, ys = np.arange(zr[0], zr[1], .02), np.arange(yr[0], yr[1], .015)
    G = np.stack(np.meshgrid(zs, ys, indexing="ij"), 2).reshape(-1, 2)
    S = raio(T, G)[0].reshape(len(zs), len(ys))
    falta = np.isnan(S)
    S = S[tuple(distance_transform_edt(falta, return_distances=False, return_indices=True))]
    S = gaussian_filter1d(S, 1.5, 0)
    return RegularGridInterpolator((zs, ys), S, bounds_error=False, fill_value=None)


def cortar(cid, contornos, fica=(), vai=(), cintura=None, prof=0.17, angulo=62.0, forro=(0.045, 0.045, 0.048), recuo=0.0):
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    pecas = [Peca(g, p) for p in g.primitivas() if len(p["idx"]) >= 3]
    ms = g.j["materials"]
    pint = next(i for i, m in enumerate(ms) if m["name"].startswith("PAINT") and "liso" in m["name"])
    escuro = material(g, "INTERIOR__porta_dentro", forro, 0, 0.8)
    pols = {k: Polygon(v).buffer(0) for k, v in contornos.items()}
    cx = {k: np.array(v) for k, v in contornos.items()}
    ap = np.concatenate([np.array(v) for v in contornos.values()])
    zr, yr = (ap[:, 0].min() - .25, ap[:, 0].max() + .25), (ap[:, 1].min() - .1, ap[:, 1].max() + .08)
    if cintura is None:
        cintura = yr[0] + .1 + .62 * (ap[:, 1].max() - ap[:, 1].min())
    novas = {}
    partes = []

    def caixa(T):
        v = T.reshape(-1, 3)
        return v.min(0), v.max(0)

    def e_solta(T, k, fundura):
        """peça de pintura que já é a porta inteira (veio separada do carro no modelo)"""
        lo, hi = caixa(T)
        a, b = caixa(np.insert(cx[k][:, ::-1], 0, 0, 1)[:, None].repeat(3, 1))
        return (lo[0] > .3 and hi[2] - lo[2] > .8 * (b - a)[2] and hi[1] - lo[1] > .6 * (b - a)[1]
                and np.percentile(fundura(T.reshape(-1, 3)), 30) < .02          # é a chapa de fora mesmo, não um friso de dentro
                and lo[2] > a[2] - .1 and hi[2] < b[2] + .1 and lo[1] > a[1] - .06 and hi[1] < b[1] + .06)

    def poe(onde, mat, T, N, lado):
        if len(T):
            if lado < 0:
                T, N = T[:, ::-1] * [-1, 1, 1], N[:, ::-1] * [-1, 1, 1]
            novas.setdefault((onde, mat), []).append((T, N))

    for lado in (-1, 1):
        S = mapa_da_pele(pecas, lado, zr, yr)
        fundura = lambda P: S(np.stack([np.clip(P[..., 2], *zr), np.clip(P[..., 1], *yr)], -1)) - P[..., 0]
        for k, pol in pols.items():
            onde = "P%s%s" % (k, "R" if lado > 0 else "L")
            porta = pol.buffer(-FRESTA, join_style=1)
            pp = prep(pol)
            pele, peleN, pele_corpo = [], [], []      # chapa (pintura) da porta e do carro em volta, pra tirar as bordas
            solta = []
            tem_solta = any(e_solta(q.T[q.c == cc] * [lado, 1, 1], k, fundura) for q in pecas if q.mn.startswith("PAINT") and len(q.T) for cc in np.unique(q.c))
            meu = []                                  # tudo que é casca da porta (chapa, moldura, menos vidro), pra chapa de dentro
            for q in pecas:
                T = q.T * [lado, 1, 1]
                N = q.N * [lado, 1, 1]
                if lado < 0:
                    T, N = T[:, ::-1], N[:, ::-1]
                c = T.mean(1)
                perto = (c[:, 0] > .25) & (c[:, 2] > ap[:, 0].min() - .4) & (c[:, 2] < ap[:, 0].max() + .4) & (c[:, 1] > ap[:, 1].min() - .15) & (c[:, 1] < ap[:, 1].max() + .15)
                if not perto.any():
                    continue
                cl = q.mn.split("__")[0]
                d = fundura(c)
                nn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
                emp = np.abs(nn[:, 0]) > .8 * (np.linalg.norm(nn, axis=1) + 1e-12)
                vai_ = np.zeros(len(T), bool)         # inteiro pra porta
                some = np.zeros(len(T), bool)
                clip = np.zeros(len(T), bool)         # dividido pelo contorno
                for cc in np.unique(q.c[perto]):
                    s = q.c == cc
                    v = T[s].reshape(-1, 3)
                    lo, hi = v.min(0), v.max(0)
                    if any((lo >= a).all() and (hi <= b).all() for a, b in fica):
                        continue
                    if any((lo >= a).all() and (hi <= b).all() for a, b in vai):
                        cen = Point((lo[2] + hi[2]) / 2, (lo[1] + hi[1]) / 2)
                        if pp.contains(cen) or (k == "F" and not any(o.contains(cen) for o in pols.values())):
                            vai_ |= s
                        continue
                    if cl == "PAINT" and e_solta(T[s], k, fundura):
                        solta.append((T[s], N[s]))    # a porta já vinha solta: vai com a aba dela; só apara o que passa do risco
                        some |= s
                        continue
                    ds = fundura(v)
                    pequena = max(hi[2] - lo[2], hi[1] - lo[1]) < .38
                    cen = Point((lo[2] + hi[2]) / 2, (lo[1] + hi[1]) / 2)
                    if pequena and ds.min() < -.045 and k == "F" and hi[1] > cintura - .12 and pol.distance(cen) < .12:
                        vai_ |= s                     # retrovisor
                    elif pequena and ds.max() < prof + .06:
                        if pp.contains(cen):
                            vai_ |= s
                    elif cl == "PAINT" and tem_solta:
                        pele_corpo.append(T[s & perto])          # coluna e batente do próprio carro: fica
                    elif cl in CASCA:
                        clip |= s & (d < .06)
                    elif np.percentile(ds, 97) < .27 and lo[0] > .3:
                        clip |= s & (d < prof + .03)
                    else:                             # forro da porta emendado no resto da cabine: só a parte em pé, virada pro lado
                        clip |= s & ((d < .035) | ((d < prof) & emp))
                clip &= perto
                for t, n in solta:
                    poe(onde, q.mat, *recortar(t, n, pol.buffer(.003), True), lado)
                    dt, dn = recortar(t, n, porta, True)       # pele da porta solta, pra medir a chapa de dentro
                    m = fundura(dt.mean(1)) < .03
                    pele.append(dt[m]), meu.append((dt[m], dn[m]))
                solta.clear()
                if clip.any():
                    dt, dn = recortar(T[clip], N[clip], porta, True)
                    ft, fn_ = recortar(T[clip], N[clip], pol, False)
                    if cl == "PAINT":
                        pele.append(dt), peleN.append(dn), pele_corpo.append(ft)
                    if cl != "GLASS":
                        m = fundura(dt.mean(1)) < .03 if len(dt) else np.zeros(0, bool)
                        meu.append((dt[m], dn[m]))
                    poe(onde, q.mat, dt, dn, lado)
                else:
                    ft, fn_ = np.zeros((0, 3, 3)), np.zeros((0, 3, 3))
                if vai_.any():
                    poe(onde, q.mat, T[vai_], N[vai_], lado)
                if clip.any() or vai_.any() or some.any():
                    s = ~(clip | vai_ | some)
                    if lado < 0:
                        ft, fn_ = ft[:, ::-1] * [-1, 1, 1], fn_[:, ::-1] * [-1, 1, 1]
                    comp = np.full(len(ft), q.c.max() + 1 if len(q.c) else 0)
                    q.T, q.N, q.c = np.concatenate([q.T[s], ft]), np.concatenate([q.N[s], fn_]), np.concatenate([q.c[s], comp])
                    q.mudou = True
            # ---- bordas
            sup_p = np.concatenate([a for a, _ in meu])
            sup_n_ = np.concatenate([b for _, b in meu])
            fx = np.abs(np.cross(sup_p[:, 1] - sup_p[:, 0], sup_p[:, 2] - sup_p[:, 0])[:, 0])
            boas = fx > 1e-8
            sup_p, sup_n_ = sup_p[boas], sup_n_[boas]
            corpo = np.concatenate(pele_corpo) if pele_corpo else sup_p
            for quem, linha, sup, dentro in (("porta", porta, sup_p, True), ("corpo", pol, corpo, False)):
                L = densa(np.array(linha.exterior.coords), .015)
                x = S(L)
                tg = np.gradient(L, axis=0)
                tg /= np.linalg.norm(tg, axis=1, keepdims=True) + 1e-12
                n2 = np.stack([tg[:, 1], -tg[:, 0]], 1)
                if not Polygon(linha.exterior.coords).contains(Point(L[len(L) // 3] + n2[len(L) // 3] * .004)):
                    n2 = -n2                          # n2 aponta pra dentro da porta
                xr = raio(sup, L + n2 * (.0012 if dentro else -.0012))[0]
                x = np.where(np.isnan(xr) | (np.abs(xr - x) > .03), np.where(np.isnan(xr), x - .002, xr), xr)
                x0 = S(L)                             # tira pulo (o raio às vezes acha uma peça de trás)
                x = x0 + gaussian_filter1d(median_filter(x - x0, 11, mode="wrap"), 1.5, mode="wrap")
                P3 = np.stack([x, L[:, 1], L[:, 0]], 1)
                baixo = 1 - np.clip((L[:, 1] - cintura) / .08, 0, 1)
                if quem == "porta":
                    f = .020 + .024 * baixo
                    t_, n_ = saia(P3, np.stack([-f, 0 * f, 0 * f], 1), np.stack([0 * f, -n2[:, 1], -n2[:, 0]], 1))
                    poe(onde, pint, t_, n_, lado)
                else:
                    f = .030 + .030 * baixo
                    alvo = np.stack([0 * f, n2[:, 1], n2[:, 0]], 1)
                    t_, n_ = saia(P3, np.stack([-f, 0 * f, 0 * f], 1), alvo)
                    poe("vao", pint, t_, n_, lado)
                    B0 = P3 - np.stack([f, 0 * f, 0 * f], 1)            # batente: aba pra dentro do vão, e a volta dela
                    W = alvo * (.012 + .016 * baixo)[:, None]
                    t_, n_ = saia(B0, W, np.tile([1.0, 0, 0], (len(f), 1)))
                    poe("vao", pint, t_, n_, lado)
                    t_, n_ = saia(B0 + W, np.tile([-.05, 0, 0], (len(f), 1)), alvo)
                    poe("vao", escuro, t_, n_, lado)
            # ---- chapa de dentro: a mesma casca, mais funda e virada
            if recuo:                                 # porta que já tem aba própria: a chapa de dentro fica recuada dela
                sup_p, sup_n_ = recortar(sup_p, sup_n_, pol.buffer(-recuo), True)
            a = sup_p.reshape(-1, 3).copy()
            b = 1 - np.clip((a[:, 1] - cintura) / .08, 0, 1)
            a[:, 0] -= .020 + .023 * b
            t_, n_ = virar(a.reshape(-1, 3, 3), sup_n_)
            poe(onde, escuro, t_, n_, lado)
            so_chapa = np.concatenate(pele) if pele else sup_p
            q_ = so_chapa.reshape(-1, 3) * [lado, 1, 1]
            partes.append([onde, dobradica(q_, lado), quat([0, 1, 0], -lado * (angulo if k == "F" else angulo - 2))])
    for q in pecas:
        if q.mudou:
            q.gravar(g)
    for (onde, mat), L in novas.items():
        T, N = np.concatenate([a for a, _ in L]), np.concatenate([b for _, b in L])
        nome = ms[mat]["name"].split("__")
        nova_malha(g, ("%s__%s" if onde != "vao" else "%s_porta_%s") % (onde, nome[1] if len(nome) > 1 else nome[0]), T.reshape(-1, 3), np.arange(len(T) * 3).reshape(-1, 3), mat, N.reshape(-1, 3))
    compactar(g)
    g.salvar(arq)
    cj = os.path.join(RAIZ, "carros.json")
    carros = json.load(open(cj, encoding="utf8"))
    e = next(c for c in carros if c["id"] == cid)
    e.setdefault("partes", {})["portas"] = {"nome": "portas", "p": sorted(partes, key=lambda p: ["PFL", "PRL", "PFR", "PRR"].index(p[0]))}
    json.dump(carros, open(cj, "w", encoding="utf8"), ensure_ascii=False, indent=1)
    print("  portas cortadas:", [p[0] for p in partes], {k[0] + ":" + ms[k[1]]["name"][:14]: sum(len(a) for a, _ in v) for k, v in novas.items() if k[0] in ("PFL", "PRL")})
