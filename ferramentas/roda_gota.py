#!/usr/bin/env python3
"""RODA GOTA (29/12) — roda original da Drops, desenhada aqui (não é cópia de roda nenhuma): prato abaulado dos anos 80
com 9 janelas em forma de gota levemente inclinadas, borda da gota polida, aba funda em degraus com rebites e, no miolo,
a gota e o nome DROPS em relevo.
Formato das rodas do jogo: eixo X, face de fora em +X, largura 1, raio 1, materiais RIM/LIP/BARREL/BOLT.
uso: roda_gota.py saida.glb"""
import json
import os
import struct
import sys

import mapbox_earcut as earcut
import numpy as np
from matplotlib.font_manager import FontProperties
from matplotlib.textpath import TextPath
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

N = 9                       # janelas
MALHAS = {k: ([], []) for k in ("RIM", "LIP", "BARREL", "BOLT")}      # material -> (posições, normais), 3 por triângulo


def soma(mat, V, T, quina=38.0):
    """triângulos com normal macia, menos nas quinas mais vivas que 'quina' graus"""
    V, T = np.asarray(V, float), np.asarray(T, np.int64)
    F = V[T]
    fn = np.cross(F[:, 1] - F[:, 0], F[:, 2] - F[:, 0])
    ok = np.linalg.norm(fn, axis=1) > 1e-12
    T, F, fn = T[ok], F[ok], fn[ok]
    u = fn / np.linalg.norm(fn, axis=1, keepdims=True)
    _, vi = np.unique(np.round(V[T.ravel()], 5), axis=0, return_inverse=True)
    vi = vi.ravel()
    viz = [[] for _ in range(vi.max() + 1)]
    for k, v in enumerate(vi):
        viz[v].append(k // 3)
    lim = np.cos(np.radians(quina))
    n = np.zeros((len(vi), 3))
    for k, v in enumerate(vi):
        f = np.array(viz[v])
        f = f[u[f] @ u[k // 3] > lim]
        n[k] = fn[f].sum(0)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    MALHAS[mat][0].append(F.reshape(-1, 3))
    MALHAS[mat][1].append(n)


def torno(mat, perfil, lados=144, quina=30.0):
    """gira o perfil [(raio, x)...] em volta do eixo; a face fica do lado esquerdo do caminho (de fora pra dentro = pra frente)"""
    a = np.arange(lados) * 2 * np.pi / lados
    P = np.array([[(x, r * np.cos(t), r * np.sin(t)) for t in a] for r, x in perfil])
    V = P.reshape(-1, 3)
    T = []
    for i in range(len(perfil) - 1):
        for j in range(lados):
            p, q = i * lados + j, i * lados + (j + 1) % lados
            T += [[p, q, q + lados], [p, q + lados, p + lados]]
    soma(mat, V, np.array(T), quina)


def prato(r):
    """altura do prato: baixo no miolo, sobe e cai macio até a aba (abaulado)"""
    pr = [0.25, 0.30, 0.36, 0.45, 0.55, 0.65, 0.74, 0.80, 0.84]
    px = [0.300, 0.318, 0.336, 0.350, 0.350, 0.332, 0.296, 0.258, 0.226]
    from scipy.interpolate import CubicSpline
    return CubicSpline(pr, px)(r)


def torce(y, z):
    """inclina a gota: gira um tanto conforme se afasta do miolo"""
    r = np.hypot(y, z)
    t = np.arctan2(z, y) + 0.42 * (r - 0.60)
    return r * np.cos(t), r * np.sin(t)


def janela(rc=0.690, rho=0.118, rt=0.395, pt=0.013):
    return unary_union([Point(rc, 0).buffer(rho, 64), Point(rt, 0).buffer(pt, 32)]).convex_hull


def relevo(poli, alto, mat, cupula, mapa=None):
    """desenho em relevo em cima da tampa abaulada"""
    for pol in getattr(poli, "geoms", [poli]):
        aneis = [np.array(pol.exterior.coords)[:-1]] + [np.array(h.coords)[:-1] for h in pol.interiors]
        aneis[0] = aneis[0] if pol.exterior.is_ccw else aneis[0][::-1]
        for i in range(1, len(aneis)):
            aneis[i] = aneis[i][::-1] if pol.interiors[i - 1].is_ccw else aneis[i]
        Q = np.concatenate(aneis)
        T = earcut.triangulate_float64(Q, np.cumsum([len(x) for x in aneis]).astype(np.uint32)).reshape(-1, 3).astype(np.int64)
        d = Q[T]
        ar = (d[:, 1, 0] - d[:, 0, 0]) * (d[:, 2, 1] - d[:, 0, 1]) - (d[:, 1, 1] - d[:, 0, 1]) * (d[:, 2, 0] - d[:, 0, 0])
        T[ar < 0] = T[ar < 0][:, ::-1]
        # (u, v) de quem olha de frente -> (y, z): u pra direita = -z, v pra cima = y
        p3 = mapa or (lambda P, h: np.stack([cupula(np.hypot(P[:, 0], P[:, 1])) + h, P[:, 1], -P[:, 0]], 1))
        soma(mat, p3(Q, alto), T, 25)
        for x in aneis:
            n = len(x)
            V = np.concatenate([p3(x, -0.004), p3(x, alto)])
            soma(mat, V, [t for j in range(n) for t in ([j, (j + 1) % n, n + (j + 1) % n], [j, n + (j + 1) % n, n + j])], 40)


def texto(s, larg, y):
    tp = TextPath((0, 0), s, size=1, prop=FontProperties(family="DejaVu Sans", weight="bold", style="oblique"))
    pol = None
    for a in tp.to_polygons(closed_only=True):
        if len(a) < 4:
            continue
        q = Polygon(a).buffer(0)
        pol = q if pol is None else pol.symmetric_difference(q)
    x0, y0, x1, y1 = pol.bounds
    k = larg / (x1 - x0)
    from shapely.affinity import affine_transform
    return affine_transform(pol, [k, 0, 0, k, -k * (x0 + x1) / 2, y - k * (y0 + y1) / 2]).simplify(0.0004)


def emblema(cupula, k=1.0, nome="DROPS"):
    """a gota e o nome DROPS em relevo, no tamanho k"""
    from shapely.affinity import scale
    e = lambda q: scale(q, k, k, origin=(0, 0))
    gota = unary_union([Point(0, 0.055).buffer(0.052, 40), Point(0, 0.176).buffer(0.003, 12)]).convex_hull
    brilho = unary_union([Point(-0.020, 0.048).buffer(0.010, 16), Point(-0.012, 0.026).buffer(0.007, 16)]).convex_hull
    relevo(e(gota.difference(brilho)), 0.011 * k, "LIP", cupula)
    relevo(e(texto(nome, 0.300, -0.062)), 0.011 * k, "LIP", cupula)
    relevo(e(Polygon([(-0.105, -0.128), (0.098, -0.128), (0.105, -0.117), (-0.098, -0.117)])), 0.009 * k, "LIP", cupula)


def main():
    R0, R1 = 0.300, 0.820
    G = janela()
    g_dentro, g_fora = G.buffer(-0.004), G.buffer(0.012)
    c = np.array([0.64, 0.0])
    m = 112                      # pontos em volta da gota
    bordo = g_fora.exterior
    pts = np.array([bordo.interpolate(i / m, normalized=True).coords[0] for i in range(m)])
    if Polygon(pts).exterior.is_ccw is False:
        pts = pts[::-1]
    dirs = pts - c
    dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
    meio = np.pi / N
    setor = Polygon([(R0 * np.cos(t), R0 * np.sin(t)) for t in np.linspace(meio, -meio, 60)] + [(R1 * np.cos(t), R1 * np.sin(t)) for t in np.linspace(-meio, meio, 90)])
    fim = []
    for d in dirs:
        x = LineString([c, c + d * 2]).intersection(setor.exterior)
        q = [np.array(p.coords[0]) for p in getattr(x, "geoms", [x])]
        fim.append(min(q, key=lambda p: np.linalg.norm(p - c)))
    fim = np.array(fim)
    # os cantos do setor entram certinhos (senão a borda do prato fica serrilhada)
    for t in (meio, -meio):
        for R in (R0, R1):
            q = np.array([R * np.cos(t), R * np.sin(t)])
            fim[np.linalg.norm(fim - q, axis=1).argmin()] = q


    def anel(poli):
        out = []
        for d in dirs:
            x = LineString([c, c + d]).intersection(poli.exterior)
            out.append(np.array(getattr(x, "geoms", [x])[0].coords[0]))
        return np.array(out)


    p_in = anel(g_dentro)
    esp = 0.105                  # grossura do prato
    K = 9
    for k in range(N):
        a = 2 * np.pi * k / N
        rot = np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]])

        def no3(P, dx=0.0, base=None):
            y, z = torce(P[:, 0], P[:, 1])
            h = prato(np.clip(np.hypot(y, z), R0, R1)) + dx
            q = np.stack([y, z], 1) @ rot.T
            return np.stack([h, q[:, 0], q[:, 1]], 1)
        # face do prato: anéis da gota até a beira do setor, subindo um tiquinho perto da gota (nervura)
        aneis = []
        for i in range(K + 1):
            s = (i / K) ** 1.25
            P = pts * (1 - s) + fim * s
            aneis.append(no3(P, 0.010 * np.exp(-(s / 0.16) ** 2)))
        tras = [no3(pts, -esp), no3(fim, -esp)]

        def costura(A, B):
            n = len(A)
            V = np.concatenate([A, B])
            return V, np.array([t for j in range(n) for t in ([j, n + j, n + (j + 1) % n], [j, n + (j + 1) % n, (j + 1) % n])])
        V = np.concatenate(aneis)
        T = np.concatenate([np.array([t for j in range(m) for t in ([i * m + j, (i + 1) * m + j, (i + 1) * m + (j + 1) % m], [i * m + j, (i + 1) * m + (j + 1) % m, i * m + (j + 1) % m])]) for i in range(K)])
        soma("RIM", V, T, 40)
        # filete polido em volta da gota (chanfro) e a parede de dentro da janela
        ch = no3(p_in, -0.014)
        V, T = costura(ch, aneis[0])
        soma("LIP", V, T, 30)
        V, T = costura(no3(p_in, -esp), ch)
        soma("RIM", V, T, 40)
        V, T = costura(tras[1], tras[0])
        soma("RIM", V, T, 40)

    # aba polida em degraus
    torno("LIP", [(1.0, 0.455), (1.0, 0.485), (0.990, 0.499), (0.972, 0.500), (0.955, 0.486), (0.944, 0.455), (0.936, 0.400), (0.930, 0.330), (0.922, 0.292),
                  (0.905, 0.276), (0.868, 0.270), (0.858, 0.262), (0.854, 0.236), (0.846, 0.224), (0.834, 0.222), (0.822, 0.232), (0.812, 0.2475), (0.800, 0.250)])
    # tambor
    torno("BARREL", [(0.905, 0.270), (0.885, 0.10), (0.872, -0.05), (0.872, -0.30), (0.900, -0.42), (0.955, -0.45), (0.965, -0.485), (0.985, -0.5), (1.0, -0.49)], 96)
    torno("BARREL", [(1.0, -0.49), (0.93, -0.40), (0.90, -0.28), (0.90, 0.10), (0.93, 0.28), (1.0, 0.455)], 96)
    # rebites na aba: cabeça redonda com sextavado, 3 por janela
    for k in range(3 * N):
        a = 2 * np.pi * (k + 0.5) / (3 * N)
        cy, cz = 0.887 * np.cos(a), 0.887 * np.sin(a)
        prof = [(0.0155, 0.270), (0.0155, 0.280), (0.0125, 0.283), (0.0115, 0.283), (0.0105, 0.291), (0.006, 0.296), (0.0, 0.297)]
        L = 12
        V = [(x, cy + r * np.cos(2 * np.pi * j / L), cz + r * np.sin(2 * np.pi * j / L)) for r, x in prof for j in range(L)]
        T = [t for i in range(len(prof) - 1) for j in range(L) for t in ([i * L + j, i * L + (j + 1) % L, (i + 1) * L + (j + 1) % L], [i * L + j, (i + 1) * L + (j + 1) % L, (i + 1) * L + j])]
        soma("BOLT", V, T, 32)
    # miolo: anel polido, vale e a tampa abaulada
    torno("LIP", [(0.315, 0.312), (0.312, 0.345), (0.304, 0.358), (0.292, 0.361), (0.282, 0.352), (0.277, 0.325)], 96)
    def cupula(r):
        return 0.3925 - 0.62 * r * r
    torno("RIM", [(0.277, 0.325), (0.262, 0.325), (0.258, 0.342)] + [(r, float(cupula(r))) for r in np.linspace(0.250, 0.0, 14)], 96, 34)


    emblema(cupula)

    grava(sys.argv[1])


def grava(saida):
    # grava o .glb
    bufs, j = b"", {"asset": {"version": "2.0", "generator": os.path.basename(sys.argv[0]), "copyright": "Drops Garage - roda original"}, "scene": 0, "scenes": [{"nodes": [0]}],
                    "nodes": [{"name": "roda", "mesh": 0}], "meshes": [{"name": "roda", "primitives": []}], "accessors": [], "bufferViews": [], "materials": []}
    COR = {"RIM": ([0.62, 0.63, 0.65, 1], 0.6, 0.32), "LIP": ([0.86, 0.87, 0.89, 1], 1.0, 0.08), "BARREL": ([0.45, 0.46, 0.48, 1], 0.7, 0.4), "BOLT": ([0.8, 0.8, 0.82, 1], 1.0, 0.2)}
    tot = 0
    for mat, (Vs, Ns) in MALHAS.items():
        V, Nn = np.concatenate(Vs).astype(np.float32), np.concatenate(Ns).astype(np.float32)
        chave = np.round(np.concatenate([V, Nn * 0.02], 1), 5)
        _, pri, inv = np.unique(chave, axis=0, return_index=True, return_inverse=True)
        V, Nn, I = V[pri], Nn[pri], inv.ravel().astype(np.uint32)
        ac = []
        for arr, tp, alvo in ((V, "VEC3", 34962), (Nn, "VEC3", 34962), (I, "SCALAR", 34963)):
            j["bufferViews"].append({"buffer": 0, "byteOffset": len(bufs), "byteLength": arr.nbytes, "target": alvo})
            x = {"bufferView": len(j["bufferViews"]) - 1, "componentType": 5125 if alvo == 34963 else 5126, "count": len(arr), "type": tp}
            if arr is V:
                x["min"], x["max"] = V.min(0).tolist(), V.max(0).tolist()
            j["accessors"].append(x)
            ac.append(len(j["accessors"]) - 1)
            bufs += arr.tobytes()
        co, me, ro = COR[mat]
        j["materials"].append({"name": mat, "pbrMetallicRoughness": {"baseColorFactor": co, "metallicFactor": me, "roughnessFactor": ro}})
        j["meshes"][0]["primitives"].append({"attributes": {"POSITION": ac[0], "NORMAL": ac[1]}, "indices": ac[2], "material": len(j["materials"]) - 1})
        print(mat, len(I) // 3, "triângulos", V.min(0).round(2), V.max(0).round(2))
        tot += len(I) // 3
    j["buffers"] = [{"byteLength": len(bufs)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(saida, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(js) + 8 + len(bufs)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(bufs), b"BIN\0") + bufs)
    print("total", tot)


if __name__ == "__main__":
    main()
