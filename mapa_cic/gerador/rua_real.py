"""(28/12) RUAS REAIS: refaz a frente de cada lote de uma rua seguindo as fotos de rua (Mapillary, CC BY-SA) e a planta das
construcoes (Overture / Google Open Buildings, ODbL). Tira as casas inventadas daquele trecho do bloco e grava
blocos/real_<rua>.glb + real.json (postes, luzes, faixa de calcada).
uso: python3 mapa_cic/gerador/rua_real.py  (os blocos originais vem do git: ver ORIGEM)"""
import os, sys, json, math, random, subprocess, struct, tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from pecas_reais import Malha, Face, lin, grava

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
ORIGEM = "504491c"          # blocos antes de qualquer rua real
CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def original(nome):
    return subprocess.check_output(["git", "-C", RAIZ, "show", f"{ORIGEM}:mapa_cic/{nome}"])


def abre(d):
    n = struct.unpack("<I", d[12:16])[0]; return json.loads(d[20:20 + n]), bytearray(d[28 + n:])


def le(j, b, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; c = NC[a["type"]]
    return np.frombuffer(b, CT[a["componentType"]], a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)


# (29/12) terreno aterrado: [x0, z0, x1, z1, altura, sobra pros lados, sobra pro lado da rua (z1)]. Loja do Drafael na Rua Ilhabela
ATERROS = [[557.5, 438.5, 596.5, 463.0, 4.9, 7.0, 2.6]]


def aterro(x, z, y):
    """altura nova do chao (x, z, y podem ser vetores do numpy)"""
    x, z, y = np.asarray(x, float), np.asarray(z, float), np.asarray(y, float).copy()
    for x0, z0, x1, z1, h, b, bz in ATERROS:
        d = np.hypot(np.maximum(np.maximum(x0 - x, x - x1), 0) / b, np.maximum(np.maximum((z0 - z) / b, (z - z1) / bz), 0)); t = np.clip(1 - d, 0, 1); t = t * t * (3 - 2 * t); y = y + (h - y) * t
    return y


BLOCOS = {}
def bloco(n):
    if n not in BLOCOS:
        j, b = abre(original(f"blocos/{n}.glb")); BLOCOS[n] = (j, b)
        nd = next(q for q in j["nodes"] if q["name"].startswith("Chao")); at = j["meshes"][nd["mesh"]]["primitives"][0]["attributes"]; V = le(j, b, at["POSITION"]).copy(); Y = aterro(V[:, 0], V[:, 2], V[:, 1]).astype(np.float32)
        if np.abs(Y - V[:, 1]).max() > .01:
            V[:, 1] = Y; a = j["accessors"][at["POSITION"]]; o = j["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0); b[o:o + V.nbytes] = V.tobytes(); a["min"], a["max"] = V.min(0).tolist(), V.max(0).tolist()
            i = np.lexsort((V[:, 0], V[:, 2])); G = Y[i].reshape(76, 76); gz, gx = np.gradient(G, 4.0); N = np.stack([-gx, np.ones_like(G), -gz], -1).reshape(-1, 3); N /= np.linalg.norm(N, axis=1)[:, None]; NN = np.empty_like(V); NN[i] = N
            a = j["accessors"][at["NORMAL"]]; o = j["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0); b[o:o + NN.nbytes] = NN.astype(np.float32).tobytes(); print(n, "chao aterrado")
    return BLOCOS[n]


def terreno():
    """terreno.bin (grade de 2 m) com os aterros"""
    t = json.loads(original("mapa_cic.json"))["terreno"]; A = np.frombuffer(original("terreno.bin"), np.float32).reshape(t["nz"], t["nx"]).copy()
    X, Z = np.meshgrid(t["x0"] + np.arange(t["nx"]) * t["res"], t["z0"] + np.arange(t["nz"]) * t["res"]); N = aterro(X, Z, A).astype(np.float32); print("terreno: pontos mudados", int((np.abs(N - A) > .005).sum()))
    N.tofile(os.path.join(RAIZ, "mapa_cic/terreno.bin"))


CHAO = {}
def chao(x, z):
    """altura do chao desenhado (malha do bloco, celulas de 4 m) - mais certo que o terreno de 2 m"""
    bx, bz = int((x + 1181.610237661271) // 300), int((z + 1674.6432300000452) // 300); n = f"bloco_{bx}_{bz}"
    if n not in CHAO:
        j, b = bloco(n); nd = next(q for q in j["nodes"] if q["name"].startswith("Chao")); V = le(j, b, j["meshes"][nd["mesh"]]["primitives"][0]["attributes"]["POSITION"])
        CHAO[n] = (V[:, 0].min(), V[:, 2].min(), V[np.lexsort((V[:, 0], V[:, 2]))][:, 1].reshape(76, 76))
    x0, z0, Y = CHAO[n]; fx, fz = (x - x0) / 4, (z - z0) / 4; i, k = min(max(int(fx), 0), 74), min(max(int(fz), 0), 74); fx -= i; fz -= k
    if fx + fz < 1: return float(Y[k, i] + fx * (Y[k, i + 1] - Y[k, i]) + fz * (Y[k + 1, i] - Y[k, i]))
    return float(Y[k + 1, i + 1] + (1 - fx) * (Y[k + 1, i] - Y[k + 1, i + 1]) + (1 - fz) * (Y[k, i + 1] - Y[k + 1, i + 1]))


class Rua:
    """x = posicao na rua: o x do mapa numa rua leste-oeste (A no oeste) ou o z do mapa numa rua norte-sul (A no norte).
    lado: "S"/"N" na leste-oeste; "O"/"L" (oeste/leste) na norte-sul. pai = rua que recebe a malha (travessa so de calcada)"""
    def __init__(self, nome, A, B, meia=3.5, frente_s=5.74, frente_n=5.9, sem=11, pai=None):
        self.nome, self.M, self.rnd = nome, Malha() if pai is None else pai.M, random.Random(sem); self.pai = pai
        self.A, self.B = np.array(A, float), np.array(B, float); d = self.B - self.A; self.a = d / np.linalg.norm(d); self.k = 0 if abs(self.a[0]) > abs(self.a[1]) else 1
        self.ns = np.array([self.a[1], -self.a[0]])      # normal das casas do sul (olham pro norte)
        self.nn = -self.ns; self.meia, self.fs, self.fn = meia, frente_s, frente_n
        self.obst, self.luzes, self.zonas, self.postes, self.entradas = [], [], [], [], []
        self.carros = []           # estacionados: [id, x, y, z, giro, tombo, subida, cor]
        self.plantas = {}          # tipo -> [[x, y, z, giro, escala]]
        self.x0 = self.x1 = 0.0; self.tira = []
        if pai is not None: self.plantas, self.obst = pai.plantas, pai.obst

    def eixo(self, x):
        return self.A + self.a * (x - self.A[self.k]) / self.a[self.k]

    def lote(self, x0, x1, lado, topo=None, sobe=0.0, recuo=0.0):
        n, f = (self.ns, self.fs) if lado in "SO" else (self.nn, self.fn); f += recuo
        o = self.eixo(x0) - n * f; L = (x1 - x0) / self.a[self.k]
        b = max(chao(*(o + self.a * s)) for s in np.linspace(0, L, 5)) + 0.085 + sobe
        F = Face(self.M, o, self.a, n, b, topo); F.L = L; F.lado_rua = lado; F.x0 = x0; return F

    # ------------------------------------------------------------ calcada e guia
    def calcada(self, x0, x1, lado, mat="calcada", cor=(176, 172, 162), rebaixo=(), junta=1.6, ate=None, pontas="", some=""):
        """pontas: "a"/"b" = a calcada acaba ali na travessa (guia tambem na ponta). some: "a"/"b" = desce ate o chao naquela ponta"""
        n, f = (self.ns, self.fs) if lado in "SO" else (self.nn, self.fn); r = self.rnd; f = ate or f
        larg = f - self.meia; o = self.eixo(x0) - n * f; L = (x1 - x0) / self.a[self.k]; g = 0.14
        def baixa(s):
            v = 0.0
            for a, b in rebaixo: v = max(v, min(1, max(0, min(s - a + .45, b - s + .45) / .45)))
            return v
        def acaba(s):
            v = 1.0
            if "a" in some: v = min(v, s / 1.2)
            if "b" in some: v = min(v, (L - s) / 1.2)
            return max(0, min(1, v))
        ns = max(2, int(round(L / 0.4))); tilt = {}; s_a, s_b = (g if "a" in pontas else 0), (L - g if "b" in pontas else L)
        def H(s, t):
            """t: 0 na guia, 1 no muro"""
            k = int(s / junta); 
            if k not in tilt: tilt[k] = (r.gauss(0, .006), r.gauss(0, .007))
            alto = 0.085 + tilt[k][0] + tilt[k][1] * (t - .5); b = baixa(s)
            return (alto * (1 - b) + b * (0.02 + (alto - 0.02) * min(1, t / 0.5)) + .02) * acaba(s) - .02
        T = [0, .12, .3, .55, .8, 1.0]
        def P(s, t):
            q = o + self.a * s + n * (larg - g) * (1 - t); return np.array([q[0], chao(*q) + H(s, t), q[1]])
        c = lin(cor)
        for i in range(ns):
            s0, s1 = s_a + (s_b - s_a) * i / ns, s_a + (s_b - s_a) * (i + 1) / ns
            for k in range(len(T) - 1):
                t0, t1 = T[k], T[k + 1]; p = [P(s0 + 1e-4, t0), P(s1 - 1e-4, t0), P(s1 - 1e-4, t1), P(s0 + 1e-4, t1)]; w = larg - g
                h = lambda t: (0.05 + min(t * w * .8, (1 - t) * w), 9.0)
                self.M.quad(mat, p, [(x0 + s0, t0 * w), (x0 + s1, t0 * w), (x0 + s1, t1 * w), (x0 + s0, t1 * w)], [h(t0), h(t0), h(t1), h(t1)], c, (0, 1, 0)); self.M.colide(p)
        if mat in ("calcada", "calcada2"):      # junta de dilatacao com terra
            s = junta
            while s < L - .3:
                w = 0.008
                for t0, t1 in zip(T[:-1], T[1:]):
                    p = [P(s - w, t0), P(s + w, t0), P(s + w, t1), P(s - w, t1)]
                    for q in p: q[1] += 0.0035
                    self.M.quad("terra", p, [(0, 0), (.03, 0), (.03, .5), (0, .5)], [(3, 9)] * 4, lin((116, 108, 92)), (0, 1, 0))
                s += junta
        # guia de concreto, pedra por pedra, e a sarjeta
        self.guia(self.eixo(x0) - n * (self.meia + g), self.a, n, L, baixa, acaba, g)
        for (q, s) in (("a", 0), ("b", L)):
            if q in pontas: self.guia(o + self.a * (g if q == "a" else L - g), n, -self.a if q == "a" else self.a, larg, lambda v: 0.0, lambda v: 1.0, g)
        self.zonas.append([round(float(v), 2) for v in (x0, x1)] + ["S" if lado in "SO" else "N", round(float(f), 2)])
        # mato: na quina da guia com o asfalto, no pe do muro e, na calcada de terra, por tudo
        def poe(s, t, tipos, e0, e1):
            q = P(min(max(s, 0), L), min(max(t, 0), 1)); d = .0
            self.planta(r.choice(tipos), q[0], q[1] - .005, q[2], r.uniform(e0, e1))
        bruto = {"calcada": .35, "calcada2": 1.0, "terra": 1.3, "paver": .15, "ladrilho": .08}.get(mat, .3); s = 0
        while s < L:
            if baixa(s) < .5:
                if r.random() < bruto * .8:
                    q = o + self.a * s + n * (larg + .03); 
                    for _ in range(r.randint(1, 3)): self.planta(r.choice(["capim_a", "capim_b", "capim_c", "capim_c"]), q[0] + r.uniform(-.25, .25) * self.a[0] + r.uniform(-.03, .05) * n[0], chao(*q) - .005, q[1] + r.uniform(-.25, .25) * self.a[1] + r.uniform(-.03, .05) * n[1], r.uniform(.6, 1.25))
                if r.random() < bruto * .7: poe(s + r.uniform(-.3, .3), .985, ["capim_a", "capim_c", "capim_e", "capim_b"] + (["lingua_d"] if mat != "calcada" else []), .6, 1.3)
            s += .55
        if mat in ("terra", "calcada2"):
            for _ in range(int(L * larg * (2.6 if mat == "terra" else 1.1))): poe(r.uniform(0, L), r.random() ** .8, ["capim_a", "capim_a", "capim_b", "capim_c", "capim_d", "lingua_c", "lingua_e", "capim_e"], .6, 1.35)

    def guia(self, oc, dr, n, L, baixa, acaba, g):
        """guia de concreto: comeca em oc, anda em dr, o asfalto fica pra n"""
        r = self.rnd; s = 0.0
        while s < L - 0.02:
            e = min(s + 0.98 + r.uniform(-.02, .02), L); b0, b1 = baixa(s), baixa(e); k = r.uniform(.82, 1.06); cg = lin([v * k for v in (168, 165, 156)])
            q0, q1 = oc + dr * (s + .006), oc + dr * (e - .006); y0, y1 = chao(*(q0 + n * g)), chao(*(q1 + n * g)); t = r.gauss(0, .004)
            h0, h1 = (.12 * (1 - b0) + .05 * b0 + t) * acaba(s) - .02, (.12 * (1 - b1) + .05 * b1 + t) * acaba(e) - .02
            V = lambda q, d, y: np.array([q[0] + n[0] * d, y, q[1] + n[1] * d]); ch = .02
            topo = [V(q0, 0, y0 + h0), V(q1, 0, y1 + h1), V(q1, g - ch, y1 + h1), V(q0, g - ch, y0 + h0)]
            bis = [V(q0, g - ch, y0 + h0), V(q1, g - ch, y1 + h1), V(q1, g, y1 + h1 - ch), V(q0, g, y0 + h0 - ch)]
            fr = [V(q0, g, y0 + h0 - ch), V(q1, g, y1 + h1 - ch), V(q1, g + .015, y1 - .1), V(q0, g + .015, y0 - .1)]
            nx = np.array([n[0], 0, n[1]])
            self.M.quad("calcada", topo, [(s, 0), (e, 0), (e, g), (s, g)], [(.5, 9)] * 4, cg, (0, 1, 0)); self.M.quad("calcada", bis, [(s, g), (e, g), (e, g + .03), (s, g + .03)], [(.3, 9)] * 4, cg, nx + np.array([0, 1, 0]))
            self.M.quad("calcada", fr, [(s, .2), (e, .2), (e, .32), (s, .32)], [(.12, 9), (.12, 9), (0, 9), (0, 9)], cg, nx)
            self.M.colide(topo); self.M.colide([V(q0, g - ch, y0 + h0), V(q1, g - ch, y1 + h1), V(q1, g + .16, y1 - .02), V(q0, g + .16, y0 - .02)])   # rampinha invisivel: a roda sobe sem pancada
            sj = [V(q0, g + .01, y0 + .012), V(q1, g + .01, y1 + .012), V(q1, g + .34, chao(*(q1 + n * (g + .34))) + .008), V(q0, g + .34, chao(*(q0 + n * (g + .34))) + .008)]
            self.M.quad("calcada", sj, [(s, 0), (e, 0), (e, .33), (s, .33)], [(.03, 9), (.03, 9), (.32, 9), (.32, 9)], lin([v * k for v in (138, 134, 124)]), (0, 1, 0))
            s = e

    def carro(self, ident, x, lado, cor, desl=None, torto=None):
        """estacionado como na rua de verdade: duas rodas em cima da calcada. torto = angulo (graus) de quem para em cima
        da calcada larga, de bico pra loja (0 = de frente pra loja)"""
        n = self.nn if lado in "SO" else self.ns; desl = self.meia - .1 if desl is None else desl; c = self.eixo(x) + n * desl; f = self.a if lado in "SO" else -self.a
        if torto is not None:
            t = math.radians(torto); f = n * math.cos(t) + self.a * math.sin(t); w = np.array([f[1], -f[0]]); y = chao(*(c - w * .7)) + .085, chao(*(c + w * .7)) + .085
            s = math.asin((chao(*(c + f * 1.2)) - chao(*(c - f * 1.2))) / 2.4); self.carros.append([ident] + [round(float(v), 4) for v in (c[0], (y[0] + y[1]) / 2, c[1], math.atan2(f[0], f[1]), 0.0, s)] + ["#%02x%02x%02x" % tuple(cor)]); return
        y = chao(*(c - n * .7)), chao(*(c + n * .7)) + (.085 if desl > self.meia - .5 else 0); g = math.atan2(f[0], f[1]); s = math.asin((chao(*(c + f * 1.2)) - chao(*(c - f * 1.2))) / 2.4)
        self.carros.append([ident] + [round(float(v), 4) for v in (c[0], (y[0] + y[1]) / 2, c[1], g + self.rnd.uniform(-.02, .02), math.atan2(y[1] - y[0], 1.4), s)] + ["#%02x%02x%02x" % tuple(cor)])

    def planta(self, tipo, x, y, z, e=1.0):
        self.plantas.setdefault(tipo, []).append([round(float(v), 3) for v in (x, y, z, self.rnd.uniform(0, 6.28), e)])

    def monte(self, x, desl, rx, rz, h, cor, mat="calcada2"):
        """monte de pedra/areia encostado na calcada"""
        c = self.eixo(x) + self.nn * desl; n = 16; r = self.rnd; H = {}
        for i in range(n + 1):
            for j in range(n + 1):
                u, v = i / n * 2 - 1, j / n * 2 - 1; q = c + self.a * u * rx + self.nn * v * rz; d = math.hypot(u, v)
                H[i, j] = np.array([q[0], chao(*q) - .03 + max(0, h * (1 - d ** 1.35)) * r.uniform(.86, 1.1) + (.1 if d < 1.05 else -.05), q[1]])
        for i in range(n):
            for j in range(n):
                p = [H[i, j], H[i + 1, j], H[i + 1, j + 1], H[i, j + 1]]; k = r.uniform(.9, 1.07)
                self.M.quad(mat, p, [(i * .12, j * .12), (i * .12 + .12, j * .12), (i * .12 + .12, j * .12 + .12), (i * .12, j * .12 + .12)], [(2, 9)] * 4, lin([min(255, v * k) for v in cor]), (0, 1, 0))
    def mancha(self, x, desl, L, W, cor, mat="asfalto", giro=0.0, y=0.007, n=1):
        """remendo/mancha no asfalto, colado no chao (divide pra acompanhar a malha de 4 m)"""
        c = self.eixo(x) + self.nn * desl; ca, sa = math.cos(giro), math.sin(giro); u = self.a * ca + self.nn * sa; v = -self.a * sa + self.nn * ca; k = max(1, int(L / 1.0)); m = max(1, int(W / 1.0))
        for i in range(k):
            for q in range(m):
                pts = [c + u * (L * (a / k - .5)) + v * (W * (b / m - .5)) for a, b in ((i, q), (i + 1, q), (i + 1, q + 1), (i, q + 1))]
                self.M.quad(mat, [np.array([p[0], chao(*p) + y, p[1]]) for p in pts], [(p[0], p[1]) for p in pts], [(9, 9)] * 4, lin(cor), (0, 1, 0))

    def borrao(self, x, desl, L, W, cor, y=0.009):
        """respingo de cimento/oleo: borda torta"""
        c = self.eixo(x) + self.nn * desl; r = self.rnd; n = 22; f = [1 + r.uniform(-.22, .22) for _ in range(n)]; f = [(f[i - 1] + 2 * f[i] + f[(i + 1) % n]) / 4 for i in range(n)]
        def q(i, k): t = 2 * math.pi * i / n; p = c + self.a * (math.cos(t) * L / 2 * f[i % n] * k) + self.nn * (math.sin(t) * W / 2 * f[i % n] * k); return np.array([p[0], chao(*p) + y, p[1]])
        for i in range(n):
            for k0, k1 in ((0, .5), (.5, 1)):
                p = [q(i, k0), q(i, k1), q(i + 1, k1), q(i + 1, k0)]; self.M.quad("respingo", p, [(v[0], v[2]) for v in p], [(9, 9)] * 4, lin(cor), (0, 1, 0))

    def disco(self, x, desl, r=.33, cor=(96, 92, 88)):
        c = self.eixo(x) + self.nn * desl; y = chao(*c) + .012
        for (rr, cc, yy) in ((r + .07, (150, 146, 138), 0), (r, cor, .004)):
            for k in range(20):
                a, b = 2 * math.pi * k / 20, 2 * math.pi * (k + 1) / 20
                self.M.tri("ferro", ((c[0], y + yy, c[1]), (c[0] + math.cos(a) * rr, y + yy, c[1] + math.sin(a) * rr), (c[0] + math.cos(b) * rr, y + yy, c[1] + math.sin(b) * rr)), ((0, 0), (math.cos(a) * rr, math.sin(a) * rr), (math.cos(b) * rr, math.sin(b) * rr)), ((9, 9),) * 3, lin(cc), (0, 1, 0))

    # ------------------------------------------------------------ poste e fio
    def poste(self, x, lado="S", h=9.6, trafo=False, luz=True, desl=None, existe=None):
        n = self.ns if lado in "SO" else self.nn; p = self.eixo(x) - n * (self.meia + .42 if desl is None else desl) if existe is None else np.array(existe[:2], float)
        y = chao(*p); D = dict(p=p, y=y, n=n, h=h); self.postes.append(D)
        if existe is not None: return D
        F = Face(self.M, p, self.a, n, y); k = self.rnd; cor = lin((92, 80, 68)); D["F"] = F
        F.cil("madeira", cor, 0, 0, -.4, h, .165, 10, .105); m = lin((104, 90, 76)); fe = lin((112, 112, 108))
        for yy, L in ((h - .35, 2.0), ):
            F.cx("madeira", m, -.05, .06, -L / 2, L / 2, yy - .06, yy + .06, "aflrtb"); 
            for e in (-L / 2 + .1, -.25, L / 2 - .1): F.cil("pintura", lin((86, 52, 40)), 0, e, yy + .06, yy + .24, .05, 8, .035)
            for sg in (-1, 1): F.tubo("metal", fe, (0, .0, yy - .6), (0, sg * L * .33, yy - .06), .015, 4)
        for q in range(4): F.cil("pintura", lin((150, 148, 142)), 0, .19, h - 2.35 + q * .22, h - 2.22 + q * .22, .045, 8)
        F.cx("metal", fe, -.03, .03, .1, .16, h - 2.45, h - 1.4, "aflrtb")
        if luz:
            pts = [(0, .1, h - 2.75), (0, .7, h - 2.35), (0, 1.5, h - 2.15), (0, 2.2, h - 2.1)]
            for a, b in zip(pts[:-1], pts[1:]): F.tubo("metal", lin((138, 140, 138)), a, b, .028)
            F.cx("metal", lin((176, 178, 176)), -.13, .13, 2.1, 2.75, h - 2.16, h - 2.04, "aflrt"); F.cx("lampada", lin((255, 226, 178)), -.1, .1, 2.16, 2.7, h - 2.175, h - 2.16, "b")
            q = F.pt(0, 2.4, h - 2.3); self.luzes.append([round(float(v), 2) for v in q])
        if trafo:
            F.cil("metal", lin((142, 146, 142)), .0, -.45, h - 3.5, h - 2.4, .3, 14, .3)
            for q in range(3): F.cil("pintura", lin((90, 54, 42)), -.12 + q * .12, -.45, h - 2.4, h - 2.1, .035, 7)
        # caixas e rolo de fio da internet
        for q in range(k.randint(1, 3)): F.cx("pintura", lin(k.choice([(38, 38, 40), (52, 52, 54), (120, 120, 116)])), -.12, .1, .12, .28, h - 3.9 - q * .4, h - 3.62 - q * .4, "aflrtb")
        for q in range(16):
            a, b = 2 * math.pi * q / 16, 2 * math.pi * (q + 1) / 16; F.tubo("fio", lin((26, 26, 28)), (-.16, math.cos(a) * .27 + .05, h - 4.4 + math.sin(a) * .27), (-.16, math.cos(b) * .27 + .05, h - 4.4 + math.sin(b) * .27), .02, 4)
        self.obst.append([round(float(p[0]), 2), round(float(p[1]), 2), .2, round(float(y), 2)]); return D

    def fio(self, a, b, barriga, r=.011, seg=10, cor=(24, 24, 26)):
        a, b = np.asarray(a, float), np.asarray(b, float); F = Face(self.M, (0, 0), (1, 0), (0, 1), 0.0); ant = a; c = lin(cor)
        for k in range(1, seg + 1):
            t = k / seg; p = a + (b - a) * t - np.array([0, barriga * 4 * t * (1 - t), 0]); F._tubo_mundo("fio", c, ant, p, r, 3); ant = p

    def fiacao(self, P, Q):
        """todos os fios entre dois postes"""
        r = self.rnd
        def w(D, d, y): q = D["p"] + D["n"] * d; return np.array([q[0], D["y"] + y, q[1]])
        for d in (-.9, -.25, .9): self.fio(w(P, d, P["h"] - .12), w(Q, d, Q["h"] - .12), .55 + r.uniform(-.05, .1), .009)
        for k in range(4): self.fio(w(P, .2, P["h"] - 2.28 + k * .22), w(Q, .2, Q["h"] - 2.28 + k * .22), .6 + r.uniform(0, .15), .009)
        for k in range(9):       # telefonia/internet: grossos, tortos e embolados
            y = 5.7 + r.uniform(-.35, .45); self.fio(w(P, .16 + r.uniform(-.03, .05), y), w(Q, .16 + r.uniform(-.03, .05), y + r.uniform(-.12, .12)), .45 + r.uniform(0, .6), r.choice([.008, .01, .013, .02]))

    def ligar(self, F, s, d, h, D, n=2):
        """ramal: do poste da rua ate a casa"""
        q = F.pt(s, d, h)
        for k in range(n): self.fio(D["p"][[0]].tolist() + [D["y"] + D["h"] - 1.9 - k * 1.7] + D["p"][[1]].tolist(), q + np.array([.03 * k, -.12 * k, 0]), .35 + self.rnd.uniform(0, .5), .008, 8)

    # ------------------------------------------------------------ casa simples (fundos)
    def casa(self, F, s0, s1, v0, v1, h, cor, telha=(168, 92, 58), janela=True, mat="pintura", tipo="gable", sub=0.0):
        """caixa com telhado: v = pra dentro do lote"""
        c = lin(cor); r = self.rnd; T = F.tras(0, -v0); D = v1 - v0
        fu = []
        if janela:
            x = s0 + 1.0
            while x < s1 - 1.6: fu.append((x, x + 1.3, h - 1.75, h - .65)); x += 3.1
        T.parede(mat, c, s0, s1, -.5, h, fu, topo=h)
        for f in fu: T.janela(*f, cortina=r.choice([None, (190, 184, 170), (150, 160, 176)]), grade=r.choice([None, (225, 225, 222), (40, 40, 42)]))
        l0, l1 = F.lado(s0, -v0, -1), F.lado(s1, -v0, 1)
        for l in (l0, l1): l.parede(mat, c, 0, D, -.5, h, topo=h)
        F.tras(0, -v1); B = Face(self.M, F.o - F.n * v1, F.a, -F.n, F.base); B.parede(mat, c, s0, s1, -.5, h, topo=h)
        T.cx("cimento", c, s0, s1, -D, 0, -.4, h, "", col=True)
        b = .5
        if tipo == "laje":
            F.cx("cimento", lin((160, 157, 150)), s0 - .1, s1 + .1, -v1 - .1, -v0 + .1, h, h + .14, "aflrt"); return
        meio = (v0 + v1) / 2; sobe = D / 2 * .42
        self.tel(F, s0 - b, s1 + b, -v0 + b, h - b * .42, -meio, h + sobe, telha); self.tel(F, s0 - b, s1 + b, -v1 - b, h - b * .42, -meio, h + sobe, telha)
        for (l, k) in ((l0, -1), (l1, 1)):
            self.M.tri(mat, (l.pt(0, 0, h), l.pt(D, 0, h), l.pt(D / 2, 0, h + sobe)), ((0, -h), (D, -h), (D / 2, -h - sobe)), ((h, sobe), (h, sobe), (h + sobe, 0)), c, l.dir(0, 1, 0))

    def tel(self, F, s0, s1, d0, y0, d1, y1, cor):
        F.agua("telhado" if cor[0] > cor[2] * 1.25 else "fibro", cor, s0, s1, d0, y0, d1, y1)


def recorta(nomes, dentro, saida):
    """tira dos blocos originais o que esta na zona da rua refeita. dentro(tipo, cx, cz) -> True tira"""
    for n in nomes:
        j, b = bloco(n); b = bytearray(b); fora = 0
        for nd in j["nodes"]:
            tipo = nd.get("name", "").split("-")[0].split("_")[0]
            if tipo not in ("Construcoes", "Postes", "Sinalizacao", "Arvores", "ArvoresC"): continue
            pr = j["meshes"][nd["mesh"]]["primitives"]
            # junta os triangulos que se encostam (uma casa, um muro) pra tirar o objeto inteiro
            TT = [le(j, b, p["attributes"]["POSITION"])[le(j, b, p["indices"]).ravel()].reshape(-1, 3, 3) for p in pr]; A = np.concatenate(TT)
            _, inv = np.unique(np.round(A.reshape(-1, 3), 2), axis=0, return_inverse=True); inv = inv.ravel().reshape(-1, 3); pai = np.arange(inv.max() + 1)
            def ach(x):
                while pai[x] != x: pai[x] = pai[pai[x]]; x = pai[x]
                return x
            for t in inv:
                r0 = ach(t[0])
                for q in t[1:]: pai[ach(q)] = r0
            rz = np.array([ach(t[0]) for t in inv]); u, g = np.unique(rz, return_inverse=True); g = g.ravel(); mn = np.full((len(u), 3), 1e9); mx = np.full((len(u), 3), -1e9)
            np.minimum.at(mn, g, A.min(1)); np.maximum.at(mx, g, A.max(1)); c = (mn + mx) / 2
            tira = np.array([dentro(tipo, *c[k], *(mx - mn)[k]) for k in range(len(u))])[g]; i0 = 0
            for p, T in zip(pr, TT):
                t = tira[i0:i0 + len(T)]; i0 += len(T); fora += int(t.sum())
                if not t.any(): continue
                a = j["accessors"][p["indices"]]; v = j["bufferViews"][a["bufferView"]]; I = le(j, b, p["indices"]).reshape(-1, 3)[~t]
                if len(I) == 0: I = np.zeros((1, 3), CT[a["componentType"]])          # nao pode ficar vazio: um triangulo sem area
                o = v.get("byteOffset", 0) + a.get("byteOffset", 0); by = I.astype(CT[a["componentType"]]).tobytes(); b[o:o + len(by)] = by; a["count"] = int(I.size)
        js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * ((-len(js)) % 4)
        with open(os.path.join(saida, n + ".glb"), "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(b))); f.write(struct.pack("<II", len(js), 0x4E4F534A) + js); f.write(struct.pack("<II", len(b), 0x004E4942) + bytes(b))
        print(n, "triangulos tirados:", fora)


def termina(ruas):
    """grava os glb das ruas e o real.json"""
    out = {}
    for R in ruas:
        q = R.eixo((R.x0 + R.x1) / 2); base = dict(centro=[float(q[0]), 0, float(q[1])], raio=(R.x1 - R.x0) / 2, eixo=[float(R.A[0]), float(R.A[1]), float(R.a[0]), float(R.a[1])], meia=R.meia, frente=[R.fs, R.fn], calcadas=R.zonas, luzes=R.luzes, tira=R.tira)
        if R.pai is not None: out[R.nome] = base; continue          # travessa: a malha dela foi junto com a da rua principal
        fio = {k: v for k, v in R.M.m.items() if k == "fio"}; resto = {k: v for k, v in R.M.m.items() if k != "fio"}      # fio nao faz sombra (virava pinta na parede)
        nos = [("Fios", fio)]
        for mat, d in resto.items():        # em pedacos de 40 m: o que esta fora da tela nem e desenhado
            P = np.asarray(d[0])[:, 0 if R.k == 0 else 2].reshape(-1, 3).mean(1); I = ((P - R.x0) // 40).astype(int)
            for i in np.unique(I):
                s = np.repeat(I == i, 3).nonzero()[0]; no = next((q for q in nos if q[0] == f"Real{i}"), None)
                if no is None: no = (f"Real{i}", {}); nos.append(no)
                no[1][mat] = tuple([d[k][q] for q in s] for k in range(5))
        # (29/12) piso de quintal, patio e calcada larga tambem segura o carro e a pessoa (afundava ate 30 cm)
        for mat in ("cimento", "calcada", "calcada2", "paver", "ladrilho", "pedra", "terra", "barro"):
            if mat not in resto: continue
            T = np.asarray(resto[mat][0]).reshape(-1, 3, 3); nn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); ar = np.linalg.norm(nn, axis=1); c = T.mean(1)
            for q in np.nonzero((nn[:, 1] > .7 * ar) & (ar > .3))[0]:
                if .02 < c[q, 1] - chao(c[q, 0], c[q, 2]) < .6: R.M.col += list(T[q])
        t = grava(os.path.join(RAIZ, "mapa_cic/blocos", f"real_{R.nome}.glb"), nos, R.M.col)
        out[R.nome] = dict(base, obst=R.obst, plantas=R.plantas, carros=R.carros, tapa=R.M.tapa)
        print(R.nome, "pedacos:", len(nos) - 1, "triangulos:", t, "colisao:", len(R.M.col) // 3, {k: len(v[0]) // 3 for k, v in R.M.m.items()}, "plantas:", {k: len(v) for k, v in R.plantas.items()})
    json.dump(out, open(os.path.join(RAIZ, "mapa_cic/real.json"), "w"), ensure_ascii=False)


if __name__ == "__main__":
    import ruas_drops, ruas_cid, letreiros
    eu = sys.modules[__name__]; terreno(); ruas, zonas = [], []
    for m in (ruas_drops, ruas_cid):
        r, z = m.fazer(eu); ruas += r; zonas.append(z)
    recorta(["bloco_5_6", "bloco_5_7", "bloco_6_6", "bloco_6_7"], lambda *a: any(z(*a) for z in zonas), os.path.join(RAIZ, "mapa_cic/blocos"))
    termina(ruas); letreiros.grava()
