"""G4 4 PORTAS — monta a versão de 4 portas a partir do G4 de 2 portas (modelos/carros/golg4.glb).

Uso:  python3 ferramentas/g4_4portas.py [saida.glb]

A carroceria, a frente, a traseira e a cabine são as mesmas. O que muda, medido numa foto de lado do carro de verdade:
  - a coluna do meio vem 14 cm pra frente: a porta da frente encurta (maçaneta, vidro e forro vão junto)
  - a lateral traseira vira porta: o recorte segue o batente que já existia escondido por baixo da chapa
  - o vidro lateral grande vira vidro da porta (com a divisória) + vidrinho fixo na coluna de trás
  - a porta tem chapa por dentro, borda, forro, moldura do vidro e maçaneta próprios, e abre (PRL__/PRR__)
Tudo é feito dos dois lados separado (o carro não é um espelho perfeito).
"""
import os
import sys

import mapbox_earcut as earcut
import numpy as np
from scipy.interpolate import RegularGridInterpolator
from scipy.ndimage import distance_transform_edt, gaussian_filter1d
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from shapely import prepared
from shapely.geometry import LineString, Polygon, box

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carros_novos_2912 import compactar, ind, material, nova_malha  # noqa: E402
from glb_io import GLB  # noqa: E402
from separar_portas import add_acc  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

# ------------------------------------------------------------------ medidas (z = pra frente, y = altura, em metros)
Z_DE = np.array([-3.0, -0.80, -0.42, -0.08, 0.30, 3.0])        # antes
Z_PRA = np.array([-3.0, -0.80, -0.279, 0.061, 0.30, 3.0])      # depois (a coluna do meio anda +14 cm)
BATENTE = [(-.345, .282), (-.421, .285), (-.58, .296), (-.811, .304), (-.858, .306), (-.863, .322), (-.889, .431), (-.912, .497), (-.953, .552),
           (-.966, .566), (-1.001, .599), (-1.022, .618), (-1.038, .627), (-1.108, .672), (-1.144, .685), (-1.169, .731), (-1.174, .779),
           (-1.174, .832), (-1.172, .855), (-1.171, .882), (-1.167, .907), (-1.158, .932)]
BATENTE_DENTRO = [(-.384, .354), (-.407, .335), (-.438, .323), (-.579, .334), (-.606, .34), (-.643, .351), (-.711, .384), (-.799, .458),
                  (-.848, .521), (-.88, .572), (-.909, .616), (-.924, .641), (-.962, .682), (-1.009, .737), (-1.034, .764), (-1.052, .784),
                  (-1.074, .809), (-1.084, .834), (-1.092, .855), (-1.094, .881), (-1.094, .93)]
COLUNA_C = [(-1.135, .975), (-1.10, 1.04), (-1.045, 1.14), (-.985, 1.245), (-.945, 1.315), (-.925, 1.345)]   # recorte da porta acima da cintura
FRESTA = 0.0035
VIDRO_Y0 = 0.885


def f(z):
    return np.interp(z, Z_DE, Z_PRA)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ geometria 2D/3D
def raio(T, q, maior=True):
    """x da superfície (a mais de fora) em cada ponto (z, y) de q; NaN fora dela. T: triângulos (n,3,3)"""
    A = T[:, :, [2, 1]]
    v0, v1 = A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]
    den = v0[:, 0] * v1[:, 1] - v0[:, 1] * v1[:, 0]
    ok = np.abs(den) > 1e-12
    A, v0, v1, den, X = A[ok], v0[ok], v1[ok], den[ok], T[ok][:, :, 0]
    out = np.full(len(q), np.nan)
    qual = np.full(len(q), -1)
    idx = np.nonzero(ok)[0]
    for i, p in enumerate(q):
        d = p - A[:, 0]
        u = (d[:, 0] * v1[:, 1] - d[:, 1] * v1[:, 0]) / den
        v = (v0[:, 0] * d[:, 1] - v0[:, 1] * d[:, 0]) / den
        k = (u >= -1e-4) & (v >= -1e-4) & (u + v <= 1 + 1e-4)
        if k.any():
            x = X[k, 0] + u[k] * (X[k, 1] - X[k, 0]) + v[k] * (X[k, 2] - X[k, 0])
            j = np.argmax(x) if maior else np.argmin(x)
            out[i] = x[j]
            qual[i] = idx[np.nonzero(k)[0][j]]
    return out, qual


def sup_n(T, N, q):
    """x e normal (interpolada) da superfície em cada ponto (z, y)"""
    x, k = raio(T, q)
    ok = np.nonzero(~np.isnan(x))[0]
    n = np.zeros((len(q), 3))
    for i in ok:
        a = T[k[i]][:, [2, 1]]
        B = np.linalg.solve(np.vstack([a.T, np.ones(3)]), np.r_[q[i], 1])
        n[i] = B @ N[k[i]]
    if len(ok) < len(q):                    # fora da superfície: vale o ponto mais perto
        for i in np.nonzero(np.isnan(x))[0]:
            j = ok[np.argmin(((q[ok] - q[i]) ** 2).sum(1))]
            x[i], n[i] = x[j], n[j]
    return x, n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def recortar(T, N, poli, dentro=True):
    """corta os triângulos pelo polígono no plano (z, y); devolve (T, N) da parte de dentro ou de fora"""
    pp = prepared.prep(poli)
    oT, oN = [], []
    for t, n in zip(T, N):
        a = t[:, [2, 1]]
        tri = Polygon(a)
        if tri.area < 1e-10:            # de perfil: decide pelo meio
            if pp.contains(LineString([a.mean(0) - 1e-6, a.mean(0) + 1e-6])) == dentro:
                oT.append(t), oN.append(n)
            continue
        if not tri.is_valid:
            continue
        if pp.contains(tri):
            if dentro:
                oT.append(t), oN.append(n)
            continue
        if not pp.intersects(tri):
            if not dentro:
                oT.append(t), oN.append(n)
            continue
        r = tri.intersection(poli) if dentro else tri.difference(poli)
        M = np.linalg.inv(np.vstack([a.T, np.ones(3)]))
        s0 = np.sign(np.cross(np.r_[a[1] - a[0], 0], np.r_[a[2] - a[0], 0])[2])
        for g in getattr(r, "geoms", [r]):
            if g.geom_type != "Polygon" or g.area < 1e-9:
                continue
            aneis = [np.array(g.exterior.coords)[:-1]] + [np.array(h.coords)[:-1] for h in g.interiors]
            V = np.concatenate(aneis)
            K = np.asarray(earcut.triangulate_float64(V, np.cumsum([len(x) for x in aneis]).astype(np.uint32))).reshape(-1, 3)
            B = (M @ np.vstack([V.T, np.ones(len(V))])).T
            P3, N3 = B @ t, B @ n
            N3 /= np.linalg.norm(N3, axis=1, keepdims=True) + 1e-12
            for k in K:
                b = V[k]
                s = np.cross(np.r_[b[1] - b[0], 0], np.r_[b[2] - b[0], 0])[2]
                if abs(s) < 1e-11:
                    continue
                k = k if np.sign(s) == s0 else k[::-1]
                oT.append(P3[k]), oN.append(N3[k])
    return np.array(oT).reshape(-1, 3, 3), np.array(oN).reshape(-1, 3, 3)


def nface(T):
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-15)


def virar(T, N):
    return T[:, ::-1], -N[:, ::-1]


def malha_grade(G, fora):
    """grade (i,j,3) de pontos -> triângulos lisos com a normal pro lado de `fora`"""
    a, b, c, d = G[:-1, :-1], G[1:, :-1], G[1:, 1:], G[:-1, 1:]
    T = np.concatenate([np.stack([a, b, c], 2).reshape(-1, 3, 3), np.stack([a, c, d], 2).reshape(-1, 3, 3)])
    du, dv = np.gradient(G, axis=0), np.gradient(G, axis=1)
    n = np.cross(du, dv)
    n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-15
    na, nb, nc, nd = n[:-1, :-1], n[1:, :-1], n[1:, 1:], n[:-1, 1:]
    N = np.concatenate([np.stack([na, nb, nc], 2).reshape(-1, 3, 3), np.stack([na, nc, nd], 2).reshape(-1, 3, 3)])
    fn = nface(T)
    area = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1)
    T, N, fn = T[area > 1e-10], N[area > 1e-10], fn[area > 1e-10]
    m = (N.mean(1) * fora).sum(1) < 0
    if m.mean() > .5:
        N = -N
    e = (fn * N.mean(1)).sum(1) < 0
    T[e], N[e] = T[e][:, ::-1], N[e][:, ::-1]
    return T, N


def saia(L, prof, alvo):
    """parede que desce da linha L (k,3) por prof (k,3); normal apontando na direção alvo (k,3)"""
    a, b = L[:-1], L[1:]
    a2, b2 = (L + prof)[:-1], (L + prof)[1:]
    T = np.concatenate([np.stack([a, b, b2], 1), np.stack([a, b2, a2], 1)])
    n = nface(T)
    al = np.concatenate([(alvo[:-1] + alvo[1:])] * 2)
    e = (n * al).sum(1) < 0
    T[e] = T[e][:, ::-1]
    n = nface(T)
    ok = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) > 1e-10
    return T[ok], np.repeat(n[ok][:, None], 3, 1)


def comps(P, I):
    key = np.unique(np.round(P * 2000).astype(int), axis=0, return_inverse=True)[1].ravel()
    K = key[I]
    n = key.max() + 1
    A = coo_matrix((np.ones(len(K) * 2), (np.r_[K[:, 0], K[:, 1]], np.r_[K[:, 1], K[:, 2]])), (n, n))
    return connected_components(A, False)[1][K[:, 0]]


def densa(pts, passo=0.012):
    pts = np.asarray(pts, float)
    out = [pts[0]]
    for a, b in zip(pts[:-1], pts[1:]):
        n = max(1, int(np.ceil(np.linalg.norm(b - a) / passo)))
        out += [a + (b - a) * i / n for i in range(1, n + 1)]
    return np.array(out)


# ------------------------------------------------------------------ carro
class Peca:
    """uma primitiva do modelo virada em triângulos soltos no espaço do carro"""

    def __init__(self, g, p):
        self.p = p
        self.nome = p["nome"]
        self.mat = p["mat"]
        self.mn = g.j["materials"][p["mat"]]["name"]
        self.I = p["idx"].reshape(-1, 3)
        N = g.accessor(p["prim"]["attributes"]["NORMAL"]).astype(float)
        R = np.linalg.inv(p["W"][:3, :3]).T
        N = N @ R.T
        N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
        self.uv = "TEXCOORD_0" in p["prim"]["attributes"]
        self.T = p["pw"][self.I].copy()
        self.N = N[self.I].copy()
        self.c = comps(p["pw"], self.I)
        self.mudou = False

    def gravar(self, g):
        W = self.p["W"]
        V = (self.T.reshape(-1, 3) - W[:3, 3]) @ np.linalg.inv(W[:3, :3]).T
        N = self.N.reshape(-1, 3) @ W[:3, :3]
        N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
        if not len(V):
            V, N = np.zeros((3, 3)), np.tile([0, 1.0, 0], (3, 1))
        self.p["prim"]["attributes"] = {"POSITION": add_acc(g, V.astype(np.float32), "VEC3"), "NORMAL": add_acc(g, N.astype(np.float32), "VEC3")}
        self.p["prim"]["indices"] = ind(g, np.arange(len(V)).reshape(-1, 3))


def main():
    saida = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, "modelos", "carros", "golg4p4.glb")
    g = GLB(os.path.join(RAIZ, "modelos", "carros", "golg4.glb"))
    pecas = [Peca(g, p) for p in g.primitivas()]
    acha = lambda s: next(q for q in pecas if s in q.nome)
    lata, vidro = acha("carroceria.001_primary"), acha("interior_glass_0")
    plast, forro_t, espelho, cinto, estof, friso = (acha(s) for s in ("interior.002_interior.1", "interior.005_interior.4", "interior.004_interior.3",
                                                                       "interior.006_interior.7", "interior.011_interior.11", "carroceria.002_interior.1"))
    borracha = material(g, "INTERIOR__borracha", (0.018, 0.018, 0.02), 0, 0.65)
    forro_porta = material(g, "INTERIOR__plastico_porta", (0.05, 0.05, 0.053), 0, 0.8)
    pintura = lata.mat

    # ---------------- 1) empurra a coluna do meio
    def caixa(q, k, lado):
        v = q.T[k].reshape(-1, 3) * [lado, 1, 1]
        return v.min(0), v.max(0)

    def pele(lado):
        """lateral de fora inteira (porta + lataria + vidro), pra saber o x em cada (z, y)"""
        L = []
        for q in pecas:
            if q.mn.split("__")[0] in ("PAINT", "GLASS") and ("/PF" in q.nome or q in (lata, vidro)):
                t = q.T * [lado, 1, 1]
                k = (t[:, :, 0].min(1) > .3) & (t[:, :, 2].max(1) < 1.0) & (t[:, :, 2].min(1) > -1.5) & ~((t[:, :, 2].min(1) > .45) & (t[:, :, 1].min(1) > .8))
                L.append(t[k])
        return np.concatenate(L)

    zs, ys = np.arange(-1.3, .95, .02), np.arange(.2, 1.36, .01)
    peles = {}
    for lado in (1, -1):
        q = np.stack(np.meshgrid(zs, ys, indexing="ij"), 2).reshape(-1, 2)
        S = raio(pele(lado), q)[0].reshape(len(zs), len(ys))
        zz, yy = np.meshgrid(zs, ys, indexing="ij")          # o rebaixo da maçaneta e o retrovisor não contam
        S[(zz > -.26) & (zz < -.08) & (yy > .66) & (yy < .80)] = np.nan
        for j in range(len(ys)):                               # buraco pequeno: emenda reto de um lado ao outro
            ok = ~np.isnan(S[:, j])
            if ok.sum() > 10:
                a, b = np.nonzero(ok)[0][[0, -1]]
                S[a:b + 1, j] = np.interp(zs[a:b + 1], zs[ok], S[ok, j])
        falta = np.isnan(S)
        i = distance_transform_edt(falta, return_distances=False, return_indices=True)
        S = gaussian_filter1d(gaussian_filter1d(S[tuple(i)], 4, 0), 1.5, 1)
        peles[lado] = RegularGridInterpolator((zs, ys), S, bounds_error=False, fill_value=None)
    TZ = np.array([-1.03, -.95, -.77, -.54, -.37, -.1, .1, .35])
    TY = np.array([1.362, 1.367, 1.367, 1.358, 1.356, 1.345, 1.325, 1.27])
    topo = lambda z: np.interp(z, TZ, TY)

    def passa(P, lado, funda):
        """funda: largura (de até) em que o empurrão some pra dentro do carro; None = peça inteira"""
        Q = P.reshape(-1, 3) * [lado, 1, 1]
        S = peles[lado]
        zc, yc = np.clip(Q[:, 2], -1.29, .92), np.clip(Q[:, 1], .2, 1.35)
        s0 = S(np.stack([zc, yc], 1))
        w = np.ones(len(Q)) if funda is None else 1 - suave(funda[0], funda[1], s0 - Q[:, 0])
        z1 = Q[:, 2] + w * (f(Q[:, 2]) - Q[:, 2])
        dz = z1 - Q[:, 2]
        inc = np.interp(Q[:, 1], [.2, .65, .88, 1.0, 1.25], [-.032, -.034, -.057, -.05, -.04]) * dz
        t = suave(1.2, 1.3, Q[:, 1])
        y1 = Q[:, 1] + inc * (1 - t) + (topo(z1) - topo(Q[:, 2])) * w * t
        x1 = Q[:, 0] + w * (S(np.stack([np.clip(z1, -1.29, .92), np.clip(y1, .2, 1.35)], 1)) - s0)
        return (np.stack([x1, y1, z1], 1) * [lado, 1, 1]).reshape(P.shape)

    def empurra(q, k, lado, funda):
        if not k.any():
            return
        T, N = q.T[k], q.N[k]
        e = 1e-3
        J = np.stack([(passa(T + np.eye(3)[a] * e, lado, funda) - passa(T - np.eye(3)[a] * e, lado, funda)) / (2 * e) for a in range(3)], -1)
        n = np.einsum("...ji,...j->...i", np.linalg.inv(J), N)
        q.T[k], q.N[k] = passa(T, lado, funda), n / (np.linalg.norm(n, axis=-1, keepdims=True) + 1e-12)
        q.mudou = True

    for lado in (1, -1):
        pf = "PFR" if lado > 0 else "PFL"
        for q in pecas:
            x = q.T[:, :, 0].mean(1) * lado
            if "/" + pf in q.nome:
                empurra(q, np.ones(len(x), bool), lado, None)
            elif q is lata or q is forro_t:
                if q is forro_t:        # forro da coluna do meio não sobra pra dentro do vão da porta de trás
                    v = q.T * [lado, 1, 1]
                    m = (v[:, :, 2] < -.385) & (v[:, :, 2] > -.43) & (v[:, :, 0] > .4) & (v[:, :, 1] > .33) & (v[:, :, 1] < 1.33)
                    q.T[m, 2] = -.392
                k = (x > .28) & (np.abs(q.T[:, :, 0]).min(1) > .2)
                empurra(q, k, lado, (.17, .26))
            else:
                k = np.zeros(len(x), bool)
                for c in np.unique(q.c[x > .4]):
                    m = q.c == c
                    a, b = caixa(q, m, lado)
                    if a[0] < .4 or b[2] < -.42 and q not in (plast,) or a[2] < -1.3 and q is not vidro or a[2] > .3:
                        continue
                    if q in (vidro, friso, estof) or (q is plast and a[0] > .47) or (q is cinto and b[0] - a[0] < .14 and a[2] > -.45) or (q is espelho and a[2] > -.45):
                        k |= m
                empurra(q, k, lado, None)

    # ---------------- 2) recorta e monta a porta de trás
    novas = {"PRL": {}, "PRR": {}, "corpo": {}}

    def poe(onde, mat, T, N, lado):
        if len(T) == 0:
            return
        if lado < 0:
            T, N = T[:, ::-1] * [-1, 1, 1], N[:, ::-1] * [-1, 1, 1]
        novas[onde].setdefault(mat, []).append((T, N))

    conta = {}
    for lado in (1, -1):
        onde = "PRR" if lado > 0 else "PRL"
        esp = lambda q: ((q.T * [lado, 1, 1]) if lado > 0 else (q.T * [lado, 1, 1])[:, ::-1], (q.N * [lado, 1, 1]) if lado > 0 else (q.N * [lado, 1, 1])[:, ::-1])
        T, N = esp(lata)
        n = nface(T)
        c = T.mean(1)
        cand = (c[:, 0] > .4) & (c[:, 2] < -.15) & (c[:, 2] > -1.75) & (n[:, 0] > .1)
        # a chapa de fora: a primeira que o raio encontra
        fx, _ = raio(T[cand], c[cand][:, [2, 1]])
        fora = np.zeros(len(T), bool)
        fora[np.nonzero(cand)[0][np.abs(fx - c[cand][:, 0]) < .004]] = True
        bat = np.array(BATENTE)
        bat[:, 0] = f(bat[:, 0])
        ZF = f(-.345)                                      # borda da frente da porta de trás
        curva = np.concatenate([bat, COLUNA_C])
        zt = np.linspace(COLUNA_C[-1][0], ZF, 24)
        teto = np.stack([zt, topo(np.interp(zt, Z_PRA, Z_DE) if False else zt) - .0015], 1)
        curva = np.concatenate([curva, teto[1:]])
        vao = Polygon(np.concatenate([curva, [(ZF + .08, 1.40), (ZF + .08, .20), (ZF - .0, .20)]])).buffer(0)
        vao = Polygon(np.concatenate([bat, COLUNA_C, teto, [(ZF + .08, teto[-1, 1]), (ZF + .08, bat[0, 1])]])).buffer(0)
        porta = vao.buffer(-FRESTA, join_style=1)
        porta = porta.union(box(ZF - .05, bat[0, 1] + FRESTA, ZF + .07, teto[-1, 1] - FRESTA))   # na frente vale a borda que já existe

        # borda dobrada da chapa na frente (ficava junto da coluna): vai refeita na porta
        k = (np.abs(n[:, 0]) < .3) & (np.abs(c[:, 2] - ZF) < .022) & (c[:, 1] > .29) & (c[:, 1] < .885) & (c[:, 0] > peles[lado](np.stack([c[:, 2], np.clip(c[:, 1], .2, 1.35)], 1)) - .047)
        PT, PN = recortar(T[fora], N[fora], porta, True)
        CT, CN = recortar(T[fora], N[fora], vao, False)
        # vidro
        gT, gN = esp(vidro)
        gl = (gT[:, :, 0].min(1) > .4) & (gT[:, :, 2].max(1) < 0)
        gext = gT[gl][nface(gT[gl])[:, 0] > .2]
        Sg = lambda z, y: (lambda r: np.where(np.isnan(r), np.nan, r))(raio(gext, np.stack([z, y], -1).reshape(-1, 2))[0].reshape(z.shape))
        pele_c = T[fora]

        def faixa(z0, z1, y0=.895, y1=1.345, nu=7, nv=34, alto=.008, borda=(0, 1)):
            """faixa de chapa por cima do vidro entre as curvas z0(y) e z1(y); as pontas entram por baixo da chapa que já existe"""
            y = np.linspace(y0, y1, nv)
            u = np.linspace(0, 1, nu)
            G = np.zeros((nv, nu, 3))
            for i, yi in enumerate(y):
                G[i, :, 1] = yi
                G[i, :, 2] = z0(yi) + (z1(yi) - z0(yi)) * u
            xg = Sg(np.clip(G[:, :, 2], -9, 9), G[:, :, 1])
            for j in range(nu):          # fora do vidro continua na reta dele
                ok = ~np.isnan(xg[:, j])
                xg[:, j] = np.interp(y, y[ok], xg[ok, j]) + np.where(y < y[ok][0], (y[ok][0] - y) * .55, 0)
            xp = raio(pele_c, G[:, :, [2, 1]].reshape(-1, 2))[0].reshape(nv, nu)
            rel = np.ones(nu) * alto
            if borda[0]:
                rel[0] = alto * .35
            if borda[1]:
                rel[-1] = alto * .35
            x = xg + rel
            m = ~np.isnan(xp)
            x = np.where(m, np.minimum(x, xp - .0008), x)
            # perto da chapa, sobe até ela pra não dar degrau
            for j in range(nu):
                for lim, s in ((np.nonzero(m[: nv // 2, j])[0].max(initial=-1), 1), (nv // 2 + np.nonzero(m[nv // 2:, j])[0].min(initial=nv), -1)):
                    if 0 <= lim < nv:
                        dif = xp[lim, j] - .0008 - (xg[lim, j] + rel[j])
                        for d in range(0, 5):
                            a = lim + s * d
                            if 0 <= a < nv and not (d and m[a, j]):
                                x[a, j] = max(x[a, j], xg[a, j] + rel[j] + dif * (1 - d / 5))
            G[:, :, 0] = x
            return G

        cy, cz = np.concatenate([bat[-3:, 1], np.array(COLUNA_C)[:, 1]]), np.concatenate([bat[-3:, 0], np.array(COLUNA_C)[:, 0]])
        corte = lambda y: np.interp(y, cy, cz)
        larg = lambda y: np.interp(y, [.9, 1.3], [.040, .032])
        porta_tras = faixa(lambda y: corte(y) + FRESTA, lambda y: corte(y) + FRESTA + larg(y), borda=(0, 1))
        col_c = faixa(lambda y: corte(y) - np.interp(y, [.9, 1.3], [.030, .026]), lambda y: corte(y), borda=(1, 0))
        ft, fn = malha_grade(porta_tras, np.array([1, 0, 0]))
        ct, cn = malha_grade(col_c, np.array([1, 0, 0]))
        topo_p = Polygon([(-2, 0), (1, 0), (1, 1.327), (-2, 1.327)])
        ft, fn = recortar(ft, fn, topo_p)
        ct, cn = recortar(ct, cn, topo_p)

        # maçaneta: leva a da porta da frente (com o rebaixo da chapa) pra porta de trás
        DZ, DY = -.985, .037
        jan = box(-.115, .665, .052, .792)
        pfT, pfN, hT, hN, hm = [], [], [], [], []
        for q in pecas:
            if "/" + ("PFR" if lado > 0 else "PFL") not in q.nome:
                continue
            t, m_ = esp(q)
            cc = t.mean(1)
            if q.mn.startswith("PAINT") and "forro" not in q.nome:
                k2 = (cc[:, 0] > .70) & (np.abs(nface(t)[:, 0]) > .02) & (cc[:, 1] < .82) & (cc[:, 1] > .6) & (cc[:, 2] < .2)
                pfT.append(t[k2]), pfN.append(m_[k2])
            elif q.mn.startswith(("INTERIOR__plastico", "INTERIOR__estofado")):
                for cc_ in np.unique(q.c):
                    s = q.c == cc_
                    v = t[s].reshape(-1, 3)
                    if v[:, 0].min() > .72 and v[:, 2].min() > -.17 and v[:, 2].max() < .08 and s.sum() > 50 and v[:, 1].min() > .66 and v[:, 1].max() < .8:
                        hT.append(t[s]), hN.append(m_[s]), hm.append(q.mat)
        pfT, pfN = np.concatenate(pfT), np.concatenate(pfN)
        rT, rN = recortar(pfT, pfN, jan)

        def liso(z, y):
            """a chapa da porta da frente sem o rebaixo: perfil medido dos dois lados da maçaneta"""
            jz0, _, jz1, _ = jan.bounds
            xa_, na_ = sup_n(pfT, pfN, np.stack([np.full(len(y), jz0 + .003), y], 1))
            xb_, nb_ = sup_n(pfT, pfN, np.stack([np.full(len(y), jz1 - .003), y], 1))
            t = ((z - jz0) / (jz1 - jz0))[:, None]
            return xa_ * (1 - t[:, 0]) + xb_ * t[:, 0], na_ * (1 - t) + nb_ * t

        def leva(t, nn_):
            """leva pra porta de trás assentando em cima da chapa de lá"""
            o, on = t.reshape(-1, 3).copy(), nn_.reshape(-1, 3).copy()
            x0, n0 = liso(o[:, 2], np.clip(o[:, 1], .667, .79))
            o[:, 2] += DZ
            o[:, 1] += DY
            x1, n1 = sup_n(PT0, PN0, o[:, [2, 1]])
            o[:, 0] += x1 - x0
            on += n1 - n0
            on /= np.linalg.norm(on, axis=1, keepdims=True)
            return o.reshape(-1, 3, 3), on.reshape(-1, 3, 3)

        PT0, PN0 = PT, PN
        jz0, jy0, jz1, jy1 = jan.bounds
        jan2 = box(jz0 + DZ, jy0 + DY, jz1 + DZ, jy1 + DY)
        PT, PN = recortar(PT, PN, jan2, False)
        rT, rN = leva(rT, rN)
        PT, PN = np.concatenate([PT, rT]), np.concatenate([PN, rN])
        for a, b, m_ in zip(hT, hN, hm):
            poe(onde, m_, *leva(a, b), lado)
        conta["maçaneta"] = len(hT)

        # ---- pele completa da porta (chapa + moldura de trás do vidro)
        casca = np.concatenate([PT, ft])
        cascaN = np.concatenate([PN, fn])
        poe(onde, pintura, casca, cascaN, lado)
        corpo = np.concatenate([CT, ct])

        def linha(pts, sup, dentro):
            """acha o x e a normal da superfície ao longo de uma linha (z, y), medindo um fio pra dentro da peça"""
            pts = np.asarray(pts, float)
            tg = np.gradient(pts, axis=0)
            tg /= np.linalg.norm(tg, axis=1, keepdims=True) + 1e-12
            nn = np.stack([tg[:, 1], -tg[:, 0]], 1) * dentro
            x, q = raio(sup, pts + nn * .0012)
            ok = ~np.isnan(x)
            if ok.sum() < 2:                # mediu do lado do vazio
                return None
            x = np.interp(np.arange(len(x)), np.nonzero(ok)[0], x[ok])
            sn = np.where(ok[:, None], nface(sup)[np.maximum(q, 0)], 0)
            for a in range(3):
                sn[:, a] = np.interp(np.arange(len(x)), np.nonzero(ok)[0], sn[ok, a])
            sn = gaussian_filter1d(sn, 2, 0, mode="nearest")
            sn /= np.linalg.norm(sn, axis=1, keepdims=True)
            return np.stack([x, pts[:, 1], pts[:, 0]], 1), sn, np.stack([np.zeros(len(x)), nn[:, 1], nn[:, 0]], 1)

        def melhor(pts, sup):
            """os dois lados da linha: fica o que tem chapa embaixo"""
            n_ok = [np.sum(~np.isnan(linha_x(pts, sup, d))) for d in (1, -1)]
            return linha(pts, sup, 1 if n_ok[0] >= n_ok[1] else -1)

        def linha_x(pts, sup, d):
            tg = np.gradient(np.asarray(pts, float), axis=0)
            tg /= np.linalg.norm(tg, axis=1, keepdims=True) + 1e-12
            return raio(sup, pts + np.stack([tg[:, 1], -tg[:, 0]], 1) * d * .0012)[0]

        # contorno da porta em volta toda, começando embaixo na frente (sentido: pra trás, sobe, volta pela frente)
        ph = porta.buffer(0)
        frente = ZF - .0005
        ph = ph.intersection(box(-3, 0, frente, 3))
        cont = np.array(ph.exterior.coords)
        if not ph.exterior.is_ccw:
            cont = cont[::-1]
        cont = densa(cont, .012)
        # a borda da frente é inclinada em cima (acompanha a coluna)
        zfr = lambda y: np.interp(y, [.28, .53, .60, .70, .79, .88, 1.0, 1.15, 1.30, 1.355],
                                  f(np.array([-.3455, -.340, -.338, -.334, -.332, -.332, -.343, -.360, -.369, -.372])))
        m = cont[:, 0] > frente - .002
        cont[m, 0] = zfr(cont[m, 1])
        cont[:, 0] = np.minimum(cont[:, 0], zfr(cont[:, 1]))
        L, Ln, Lin = melhor(cont, casca)
        fundo = lambda y: np.interp(y, [.80, .93, 1.0, 1.36], [.036, .024, .018, .013])
        desce = -Ln * fundo(L[:, 1])[:, None]
        baixo = L[:, 1] < .9
        desce[baixo] = np.stack([-fundo(L[baixo, 1]), 0 * L[baixo, 1], 0 * L[baixo, 1]], 1)
        t_, n_ = saia(L, desce, -Lin)
        poe(onde, pintura, t_, n_, lado)

        # chapa de dentro da porta: a mesma pele, mais funda, só na beirada (o meio é o forro)
        dent = np.array(BATENTE_DENTRO)
        dent[:, 0] = f(dent[:, 0])
        miolo = Polygon(np.concatenate([dent, [(-1.0, .93), (f(-.375), .93)]])).buffer(0).buffer(-.007, join_style=1)
        cint = .905
        inf, infN = recortar(casca, cascaN, Polygon([(-2, 0), (1, 0), (1, cint), (-2, cint)]))
        inf, infN = recortar(inf, infN, miolo, False)
        chapa_lisa = inf.copy()
        a = chapa_lisa.reshape(-1, 3)
        a[:, 0] -= fundo(a[:, 1])
        t_, n_ = virar(chapa_lisa, infN)
        poe(onde, pintura, t_, n_, lado)
        sup, supN = recortar(casca, cascaN, Polygon([(-2, cint), (1, cint), (1, 2), (-2, 2)]))
        a = sup.reshape(-1, 3) - supN.reshape(-1, 3) * fundo(sup.reshape(-1, 3)[:, 1])[:, None]
        t_, n_ = virar(a.reshape(-1, 3, 3), supN)
        poe(onde, borracha, t_, n_, lado)
        # parede do miolo até o forro
        mc = np.array(miolo.exterior.coords)
        mc = densa(mc, .02)
        ML, _, Min = melhor(mc, casca)
        cm = np.array(miolo.centroid.coords[0])
        ML[:, 0] -= fundo(ML[:, 1])
        alvo = np.stack([np.zeros(len(mc)), cm[1] - mc[:, 1], cm[0] - mc[:, 0]], 1)
        t_, n_ = saia(ML, np.stack([.638 - ML[:, 0], 0 * ML[:, 0], 0 * ML[:, 0]], 1), alvo)
        k = t_[:, :, 1].min(1) < .925
        poe(onde, forro_porta, t_[k], n_[k], lado)

        # forro: o painel lateral traseiro da cabine vira forro da porta
        fechado = miolo.buffer(.002)
        for q in (plast, estof):
            v = q.T * [lado, 1, 1]
            for cc_ in np.unique(q.c):
                s = q.c == cc_
                a_, b_ = v[s].reshape(-1, 3).min(0), v[s].reshape(-1, 3).max(0)
                if a_[0] > .6 and b_[0] < .69 and a_[1] > .3 and b_[1] < .95 and b_[2] < -.05 and a_[2] < -.55:
                    t, m_ = esp(q)
                    dt, dn = recortar(t[s], m_[s], fechado, True)
                    rt, rn = recortar(t[s], m_[s], fechado, False)
                    poe(onde, q.mat, dt, dn, lado)
                    if lado < 0:
                        rt, rn = rt[:, ::-1], rn[:, ::-1]
                    q.T = np.concatenate([q.T[~s], rt * [lado, 1, 1]])
                    q.N = np.concatenate([q.N[~s], rn * [lado, 1, 1]])
                    q.c = np.concatenate([q.c[~s], np.full(len(rt), cc_)])
                    q.mudou = True
                    v = q.T * [lado, 1, 1]
                    conta["forro"] = conta.get("forro", 0) + len(dt)
        # pestana: fecha o vão entre o forro e o vidro, na altura da cintura
        zz = np.linspace(f(-.40), -1.085, 24)
        yy = np.interp(zz, [-1.09, -.25], [.912, .888])
        xg = raio(gext, np.stack([zz, np.maximum(yy, .9) + .02], 1))[0]
        xg = np.interp(np.arange(24), np.nonzero(~np.isnan(xg))[0], xg[~np.isnan(xg)])
        G = np.stack([np.stack([np.full(24, .642), yy - .012, zz], 1), np.stack([np.full(24, .650), yy, zz], 1), np.stack([xg + .006, yy + .006, zz], 1)], 1)
        t_, n_ = malha_grade(G, np.array([0, 1, 0]))
        poe(onde, borracha, t_, n_, lado)

        # ---- vidro: parte da porta (com divisória) e vidrinho fixo
        vp = Polygon([(ZF + .02, .5)] + [(ZF + .02, 1.5)] + [(corte(y) + .012, y) for y in np.linspace(1.36, .86, 12)] + [(corte(.86) + .012, .5)])
        vf = Polygon([(corte(y) - .010, y) for y in np.linspace(.86, 1.36, 12)] + [(corte(1.36) - .01, 1.6), (-2, 1.6), (-2, .5), (corte(.86) - .01, .5)])
        vt, vn = recortar(gT[gl], gN[gl], vp)
        poe(onde, vidro.mat, vt, vn, lado)
        qt, qn = recortar(gT[gl], gN[gl], vf)
        poe("corpo", vidro.mat, qt, qn, lado)
        div = lambda y: np.interp(y, [.9, 1.32], [-.855, -.785])
        G = faixa(lambda y: div(y) - .012, lambda y: div(y) + .012, nu=5, alto=.005)
        t_, n_ = malha_grade(G, np.array([1, 0, 0]))
        t_, n_ = recortar(t_, n_, topo_p)
        poe(onde, borracha, t_, n_, lado)
        a = t_.copy()
        a[:, :, 0] -= .014
        b, bn = virar(a, n_)
        poe(onde, borracha, b, bn, lado)
        # borrachinha preta encostada nas molduras novas
        for quem, z0, z1 in ((onde, lambda y: corte(y) + FRESTA + larg(y) - .002, lambda y: corte(y) + FRESTA + larg(y) + .007),
                             ("corpo", lambda y: corte(y) - np.interp(y, [.9, 1.3], [.030, .026]) - .007, lambda y: corte(y) - np.interp(y, [.9, 1.3], [.030, .026]) + .002),
                             (onde, lambda y: f(-.42) - .008, lambda y: f(-.42) + .001)):
            t_, n_ = malha_grade(faixa(z0, z1, nu=3, alto=.0035), np.array([1, 0, 0]))
            t_, n_ = recortar(t_, n_, topo_p)
            poe(quem, borracha, t_, n_, lado)

        # ---- carroceria: beirada do vão e batente de cima (o de baixo já existe)
        poe("corpo", pintura, ct, cn, lado)
        lv = densa(np.concatenate([bat, COLUNA_C, teto]), .012)
        V, Vn, Vin = melhor(lv, corpo)
        pf_ = fundo(V[:, 1]) + .006
        d = -Vn * pf_[:, None]
        k = V[:, 1] < .9
        d[k] = np.stack([-pf_[k], 0 * pf_[k], 0 * pf_[k]], 1)
        t_, n_ = saia(V, d, -Vin)
        poe("corpo", pintura, t_, n_, lado)
        alto, altoN = recortar(casca, cascaN, Polygon([(-2, .93), (f(-.40), .93), (f(-.40), 2), (-2, 2)]))
        a = alto.reshape(-1, 3) - altoN.reshape(-1, 3) * (fundo(alto.reshape(-1, 3)[:, 1]) + .005)[:, None]
        poe("corpo", pintura, a.reshape(-1, 3, 3), altoN, lado)
        # por dentro da coluna de trás, na janela: acabamento escuro
        a = ct.reshape(-1, 3) - cn.reshape(-1, 3) * .02
        t_, n_ = virar(a.reshape(-1, 3, 3), cn)
        poe("corpo", borracha, t_, n_, lado)

        # friso lateral vai junto com a porta
        t, m_ = esp(friso)
        s = (t[:, :, 0].min(1) > .6) & (t[:, :, 2].max(1) < ZF + .02) & (t[:, :, 2].min(1) > -1.0)
        poe(onde, friso.mat, t[s], m_[s], lado)
        friso.T, friso.N, friso.c = friso.T[~s], friso.N[~s], friso.c[~s]
        friso.mudou = True

        # ---- tira do corpo o que virou porta
        volta = (lambda t, m_: (t, m_)) if lado > 0 else (lambda t, m_: (t[:, ::-1] * [-1, 1, 1], m_[:, ::-1] * [-1, 1, 1]))
        ct2, cn2 = volta(CT, CN)
        borda_f = (np.abs(n[:, 0]) < .3) & (np.abs(c[:, 2] - zfr(c[:, 1])) < .012) & (c[:, 1] > .29) & (c[:, 1] < .885) & (c[:, 0] > .67)
        fica = ~fora & ~borda_f
        lata.T, lata.N, lata.c = np.concatenate([lata.T[fica], ct2]), np.concatenate([lata.N[fica], cn2]), np.concatenate([lata.c[fica], np.zeros(len(ct2), int)])
        lata.mudou = True
        vidro.T, vidro.N, vidro.c = vidro.T[~gl], vidro.N[~gl], vidro.c[~gl]
        vidro.mudou = True
        conta[onde] = (int(fora.sum()), len(PT), int(borda_f.sum()))

    for q in pecas:
        if q.mudou:
            q.gravar(g)
    for onde, d in novas.items():
        for mat, L in d.items():
            T = np.concatenate([a for a, _ in L])
            N = np.concatenate([b for _, b in L])
            nome = "%s__%s" % (onde, g.j["materials"][mat]["name"].split("__")[-1]) if onde != "corpo" else "vao_%s" % g.j["materials"][mat]["name"].split("__")[-1]
            nova_malha(g, nome, T.reshape(-1, 3), np.arange(len(T) * 3).reshape(-1, 3), mat, N.reshape(-1, 3))
    compactar(g)
    g.salvar(saida)
    print(conta)


if __name__ == "__main__":
    main()
