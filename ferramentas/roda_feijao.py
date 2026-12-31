#!/usr/bin/env python3
"""RODA FEIJÃOZINHO (30/12): desenho que o dono gerou no Meshy, refeito limpo. O modelo de lá tem 354 mil triângulos, janela torta e a
parte de trás inventada; aqui ficaram só as medidas tiradas dele (altura da face em cada raio, contorno da janela e o caimento em
volta dela) e a roda é feita do zero com curva exata. Medidas com raio da roda = 1, altura no eixo da roda.
uso: python3 ferramentas/roda_feijao.py"""
import os
import sys

import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial import Delaunay
from shapely import contains_xy, distance, points
from shapely.affinity import rotate
from shapely.geometry import Point, Polygon
from shapely.ops import unary_union

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rodas_2912 import gravar  # noqa: E402
from rodas_3012 import RG, macia  # noqa: E402

N = 5
FACE = 0.976             # até onde vai a face (daí pra fora é só o friso da borda)
CUBO = 0.602             # beirada do disco do meio
QUINA = 0.007            # raio da borda da janela
CAI, LARGO = 0.050, 0.052   # quanto a beira da janela afunda (do lado inclinado e por fora) e em que largura
FUNDO, GROSSO = 0.15, 0.125  # parede da janela; chapa de trás
LARG = 1.14              # raio da roda / largura dela
XB = 0.462               # onde a face encosta na aba (largura de -0,5 a 0,5)
MIOLO = 0.312            # raio da calotinha lisa que esconde os parafusos
# altura da pá em cada raio e o lado inclinado da janela (raio, graus), medidos no modelo dele
PA = PchipInterpolator([.60, .65, .70, .75, .80, .85, .90, .948, .976], [.446, .444, .437, .427, .417, .406, .395, .380, .373])
BORDA = PchipInterpolator([.80, .86, .90, .93, .955, .976], [.374, .376, .380, .380, .377, .373])      # a faixa por fora das janelas
LADO = CubicSpline([.60, .65, .70, .75, .80, .87], [52.6, 51.7, 50.0, 47.8, 45.2, 40.8])


def janela():
    a = lambda r, g: np.c_[r * np.cos(np.radians(g)), r * np.sin(np.radians(g))]
    ri, re = .606, .866
    r = np.linspace(ri, re, 60)
    p = np.concatenate([a(np.full(60, ri), np.linspace(18, LADO(ri), 60)), a(r, LADO(r)), a(np.full(60, re), np.linspace(LADO(re), 18, 60)), a(r[::-1], np.full(60, 18.0))])
    p = Polygon(p).buffer(0)
    canto = Point(a(np.array([re]), np.array([float(LADO(re))]))[0]).buffer(.12)          # o canto de fora do lado inclinado é bem redondo
    q = p.buffer(-.075, quad_segs=48).buffer(.075, quad_segs=48)
    p = unary_union([p.difference(canto), q.intersection(canto), q]).buffer(0)
    p = p.buffer(-.018, quad_segs=24).buffer(.018, quad_segs=24)
    return p.buffer(.02, quad_segs=24).buffer(-.02, quad_segs=24)


DEGRAU = 0.007


def fim_da_pa(h):
    return .945 - .073 * np.clip((h - 40) / 32, 0, 1) ** .8


def altura(P, jan):
    r = np.hypot(P[:, 0], P[:, 1])
    z = np.where(r < .397, .461, .453)                                        # disco do meio, com um degrau
    k = (r > .388) & (r < .400)
    z = np.where(k, .461 - .008 * (.5 - .5 * np.cos(np.pi * np.clip((r - .388) / .012, 0, 1))), z)
    # calotinha: lisa, um tiquinho abaulada e mais alta que o disco, com o friso em volta; é ela que esconde os parafusos
    b = np.clip((r - (MIOLO - .014)) / .014, 0, 1)
    z = np.where(r <= MIOLO, .474 - .006 * (r / MIOLO) ** 2 - (1 - np.sqrt(1 - b ** 2)) * .014, z)
    k = (r > MIOLO) & (r < MIOLO + .016)
    z = np.where(k, .425 + (.461 - .425) * np.clip((r - MIOLO - .009) / .005, 0, 1) ** .5, z)
    d = distance(jan, points(P))
    fundo = CAI * np.clip(1 - d / LARGO, 0, 1) ** 2
    # h = graus a partir do lado reto da janela, andando por cima dela até a próxima. A pá acaba em quina seca no lado reto e
    # desce num degrau pra faixa de fora; o degrau some aos poucos indo pro lado inclinado, igual ao modelo dele
    h = np.mod(np.degrees(np.arctan2(P[:, 1], P[:, 0])) - 19, 72) + 1
    macio = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))
    pa = PA(np.clip(r, .60, FACE)) - fundo * macio((r - .66) / .14) * (h < 50)
    fora = BORDA(np.clip(r, .80, FACE)) - fundo
    m = (1 - macio((r - fim_da_pa(h)) / DEGRAU)) * macio((h - 14) / 16)
    pa = np.where(r > .80, fora * (1 - m) + pa * m, pa)
    b = np.clip((r - (CUBO - .012)) / .012, 0, 1)                              # beirada redonda do disco
    z = np.where(r >= CUBO, pa, z - (1 - np.sqrt(1 - b ** 2)) * (.453 - .4455))
    q = d.clip(0, QUINA)
    return z - (QUINA - np.sqrt(np.maximum(QUINA ** 2 - (QUINA - q) ** 2, 0)))


def malha(js, frente):
    pts, borda = [], []
    tudo = unary_union(js)
    voltas = [0, .10, .30, .60, 1.0, 1.7, 2.6, 3.6, 4.7, 6.0, 7.4] if frente else [0]
    for v in voltas:
        for j in js:
            q = j.buffer(v * QUINA, quad_segs=48) if v else j
            n = int(j.exterior.length / (.0075 if v < 1.1 else .011)) if frente else 60
            c = np.array([q.exterior.interpolate(i / n, normalized=True).coords[0] for i in range(n)])
            if v == 0:
                borda.append(c)
            elif v > 1.1:
                c = c[np.hypot(c[:, 0], c[:, 1]) > CUBO + .004]
                h = np.mod(np.degrees(np.arctan2(c[:, 1], c[:, 0])) - 18, 72)
                c = c[(h < 42) | (np.abs(np.hypot(c[:, 0], c[:, 1]) - fim_da_pa(h) - .003) > .009)]
            r = np.hypot(c[:, 0], c[:, 1])
            pts.append(c[r < FACE - .014])
    if frente:                                                               # linhas do degrau da pá
        for k in range(N):
            for o in (-.0015, 0, .0018, .0035, .0052, .007, .0085):
                h = np.linspace(42, 71.8, 70)
                rr, t = fim_da_pa(h) + o, np.radians(h + 18 + 72 * k)
                c = np.c_[rr * np.cos(t), rr * np.sin(t)]
                pts.append(c[~contains_xy(tudo.buffer(QUINA * 1.02), c)])
    perto, longe = tudo.buffer(QUINA * 1.35), tudo.buffer(QUINA * 8)
    if frente:
        firmes = [.03, .07, .12, .17, .22, .26, .285, .298, .302, .306, .309, .311, MIOLO, MIOLO + .0015, MIOLO + .009, MIOLO + .0105, MIOLO + .014, MIOLO + .0165, .345, .388, .391, .394, .397, .400, .44, .49, .54, .575, .590, .594, .598, .6005, CUBO, .6035]
        fora = [FACE]
        meio = list(np.arange(.622, FACE - .02, .019))
    else:
        firmes, fora, meio = [MIOLO - .05, .45, .59], [.93], [.75, .90]
    for r in firmes + meio + fora:
        n = 240 if frente else 60
        t = np.arange(n) / n * 2 * np.pi
        c = np.c_[r * np.cos(t), r * np.sin(t)]
        c = c[~contains_xy(longe if frente and r in meio else perto, c)]
        h = np.mod(np.degrees(np.arctan2(c[:, 1], c[:, 0])) - 18, 72)
        pts.append(c[~((h > 42) & (np.abs(r - fim_da_pa(h) - .003) < .010))] if frente and r in meio else c)
    A = np.concatenate(pts + ([np.zeros((1, 2))] if frente else []))
    A = A[np.sort(np.unique(np.round(A, 5), axis=0, return_index=True)[1])]
    T = Delaunay(A).simplices
    c = A[T].mean(1)
    T = T[(np.hypot(c[:, 0], c[:, 1]) > (0 if frente else MIOLO - .05)) & ~contains_xy(tudo, c)]
    u, v = A[T[:, 1]] - A[T[:, 0]], A[T[:, 2]] - A[T[:, 0]]
    ar = u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]
    T, ar = T[np.abs(ar) > 1e-9], ar[np.abs(ar) > 1e-9]
    T[ar < 0] = T[ar < 0][:, ::-1]
    return A, T, borda


def main():
    jan = janela()
    js = [rotate(jan, 360 * k / N, origin=(0, 0)) for k in range(N)]
    tudo = unary_union(js)
    zb = float(altura(np.array([[FACE * np.cos(1.4), FACE * np.sin(1.4)]]), tudo)[0])
    pra_roda = lambda P: np.stack([(P[..., 2] - zb) * LARG + XB, P[..., 0], P[..., 1]], -1)
    V, Ns, C = [], [], []

    def poe(P, T, cl, quina):
        P = pra_roda(P)
        V.append(P[T]), Ns.append(macia(P, T, quina)), C.append(np.full(len(T), cl, object))

    A, T, borda = malha(js, True)
    poe(np.c_[A, altura(A, tudo)], T, "RIM", 50)
    A, T, _ = malha(js, False)
    poe(np.c_[A, altura(A, tudo) - GROSSO], T[:, ::-1], "BARREL", 50)
    for c in borda:                                                          # parede da janela, abrindo um tiquinho pra dentro
        n = len(c)
        h = altura(c, tudo)
        m = c.mean(0)
        g = c + (c - m) / np.linalg.norm(c - m, axis=1, keepdims=True) * .006
        W = np.concatenate([np.c_[c, h], np.c_[g, np.full(n, .385 - FUNDO)]])
        i = np.arange(n)
        j = (i + 1) % n
        F = np.concatenate([np.c_[i, j, j + n], np.c_[i, j + n, i + n]])
        t = W[F]
        nn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        if (nn[:, :2] * (m - t.mean(1)[:, :2])).sum(1).mean() < 0:
            F = F[:, ::-1]
        poe(W, F, "RIM", 50)
    for m in RG.MALHAS.values():
        m[0].clear(), m[1].clear()
    RG.torno("LIP", [(1.0, .400), (1.0, .468), (.997, .477), (.990, .481), (.983, .478), (.979, .470), (.976, .458)], 128, 34)
    RG.torno("BARREL", [(.952, .420), (.940, .200), (.915, .050), (.905, -.250), (.935, -.440), (.952, -.500), (1.0, -.500), (1.0, -.440)], 128, 34)
    for k, m in RG.MALHAS.items():
        if m[0]:
            v = np.concatenate(m[0]).reshape(-1, 3, 3)
            V.append(v), Ns.append(np.concatenate(m[1]).reshape(-1, 3, 3)), C.append(np.full(len(v), k, object))
    V, Ns, C = np.concatenate(V), np.concatenate(Ns), np.concatenate(C)
    fn = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])
    troca = (fn * Ns.mean(1)).sum(1) < 0
    V[troca], Ns[troca] = V[troca][:, ::-1], Ns[troca][:, ::-1]
    gravar("feijao", V, Ns, C)


if __name__ == "__main__":
    main()
