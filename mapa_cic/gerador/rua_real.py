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


BLOCOS = {}
def bloco(n):
    if n not in BLOCOS: BLOCOS[n] = abre(original(f"blocos/{n}.glb"))
    return BLOCOS[n]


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
    def __init__(self, nome, A, B, meia=3.5, frente_s=5.74, frente_n=5.9, sem=11):
        self.nome, self.M, self.rnd = nome, Malha(), random.Random(sem)
        self.A, self.B = np.array(A, float), np.array(B, float); d = self.B - self.A; self.a = d / np.linalg.norm(d)
        self.ns = np.array([self.a[1], -self.a[0]])      # normal das casas do sul (olham pro norte)
        self.nn = -self.ns; self.meia, self.fs, self.fn = meia, frente_s, frente_n
        self.obst, self.luzes, self.zonas, self.postes, self.entradas = [], [], [], [], []
        self.carros = []           # estacionados: [id, x, y, z, giro, tombo, subida, cor]
        self.plantas = {}          # tipo -> [[x, y, z, giro, escala]]

    def eixo(self, x):
        return self.A + self.a * (x - self.A[0]) / self.a[0]

    def lote(self, x0, x1, lado, topo=None, sobe=0.0):
        n, f = (self.ns, self.fs) if lado == "S" else (self.nn, self.fn)
        o = self.eixo(x0) - n * f; L = (x1 - x0) / self.a[0]
        b = max(chao(*(o + self.a * s)) for s in np.linspace(0, L, 5)) + 0.085 + sobe
        F = Face(self.M, o, self.a, n, b, topo); F.L = L; F.lado_rua = lado; F.x0 = x0; return F

    # ------------------------------------------------------------ calcada e guia
    def calcada(self, x0, x1, lado, mat="calcada", cor=(176, 172, 162), rebaixo=(), junta=1.6, ate=None):
        n, f = (self.ns, self.fs) if lado == "S" else (self.nn, self.fn); r = self.rnd; f = ate or f
        larg = f - self.meia; o = self.eixo(x0) - n * f; L = (x1 - x0) / self.a[0]; g = 0.14
        def baixa(s):
            v = 0.0
            for a, b in rebaixo: v = max(v, min(1, max(0, min(s - a + .45, b - s + .45) / .45)))
            return v
        ns = max(2, int(round(L / 0.4))); tilt = {}
        def H(s, t):
            """t: 0 na guia, 1 no muro"""
            k = int(s / junta); 
            if k not in tilt: tilt[k] = (r.gauss(0, .006), r.gauss(0, .007))
            alto = 0.085 + tilt[k][0] + tilt[k][1] * (t - .5); b = baixa(s)
            return alto * (1 - b) + b * (0.02 + (alto - 0.02) * min(1, t / 0.5))
        T = [0, .12, .3, .55, .8, 1.0]
        def P(s, t):
            q = o + self.a * s + n * (larg - g) * (1 - t); return np.array([q[0], chao(*q) + H(s, t), q[1]])
        c = lin(cor)
        for i in range(ns):
            s0, s1 = L * i / ns, L * (i + 1) / ns
            for k in range(len(T) - 1):
                t0, t1 = T[k], T[k + 1]; p = [P(s0 + 1e-4, t0), P(s1 - 1e-4, t0), P(s1 - 1e-4, t1), P(s0 + 1e-4, t1)]; w = larg - g
                h = lambda t: (0.05 + min(t * w * .8, (1 - t) * w), 9.0)
                self.M.quad(mat, p, [(x0 + s0, t0 * w), (x0 + s1, t0 * w), (x0 + s1, t1 * w), (x0 + s0, t1 * w)], [h(t0), h(t0), h(t1), h(t1)], c, (0, 1, 0)); self.M.colide(p)
        if mat in ("calcada", "calcada2"):      # junta de dilatacao com terra
            s = junta
            while s < L - .3:
                w = 0.008; p = [P(s - w, 0), P(s + w, 0), P(s + w, 1), P(s - w, 1)]
                for q in p: q[1] += 0.004
                m = [P(s - w, .3), P(s + w, .3)]
                for t0, t1 in zip(T[:-1], T[1:]):
                    p = [P(s - w, t0), P(s + w, t0), P(s + w, t1), P(s - w, t1)]
                    for q in p: q[1] += 0.0035
                    self.M.quad("terra", p, [(0, 0), (.03, 0), (.03, .5), (0, .5)], [(3, 9)] * 4, lin((116, 108, 92)), (0, 1, 0))
                s += junta
        # guia de concreto, pedra por pedra, e a sarjeta
        s = 0.0; oc = self.eixo(x0) - n * (self.meia + g)
        while s < L - 0.02:
            e = min(s + 0.98 + r.uniform(-.02, .02), L); b0, b1 = baixa(s), baixa(e); k = r.uniform(.82, 1.06); cg = lin([v * k for v in (168, 165, 156)])
            q0, q1 = oc + self.a * (s + .006), oc + self.a * (e - .006); y0, y1 = chao(*(q0 + n * g)), chao(*(q1 + n * g)); t = r.gauss(0, .004)
            h0, h1 = .1 * (1 - b0) + .03 * b0 + t, .1 * (1 - b1) + .03 * b1 + t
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
        self.zonas.append([round(float(v), 2) for v in (x0, x1)] + [lado])
        # mato: na quina da guia com o asfalto, no pe do muro e, na calcada de terra, por tudo
        def poe(s, t, tipos, e0, e1):
            q = P(min(max(s, 0), L), min(max(t, 0), 1)); d = .0
            self.planta(r.choice(tipos), q[0], q[1] - .005, q[2], r.uniform(e0, e1))
        bruto = {"calcada": .35, "calcada2": 1.0, "terra": 1.3, "paver": .15, "ladrilho": .08}.get(mat, .3); s = 0
        while s < L:
            if baixa(s) < .5:
                if r.random() < bruto * .8:
                    q = o + self.a * s + n * (larg + .03); 
                    for _ in range(r.randint(1, 3)): self.planta(r.choice(["capim_a", "capim_b", "capim_c", "capim_c"]), q[0] + r.uniform(-.25, .25), chao(*q) - .005, q[1] + r.uniform(-.03, .05) * n[1], r.uniform(.6, 1.25))
                if r.random() < bruto * .7: poe(s + r.uniform(-.3, .3), .985, ["capim_a", "capim_c", "capim_e", "capim_b"] + (["lingua_d"] if mat != "calcada" else []), .6, 1.3)
            s += .55
        if mat in ("terra", "calcada2"):
            for _ in range(int(L * larg * (2.6 if mat == "terra" else 1.1))): poe(r.uniform(0, L), r.random() ** .8, ["capim_a", "capim_a", "capim_b", "capim_c", "capim_d", "lingua_c", "lingua_e", "capim_e"], .6, 1.35)

    def carro(self, ident, x, lado, cor, desl=3.4):
        """estacionado como na rua de verdade: duas rodas em cima da calcada"""
        n = self.nn if lado == "S" else self.ns; c = self.eixo(x) + n * desl; f = self.a if lado == "S" else -self.a
        y = chao(*(c - n * .7)), chao(*(c + n * .7)) + (.085 if desl > 3.0 else 0); g = math.atan2(f[0], f[1]); s = math.asin((chao(*(c + f * 1.2)) - chao(*(c - f * 1.2))) / 2.4)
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
                p = [H[i, j], H[i + 1, j], H[i + 1, j + 1], H[i, j + 1]]; k = r.uniform(.72, 1.15)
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
        n = self.ns if lado == "S" else self.nn; p = self.eixo(x) - n * (self.meia + .42 if desl is None else desl) if existe is None else np.array(existe[:2], float)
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
        fio = {k: v for k, v in R.M.m.items() if k == "fio"}; resto = {k: v for k, v in R.M.m.items() if k != "fio"}      # fio nao faz sombra (virava pinta na parede)
        t = grava(os.path.join(RAIZ, "mapa_cic/blocos", f"real_{R.nome}.glb"), [("Real", resto), ("Fios", fio)], R.M.col); q = R.eixo((R.x0 + R.x1) / 2)
        out[R.nome] = dict(centro=[float(q[0]), 0, float(q[1])], raio=(R.x1 - R.x0) / 2, eixo=[float(R.A[0]), float(R.A[1]), float(R.a[0]), float(R.a[1])], meia=R.meia, frente=[R.fs, R.fn], calcadas=R.zonas, obst=R.obst, luzes=R.luzes, tira=R.tira, plantas=R.plantas, carros=R.carros)
        print(R.nome, "triangulos:", t, "colisao:", len(R.M.col) // 3, {k: len(v[0]) // 3 for k, v in R.M.m.items()}, "plantas:", {k: len(v) for k, v in R.plantas.items()})
    json.dump(out, open(os.path.join(RAIZ, "mapa_cic/real.json"), "w"), ensure_ascii=False)


if __name__ == "__main__":
    import ruas_drops
    termina(ruas_drops.fazer(sys.modules[__name__]))
    import letreiros
    letreiros.grava(ruas_drops.PLACAS)
