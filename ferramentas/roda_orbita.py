#!/usr/bin/env python3
"""RODA DE 5 PÁS (29/12) — feita em cima do modelo simples que o dono mandou (orbital_style_wheel_18in.glb: 5 raios em forma de pá
levemente torcidos, cubo grande com 5 parafusos e tampa). As medidas dos raios são as do arquivo dele; aqui entram as quinas
arredondadas, a pá abaulada com chanfro polido, a parede de dentro da janela, a aba em degrau e os parafusos no rebaixo.
uso: roda_orbita.py saida.glb"""
import os
import sys

import numpy as np
from scipy.spatial import Delaunay, cKDTree
from shapely import contains_xy
from shapely.geometry import Point, Polygon
from shapely.affinity import rotate
from shapely.ops import unary_union

sys.path.insert(0, os.path.dirname(__file__))
import roda_gota as RG  # noqa: E402

# contorno do raio no arquivo dele (raio da roda = 1; aqui em volta de +y)
PA = np.array([[0.18, 0.30], [0.222, 0.545], [0.186, 0.93], [-0.125, 0.95], [-0.20, 0.56], [-0.168, 0.30]])
N, R_CUBO, R_ABA, R_PARAF = 5, 0.470, 0.868, 0.352
ESP = 0.26


def contorno():
    pas = [rotate(Polygon(PA).buffer(0.03, 24).buffer(-0.03, 24), 360 / N * k, origin=(0, 0)) for k in range(N)]
    cheio = unary_union(pas + [Point(0, 0).buffer(R_CUBO, 96), Point(0, 0).buffer(1.0, 160).difference(Point(0, 0).buffer(R_ABA - 0.028, 160))])
    jan = Point(0, 0).buffer(0.99, 160).difference(cheio)
    jan = jan.buffer(0.115, 48).buffer(-0.165, 48).buffer(0.050, 32)      # cantos da janela redondos (era quina viva)
    return [j for j in getattr(jan, "geoms", [jan]) if j.area > 0.01]


def altura(r):
    """meio da pá: sai alto do cubo, desce e volta a subir pra encostar na aba (côncava)"""
    return np.interp(r, [0.0, 0.30, 0.40, 0.47, 0.56, 0.68, 0.80, 0.90], [0.405, 0.405, 0.400, 0.380, 0.345, 0.322, 0.330, 0.350])


def main():
    from scipy.ndimage import gaussian_filter1d
    rr = np.linspace(0, 1, 401)
    hh = gaussian_filter1d(altura(rr), 12, mode="nearest")
    base = lambda r: np.interp(r, rr, hh)
    J = contorno()
    furos = [Point(R_PARAF * np.cos(a), R_PARAF * np.sin(a)).buffer(0.056, 28) for a in np.pi / 2 + 2 * np.pi * (np.arange(N) + 0.5) / N]
    dentro_r, fora_r = 0.262, R_ABA + 0.012
    borda = []
    for j in J:
        L = j.exterior.length
        borda.append(np.array([j.exterior.interpolate(s).coords[0] for s in np.linspace(0, L, int(L / 0.0135), endpoint=False)]))
    B = np.concatenate(borda)
    kd = cKDTree(np.concatenate([np.array([j.exterior.interpolate(s).coords[0] for s in np.linspace(0, j.exterior.length, 2600)]) for j in J]))
    face = Point(0, 0).buffer(fora_r, 180).difference(Point(0, 0).buffer(dentro_r, 96))
    P = [B]
    faixa = unary_union(J)
    for d, passo in ((0.006, 0.0135), (0.014, 0.0145), (0.024, 0.016), (0.040, 0.022), (0.062, 0.026)):      # anéis em volta da janela (chanfro liso)
        for j in J:
            e = j.buffer(d, 32).exterior
            P.append(np.array([e.interpolate(s).coords[0] for s in np.linspace(0, e.length, int(e.length / passo), endpoint=False)]))
    for f in furos:
        for d in (0.0, 0.010):
            e = f.buffer(d).exterior
            P.append(np.array([e.interpolate(s).coords[0] for s in np.linspace(0, e.length, 40, endpoint=False)]))
    for r in np.arange(dentro_r + 0.028, fora_r - 0.01, 0.028):
        n = int(2 * np.pi * r / 0.028)
        a = 2 * np.pi * (np.arange(n) + 0.5 * (int(r * 1000) % 2)) / n
        q = np.stack([r * np.cos(a), r * np.sin(a)], 1)
        longe = kd.query(q)[0] > 0.074
        perto_f = np.min([np.hypot(q[:, 0] - f.centroid.x, q[:, 1] - f.centroid.y) for f in furos], 0) > 0.076
        P.append(q[longe & perto_f])
    for r, n in ((dentro_r, 96), (fora_r, 220)):
        a = 2 * np.pi * np.arange(n) / n
        P.append(np.stack([r * np.cos(a), r * np.sin(a)], 1))
    Q = np.concatenate(P)
    rq = np.hypot(Q[:, 0], Q[:, 1])
    fica = (rq > dentro_r - 1e-6) & (rq < fora_r + 1e-6) & ~contains_xy(faixa.buffer(-0.0012), Q[:, 0], Q[:, 1])
    fica &= ~contains_xy(unary_union(furos).buffer(-0.0012), Q[:, 0], Q[:, 1])
    Q = np.unique(np.round(Q[fica], 5), axis=0)
    T = Delaunay(Q).simplices
    c = Q[T].mean(1)
    ok = contains_xy(face, c[:, 0], c[:, 1]) & ~contains_xy(faixa, c[:, 0], c[:, 1]) & ~contains_xy(unary_union(furos), c[:, 0], c[:, 1])
    T = T[ok]
    d = Q[T]
    ar = (d[:, 1, 0] - d[:, 0, 0]) * (d[:, 2, 1] - d[:, 0, 1]) - (d[:, 1, 1] - d[:, 0, 1]) * (d[:, 2, 0] - d[:, 0, 0])
    T[ar < 0] = T[ar < 0][:, ::-1]

    def x_face(p):
        r = np.hypot(p[:, 0], p[:, 1])
        dj = kd.query(p)[0]
        ch = np.clip(dj / 0.024, 0, 1)
        lomba = 0.030 * (1 - np.exp(-(dj / 0.075) ** 2)) * np.clip((r - 0.44) / 0.1, 0, 1) * np.clip((0.885 - r) / 0.05, 0, 1)
        return base(r) + lomba - 0.022 * (1 - np.sqrt(1 - (1 - ch) ** 2))
    p3 = lambda p, x: np.stack([x, p[:, 1], -p[:, 0]], 1)
    # o chanfro em volta da janela é polido (LIP); o resto é a pintura da roda (RIM)
    meio = kd.query(Q[T].mean(1))[0]
    X = p3(Q, x_face(Q))
    RG.soma("RIM", X, T[meio >= 0.0135], 45)
    RG.soma("LIP", X, T[meio < 0.0135], 45)
    for b in borda:                          # parede de dentro da janela
        n = len(b)
        x = x_face(b)
        an = [p3(b, x), p3(b, x - 0.03), p3(b, np.full(n, float(x.min()) - ESP))]
        for k in range(2):
            V = np.concatenate([an[k], an[k + 1]])
            RG.soma("RIM", V, [t for i in range(n) for t in ([i, n + i, n + (i + 1) % n], [i, n + (i + 1) % n, (i + 1) % n])], 40)
    for f in furos:                          # rebaixo e porca
        cy, cz = f.centroid.y, -f.centroid.x
        a = 2 * np.pi * np.arange(40) / 40
        anel = lambda r, x: np.stack([np.full(40, x), cy + r * np.cos(a), cz + r * np.sin(a)], 1)
        x0 = float(base(R_PARAF))
        for r0, xa, r1, xb, mt in ((0.0565, x0 - 0.002, 0.052, x0 - 0.075, "RIM"), (0.052, x0 - 0.075, 0.0, x0 - 0.075, "BARREL")):
            V = np.concatenate([anel(r0, xa), anel(r1, xb)])
            RG.soma(mt, V, [t for i in range(40) for t in ([i, 40 + (i + 1) % 40, 40 + i], [i, (i + 1) % 40, 40 + (i + 1) % 40])][::1], 40)
        prof = [(0.034, x0 - 0.075), (0.034, x0 - 0.028), (0.030, x0 - 0.020), (0.018, x0 - 0.018), (0.010, x0 - 0.012), (0.0, x0 - 0.011)]
        V = [(x, cy + r * np.cos(2 * np.pi * j / 6 + .2), cz + r * np.sin(2 * np.pi * j / 6 + .2)) for r, x in prof for j in range(6)]
        RG.soma("BOLT", V, [t for i in range(len(prof) - 1) for j in range(6) for t in ([i * 6 + j, i * 6 + (j + 1) % 6, (i + 1) * 6 + (j + 1) % 6], [i * 6 + j, (i + 1) * 6 + (j + 1) % 6, (i + 1) * 6 + j])], 25)
    # aba polida, tambor e miolo
    xf = float(base(fora_r))
    RG.torno("LIP", [(1.0, 0.455), (1.0, 0.487), (0.991, 0.500), (0.974, 0.500), (0.958, 0.488), (0.947, 0.462), (0.940, 0.425), (0.932, 0.392), (0.918, 0.372), (0.900, xf + 0.012), (0.888, xf + 0.010), (0.878, xf - 0.004)], 160, 32)
    RG.torno("BARREL", [(0.905, 0.300), (0.885, 0.10), (0.872, -0.05), (0.872, -0.30), (0.900, -0.42), (0.955, -0.45), (0.965, -0.485), (0.985, -0.5), (1.0, -0.49)], 96)
    RG.torno("BARREL", [(1.0, -0.49), (0.93, -0.40), (0.90, -0.28), (0.90, 0.10), (0.93, 0.28), (1.0, 0.455)], 96)
    x0 = float(base(dentro_r))
    cup = lambda r: x0 + 0.050 - 0.42 * np.asarray(r) ** 2
    RG.torno("LIP", [(0.264, x0 - 0.002), (0.262, x0 + 0.018), (0.254, x0 + 0.027), (0.242, x0 + 0.027), (0.235, x0 + 0.014)], 96)
    RG.torno("RIM", [(0.235, x0 + 0.014), (0.226, float(cup(0.226)))] + [(r, float(cup(r))) for r in np.linspace(0.215, 0.0, 14)], 96, 34)
    RG.emblema(cup, 0.82)
    RG.grava(sys.argv[1])


if __name__ == "__main__":
    main()
