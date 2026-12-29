"""(28/12) PECAS DAS CASAS REAIS: parede com janela recortada, portao de grade/chapa, porta de enrolar, telhado de barro com
onda de verdade, calcada, guia, poste, fio... Tudo em metros, no lote: s = ao longo da frente, d = pra fora (rua), y = altura.
Usado pelo rua_real.py. Cada vertice leva UV em metros, UV2 = (altura do chao, distancia do topo) pra sujeira, e a cor da tinta."""
import json, math, struct, random
import numpy as np


def lin(rgb):
    c = np.asarray(rgb, float) / 255.0
    return tuple(np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)) + (1.0,)


class Malha:
    """triangulos por material"""
    def __init__(self):
        self.m = {}
        self.col = []          # triangulos so de colisao
        self.tapa = []         # predios inteiros [x, z de 4 cantos, y0, y1]: a placa nao desenha o que esta atras

    def tri(self, mat, p, uv, uv2, cor, n):
        P = [np.asarray(q, float) for q in p]
        nn = np.cross(P[1] - P[0], P[2] - P[0]); L = np.linalg.norm(nn)
        if L < 1e-10: return
        nn /= L
        o = (0, 1, 2)
        if np.dot(nn, n) < 0: o = (0, 2, 1); nn = -nn
        a = self.m.setdefault(mat, ([], [], [], [], []))
        for i in o:
            a[0].append(P[i]); a[1].append(nn); a[2].append(uv[i]); a[3].append(uv2[i]); a[4].append(cor)

    def quad(self, mat, p, uv, uv2, cor, n):
        self.tri(mat, (p[0], p[1], p[2]), (uv[0], uv[1], uv[2]), (uv2[0], uv2[1], uv2[2]), cor, n)
        self.tri(mat, (p[0], p[2], p[3]), (uv[0], uv[2], uv[3]), (uv2[0], uv2[2], uv2[3]), cor, n)

    def suave(self, mat, P, N, UV, UV2, cor):
        """triangulo com normal por vertice"""
        a = self.m.setdefault(mat, ([], [], [], [], []))
        nn = np.cross(np.subtract(P[1], P[0]), np.subtract(P[2], P[0]))
        o = (0, 1, 2) if np.dot(nn, N[0]) >= 0 else (0, 2, 1)
        for i in o:
            a[0].append(np.asarray(P[i], float)); a[1].append(np.asarray(N[i], float)); a[2].append(UV[i]); a[3].append(UV2[i]); a[4].append(cor)

    def colide(self, p):
        self.col += [p[0], p[1], p[2], p[0], p[2], p[3]]


class Face:
    """um plano vertical: comeca em o (x,z), anda na direcao a, 'fora' aponta pra n. base(s) = altura do chao no pe"""
    def __init__(self, M, o, a, n, base, topo=None):
        self.M, self.o, self.a, self.n, self.base = M, np.asarray(o, float), np.asarray(a, float), np.asarray(n, float), base
        self.topo = topo

    def pt(self, s, d, y):
        q = self.o + self.a * s + self.n * d
        return np.array([q[0], self.base + y, q[1]])

    def dir(self, ds, dd, dy):
        q = self.a * ds + self.n * dd
        return np.array([q[0], dy, q[1]])

    def lado(self, s, d, vira):
        """face perpendicular: sai do ponto (s,d) e anda pra DENTRO do lote; 'fora' = vira (+1 pro lado +s, -1 pro -s)"""
        q = self.o + self.a * s + self.n * d
        return Face(self.M, q, -self.n, self.a * vira, self.base, self.topo)

    def tras(self, s, d):
        return Face(self.M, self.o + self.a * s + self.n * d, self.a, self.n, self.base, self.topo)

    # ---------------------------------------------------------------- basico
    def q(self, mat, cor, s0, s1, y0, y1, d=0.0, topo=None, uoff=0.0, giro=0.0, h0=0.0):
        t = self.topo if topo is None else topo
        t = y1 if t is None else t
        p = [self.pt(s0, d, y0), self.pt(s1, d, y0), self.pt(s1, d, y1), self.pt(s0, d, y1)]
        uv = [(s0 + uoff, -y0), (s1 + uoff, -y0), (s1 + uoff, -y1), (s0 + uoff, -y1)]
        if giro:
            c, k = math.cos(giro), math.sin(giro); uv = [(u * c - v * k, u * k + v * c) for u, v in uv]
        u2 = [(max(y0 - h0, 0), max(t - y0, 0)), (max(y0 - h0, 0), max(t - y0, 0)), (max(y1 - h0, 0), max(t - y1, 0)), (max(y1 - h0, 0), max(t - y1, 0))]
        self.M.quad(mat, p, uv, u2, cor, self.dir(0, 1, 0))

    def cx(self, mat, cor, s0, s1, d0, d1, y0, y1, faces="flrtb", col=False):
        """caixa. f=frente(d1) a=atras(d0) l=lado s0 r=lado s1 t=topo b=baixo"""
        P = self.pt; h = lambda y: (max(y, 0), max(y1 - y, 0))
        if "f" in faces: self.M.quad(mat, [P(s0, d1, y0), P(s1, d1, y0), P(s1, d1, y1), P(s0, d1, y1)], [(s0, -y0), (s1, -y0), (s1, -y1), (s0, -y1)], [h(y0), h(y0), h(y1), h(y1)], cor, self.dir(0, 1, 0))
        if "a" in faces: self.M.quad(mat, [P(s0, d0, y0), P(s1, d0, y0), P(s1, d0, y1), P(s0, d0, y1)], [(s0, -y0), (s1, -y0), (s1, -y1), (s0, -y1)], [h(y0), h(y0), h(y1), h(y1)], cor, self.dir(0, -1, 0))
        if "l" in faces: self.M.quad(mat, [P(s0, d0, y0), P(s0, d1, y0), P(s0, d1, y1), P(s0, d0, y1)], [(d0, -y0), (d1, -y0), (d1, -y1), (d0, -y1)], [h(y0), h(y0), h(y1), h(y1)], cor, self.dir(-1, 0, 0))
        if "r" in faces: self.M.quad(mat, [P(s1, d0, y0), P(s1, d1, y0), P(s1, d1, y1), P(s1, d0, y1)], [(d0, -y0), (d1, -y0), (d1, -y1), (d0, -y1)], [h(y0), h(y0), h(y1), h(y1)], cor, self.dir(1, 0, 0))
        if "t" in faces: self.M.quad(mat, [P(s0, d0, y1), P(s1, d0, y1), P(s1, d1, y1), P(s0, d1, y1)], [(s0, d0), (s1, d0), (s1, d1), (s0, d1)], [(9, 0)] * 4, cor, (0, 1, 0))
        if "b" in faces: self.M.quad(mat, [P(s0, d0, y0), P(s1, d0, y0), P(s1, d1, y0), P(s0, d1, y0)], [(s0, d0), (s1, d0), (s1, d1), (s0, d1)], [(9, 9)] * 4, cor, (0, -1, 0))
        if col: self.colide_cx(s0, s1, d0, d1, y0, y1)

    def colide_cx(self, s0, s1, d0, d1, y0, y1):
        P = self.pt
        if s1 - s0 > 4 and d1 - d0 > 4 and y1 > 2.7: self.M.tapa.append([round(float(v), 2) for q in ((s0 + .3, d0 + .3), (s1 - .3, d0 + .3), (s1 - .3, d1 - .4), (s0 + .3, d1 - .4)) for v in P(q[0], q[1], 0)[[0, 2]]] + [round(float(self.base + max(y0, -.3)), 2), round(float(self.base + y1 - .15), 2)])
        for p in ([P(s0, d1, y0), P(s1, d1, y0), P(s1, d1, y1), P(s0, d1, y1)], [P(s1, d0, y0), P(s0, d0, y0), P(s0, d0, y1), P(s1, d0, y1)],
                  [P(s0, d0, y0), P(s0, d1, y0), P(s0, d1, y1), P(s0, d0, y1)], [P(s1, d1, y0), P(s1, d0, y0), P(s1, d0, y1), P(s1, d1, y1)],
                  [P(s0, d1, y1), P(s1, d1, y1), P(s1, d0, y1), P(s0, d0, y1)]):
            self.M.colide(p)

    def parede(self, mat, cor, s0, s1, y0, y1, furos=(), d=0.0, prof=0.13, topo=None, uoff=0.0, fundo=True):
        """parede com buracos (s0,s1,y0,y1): recorta e faz a espessura do vao"""
        S = sorted({s0, s1} | {min(max(v, s0), s1) for f in furos for v in f[:2]}); Y = sorted({y0, y1} | {min(max(v, y0), y1) for f in furos for v in f[2:4]})
        t = y1 if topo is None else topo
        for i in range(len(S) - 1):
            for k in range(len(Y) - 1):
                a, b, c, e = S[i], S[i + 1], Y[k], Y[k + 1]
                if b - a < 1e-4 or e - c < 1e-4: continue
                m, n = (a + b) / 2, (c + e) / 2
                if any(f[0] < m < f[1] and f[2] < n < f[3] for f in furos): continue
                self.q(mat, cor, a, b, c, e, d, t, uoff)
        for f in furos:
            a, b, c, e = f[:4]
            pr = f[4] if len(f) > 4 else prof
            P = self.pt
            for (p, n, L) in (([P(a, d, c), P(a, d - pr, c), P(a, d - pr, e), P(a, d, e)], self.dir(1, 0, 0), 0), ([P(b, d, c), P(b, d - pr, c), P(b, d - pr, e), P(b, d, e)], self.dir(-1, 0, 0), 0)):
                self.M.quad(mat, p, [(0, -c), (pr, -c), (pr, -e), (0, -e)], [(c, t - c), (c, t - c), (e, t - e), (e, t - e)], cor, n)
            self.M.quad(mat, [P(a, d, e), P(b, d, e), P(b, d - pr, e), P(a, d - pr, e)], [(a, 0), (b, 0), (b, pr), (a, pr)], [(9, 9)] * 4, cor, (0, -1, 0))
            self.M.quad(mat, [P(a, d, c), P(b, d, c), P(b, d - pr, c), P(a, d - pr, c)], [(a, 0), (b, 0), (b, pr), (a, pr)], [(9, 0.2)] * 4, cor, (0, 1, 0))

    def cil(self, mat, cor, s, d, y0, y1, r, n=8, r2=None, tampa=True):
        r2 = r if r2 is None else r2
        A = [2 * math.pi * k / n for k in range(n + 1)]
        for k in range(n):
            a, b = A[k], A[k + 1]
            P = [self.pt(s + math.cos(a) * r, d + math.sin(a) * r, y0), self.pt(s + math.cos(b) * r, d + math.sin(b) * r, y0), self.pt(s + math.cos(b) * r2, d + math.sin(b) * r2, y1), self.pt(s + math.cos(a) * r2, d + math.sin(a) * r2, y1)]
            N = [self.dir(math.cos(a), math.sin(a), 0), self.dir(math.cos(b), math.sin(b), 0), self.dir(math.cos(b), math.sin(b), 0), self.dir(math.cos(a), math.sin(a), 0)]
            uv = [(a * r, -y0), (b * r, -y0), (b * r, -y1), (a * r, -y1)]; u2 = [(y0, y1 - y0), (y0, y1 - y0), (y1, 0), (y1, 0)]
            self.M.suave(mat, P[:3], N[:3], uv[:3], u2[:3], cor); self.M.suave(mat, [P[0], P[2], P[3]], [N[0], N[2], N[3]], [uv[0], uv[2], uv[3]], [u2[0], u2[2], u2[3]], cor)
            if tampa: self.M.tri(mat, (self.pt(s, d, y1), P[2], P[3]), ((0, 0), (r, 0), (0, r)), ((9, 0),) * 3, cor, (0, 1, 0))

    def tubo(self, mat, cor, p0, p1, r, n=6):
        """tubo entre dois pontos (s,d,y)"""
        a, b = self.pt(*p0), self.pt(*p1); t = b - a; L = np.linalg.norm(t)
        if L < 1e-6: return
        t /= L; u = np.cross(t, (0, 1, 0) if abs(t[1]) < 0.9 else (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(t, u)
        for k in range(n):
            x, z = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
            n0, n1 = u * math.cos(x) + v * math.sin(x), u * math.cos(z) + v * math.sin(z)
            P = [a + n0 * r, a + n1 * r, b + n1 * r, b + n0 * r]
            uv = [(x * r, 0), (z * r, 0), (z * r, L), (x * r, L)]
            self.M.suave(mat, P[:3], [n0, n1, n1], uv[:3], [(9, 9)] * 3, cor); self.M.suave(mat, [P[0], P[2], P[3]], [n0, n1, n0], [uv[0], uv[2], uv[3]], [(9, 9)] * 3, cor)

    # ---------------------------------------------------------------- janelas e portas
    def janela(self, s0, s1, y0, y1, d=0.0, caix=(225, 225, 222), folhas=2, moldura=None, grade=None, cortina=None, prof=0.1, peitoril=True, meio=False):
        c = lin(caix); e = 0.045; z = d - prof
        self.cx("metal", c, s0, s1, z, z + 0.05, y0, y0 + e, "ft"); self.cx("metal", c, s0, s1, z, z + 0.05, y1 - e, y1, "fb")
        self.cx("metal", c, s0, s0 + e, z, z + 0.05, y0, y1, "fr"); self.cx("metal", c, s1 - e, s1, z, z + 0.05, y0, y1, "fl")
        L = (s1 - s0) / folhas
        for k in range(1, folhas): self.cx("metal", c, s0 + k * L - 0.025, s0 + k * L + 0.025, z, z + 0.045, y0, y1, "flr")
        if meio: self.cx("metal", c, s0, s1, z, z + 0.045, y0 + (y1 - y0) * 0.68, y0 + (y1 - y0) * 0.68 + 0.04, "ftb")
        cor = lin(cortina) if cortina else (0.02, 0.022, 0.025, 1.0)
        cor = cor[:3] + ((1.0 if cortina else 0.0),)
        P = self.pt; w = s1 - s0; h = y1 - y0
        self.M.quad("vidro", [P(s0, z + 0.02, y0), P(s1, z + 0.02, y0), P(s1, z + 0.02, y1), P(s0, z + 0.02, y1)], [(0, 1), (1, 1), (1, 0), (0, 0)], [(w, h)] * 4, cor, self.dir(0, 1, 0))
        if moldura is not None:
            m = lin(moldura); g = 0.12
            for a in ((s0 - g, s1 + g, y1, y1 + g), (s0 - g, s1 + g, y0 - g, y0), (s0 - g, s0, y0, y1), (s1, s1 + g, y0, y1)): self.cx("pintura", m, a[0], a[1], d, d + 0.035, a[2], a[3], "flrtb")
        elif peitoril: self.cx("cimento", lin((170, 168, 160)), s0 - 0.06, s1 + 0.06, d - prof, d + 0.05, y0 - 0.04, y0, "flrtb")
        if grade: self.grade(s0 + 0.01, s1 - 0.01, y0 + 0.01, y1 - 0.01, grade, d + 0.015, esp=0.12, desenho=True)

    def grade(self, s0, s1, y0, y1, cor, d=0.0, esp=0.11, b=0.018, quadro=True, travessas=(), desenho=False, pontas=False, mat="metal"):
        c = lin(cor); q = 0.035
        if quadro:
            self.cx(mat, c, s0, s1, d - 0.02, d + 0.02, y0, y0 + q, "aftb"); self.cx(mat, c, s0, s1, d - 0.02, d + 0.02, y1 - q, y1, "aftb")
            self.cx(mat, c, s0, s0 + q, d - 0.02, d + 0.02, y0, y1, "aflr"); self.cx(mat, c, s1 - q, s1, d - 0.02, d + 0.02, y0, y1, "aflr")
        for t in travessas: self.cx(mat, c, s0, s1, d - 0.012, d + 0.016, y0 + (y1 - y0) * t - 0.014, y0 + (y1 - y0) * t + 0.014, "aftb")
        n = max(1, int(round((s1 - s0) / esp)))
        for k in range(1, n):
            x = s0 + (s1 - s0) * k / n
            self.cx(mat, c, x - b / 2, x + b / 2, d - b / 2, d + b / 2, y0, y1 + (0.12 if pontas else 0), "aflr")
        if desenho:
            m = (y0 + y1) / 2
            self.cx(mat, c, s0, s1, d, d + 0.012, m - 0.008, m + 0.008, "aftb")
            for k in range(1, n, 2):
                x = s0 + (s1 - s0) * k / n
                self.cx(mat, c, x - 0.05, x + 0.05, d + 0.002, d + 0.014, m - 0.05, m - 0.036, "aftb"); self.cx(mat, c, x - 0.05, x + 0.05, d + 0.002, d + 0.014, m + 0.036, m + 0.05, "aftb")

    def portao_grade(self, s0, s1, y1, cor, d=-0.05, y0=0.06, esp=0.11, b=0.022, travessas=(0.33, 0.66), chapa=0.0, folhas=1, pontas=False):
        L = (s1 - s0) / folhas
        for k in range(folhas):
            a, e = s0 + k * L + 0.01, s0 + (k + 1) * L - 0.01
            self.grade(a, e, y0, y1, cor, d, esp, b, True, travessas, pontas=pontas)
            if chapa: self.q("chapa", lin(cor), a, e, y0, y0 + (y1 - y0) * chapa, d + 0.005)
        self.M.colide([self.pt(s0, d, -0.2), self.pt(s1, d, -0.2), self.pt(s1, d, y1), self.pt(s0, d, y1)])

    def portao_chapa(self, s0, s1, y1, cor, d=-0.05, y0=0.05, giro=0.0, quadro=0.05, faixa=None):
        c = lin(cor)
        self.q("chapa", c, s0 + quadro, s1 - quadro, y0 + quadro, y1 - quadro, d, y1, giro=giro)
        for a in ((s0, s1, y0, y0 + quadro), (s0, s1, y1 - quadro, y1), (s0, s0 + quadro, y0, y1), (s1 - quadro, s1, y0, y1)): self.cx("metal", c, a[0], a[1], d - 0.01, d + 0.025, a[2], a[3], "flrtb")
        self.M.colide([self.pt(s0, d, -0.2), self.pt(s1, d, -0.2), self.pt(s1, d, y1), self.pt(s0, d, y1)])

    def enrolar(self, s0, s1, y1, cor, d=-0.12, y0=0.0):
        self.q("enrolar", lin(cor), s0, s1, y0, y1, d, y1)
        for a in ((s0, s0 + 0.06), (s1 - 0.06, s1)): self.cx("metal", lin((120, 120, 118)), a[0], a[1], d, d + 0.05, y0, y1, "flr")
        self.cx("metal", lin((110, 110, 108)), s0, s1, d, d + 0.03, y0, y0 + 0.09, "ft")
        self.M.colide([self.pt(s0, d, -0.2), self.pt(s1, d, -0.2), self.pt(s1, d, y1), self.pt(s0, d, y1)])

    # ---------------------------------------------------------------- telhados
    def telha(self, s0, s1, d0, y0, d1, y1, cor, rnd, onda=0.21, amp=0.036, fiada=0.36, mat="telha", forro=None, beira=0.0):
        """agua de telha de barro com onda de verdade: do beiral (d0,y0) ate a cumeeira (d1,y1)"""
        L = math.hypot(d1 - d0, y1 - y0); td, ty = (d1 - d0) / L, (y1 - y0) / L
        nd, ny = -ty, td
        if ny < 0: nd, ny = -nd, -ny
        nc = max(1, int(round((s1 - s0) / onda))); nf = max(1, int(round(L / fiada))); w = (s1 - s0) / nc
        perfil = [(0.0, 0.0), (0.18, 0.75), (0.36, 1.0), (0.54, 0.75), (0.72, 0.0), (0.86, -0.28), (1.0, 0.0)]
        def P(s, l, a): return self.pt(s, d0 + td * l + nd * a, y0 + ty * l + ny * a)
        for f in range(nf):
            l0, l1 = f * L / nf, (f + 1) * L / nf + (0.03 if f < nf - 1 else 0)
            for c in range(nc):
                k = 1 + rnd.gauss(0, 0.10); g = rnd.gauss(0, 0.03)
                cc = lin([min(255, max(0, v * k)) for v in (cor[0], cor[1] * (1 + g), cor[2] * (1 + g))])
                for i in range(len(perfil) - 1):
                    a, b = perfil[i], perfil[i + 1]
                    x0, x1 = s0 + (c + a[0]) * w, s0 + (c + b[0]) * w
                    sobe = 0.018
                    p = [P(x0, l0, a[1] * amp + sobe), P(x1, l0, b[1] * amp + sobe), P(x1, l1, b[1] * amp), P(x0, l1, a[1] * amp)]
                    def nv(j):
                        j0, j1 = max(j - 1, 0), min(j + 1, len(perfil) - 1)
                        dx = (perfil[j1][0] - perfil[j0][0]) * w; da = (perfil[j1][1] - perfil[j0][1]) * amp
                        q = self.dir(-da / dx, 0, 0) + self.dir(0, nd, ny); return q / np.linalg.norm(q)
                    n0, n1 = nv(i), nv(i + 1)
                    uv = [(x0, l0), (x1, l0), (x1, l1), (x0, l1)]
                    self.M.suave(mat, p[:3], [n0, n1, n1], uv[:3], [(9, 9)] * 3, cc); self.M.suave(mat, [p[0], p[2], p[3]], [n0, n1, n0], [uv[0], uv[2], uv[3]], [(9, 9)] * 3, cc)
                    # bico da telha (a boca que aparece no beiral e em cada fiada)
                    self.M.quad(mat, [P(x0, l0, a[1] * amp - 0.012), P(x1, l0, b[1] * amp - 0.012), P(x1, l0, b[1] * amp + sobe), P(x0, l0, a[1] * amp + sobe)], [(x0, 0), (x1, 0), (x1, .03), (x0, .03)], [(9, 9)] * 4, tuple(v * 0.7 for v in cc[:3]) + (1.0,), self.dir(0, -td, -ty))
        if forro is not None:
            cf = lin(forro); Q = [self.pt(s0, d0, y0 - 0.03), self.pt(s1, d0, y0 - 0.03), self.pt(s1, d1, y1 - 0.03), self.pt(s0, d1, y1 - 0.03)]
            self.M.quad("madeira", Q, [(s0, 0), (s1, 0), (s1, L), (s0, L)], [(9, 9)] * 4, cf, (0, -1, 0))

    def agua(self, mat, cor, s0, s1, d0, y0, d1, y1, forro=(120, 116, 108), esp=0.05):
        """agua de telhado lisa (fibrocimento/metal: a onda vem da textura)"""
        L = math.hypot(d1 - d0, y1 - y0); P = self.pt; n = self.dir(0, -(y1 - y0) / L, abs(d1 - d0) / L)
        if d1 > d0: n = self.dir(0, -(y1 - y0) / L, abs(d1 - d0) / L)
        self.M.quad(mat, [P(s0, d0, y0), P(s1, d0, y0), P(s1, d1, y1), P(s0, d1, y1)], [(s0, 0), (s1, 0), (s1, L), (s0, L)], [(9, 9)] * 4, lin(cor), (n[0], abs(n[1]) + 0.2, n[2]))
        c = lin(forro)
        self.M.quad("pintura", [P(s0, d0, y0 - esp), P(s1, d0, y0 - esp), P(s1, d1, y1 - esp), P(s0, d1, y1 - esp)], [(s0, 0), (s1, 0), (s1, L), (s0, L)], [(9, 9)] * 4, c, (0, -1, 0))
        for (a, b, e, f) in ((s0, s1, d0, y0), (s0, s1, d1, y1)):
            self.M.quad("pintura", [P(a, e, f - esp), P(b, e, f - esp), P(b, e, f), P(a, e, f)], [(a, 0), (b, 0), (b, esp), (a, esp)], [(9, 9)] * 4, c, self.dir(0, 1 if e == max(d0, d1) else -1, 0))
        for (s, k) in ((s0, -1), (s1, 1)):
            self.M.quad("pintura", [P(s, d0, y0 - esp), P(s, d1, y1 - esp), P(s, d1, y1), P(s, d0, y0)], [(0, 0), (L, 0), (L, esp), (0, esp)], [(9, 9)] * 4, c, self.dir(k, 0, 0))

    # ---------------------------------------------------------------- miudezas
    def calha(self, s0, s1, d, y, cor=(150, 152, 150)):
        self.cx("metal", lin(cor), s0, s1, d, d + 0.12, y - 0.12, y, "flrb")

    def descida(self, s, d, y0, y1, cor=(215, 212, 205), r=0.04):
        self.cil("pintura", lin(cor), s, d + r + 0.01, y0, y1, r, 8)

    def caixa_dagua(self, s, d, y, cor=(70, 105, 150), r=0.72, h=0.9):
        self.cil("pintura", lin(cor), s, d, y, y + h, r * 0.86, 16, r); self.cil("pintura", lin([v * .92 for v in cor]), s, d, y + h, y + h + 0.16, r * 1.04, 16, r * 0.45)

    def antena(self, s, d, y, h=1.7, giro=0.5):
        c = lin((150, 150, 148)); self.tubo("metal", c, (s, d, y), (s, d, y + h), 0.016)
        cs, sn = math.cos(giro), math.sin(giro); self.tubo("metal", c, (s - cs * .7, d - sn * .7, y + h - .1), (s + cs * .7, d + sn * .7, y + h - .1), 0.01, 5)
        for k in range(9):
            t = -.65 + k * .16; w = .34 - k * .022
            self.tubo("metal", c, (s + cs * t + sn * w, d + sn * t - cs * w, y + h - .1), (s + cs * t - sn * w, d + sn * t + cs * w, y + h - .1), 0.005, 4)

    def parabolica(self, s, d, y, r=0.42):
        """antena parabolica pequena virada pra rua e pra cima"""
        eixo = self.dir(0.35, 0.65, 0.68); eixo = eixo / np.linalg.norm(eixo); u = np.cross(eixo, (0, 1, 0)); u /= np.linalg.norm(u); v = np.cross(u, eixo); c0 = self.pt(s, d, y)
        an = 18; an_r = 4; cor = lin((206, 206, 202))
        def pt(i, k): rr = r * i / an_r; a = 2 * math.pi * k / an; return c0 + u * math.cos(a) * rr + v * math.sin(a) * rr + eixo * (0.32 * rr * rr / r)
        for i in range(an_r):
            for k in range(an):
                p = [pt(i, k), pt(i + 1, k), pt(i + 1, k + 1), pt(i, k + 1)]
                for sg in (1, -1): self.M.quad("pintura", p, [(0, 0), (.1, 0), (.1, .1), (0, .1)], [(3, 3)] * 4, cor, eixo * sg)
        q = c0 + eixo * r * 0.95; b = c0 - v * r * 0.9 + eixo * 0.25
        self._tubo_mundo("metal", lin((140, 140, 140)), b, q, 0.01); self._tubo_mundo("metal", lin((120, 120, 120)), q - eixo * .06, q + eixo * .04, 0.03)
        self._tubo_mundo("metal", lin((130, 130, 130)), c0, c0 - eixo * 0.18 - np.array([0, .25, 0]), 0.02)

    def _tubo_mundo(self, mat, cor, a, b, r, n=6):
        F = Face(self.M, (0, 0), (1, 0), (0, 1), 0.0); F.tubo(mat, cor, (a[0], a[2], a[1]), (b[0], b[2], b[1]), r, n)

    def medidor(self, s, y, d=0.0, n=1):
        for k in range(n):
            a = s + k * 0.34
            self.cx("metal", lin((168, 172, 170)), a, a + 0.3, d, d + 0.09, y, y + 0.42, "flrtb"); self.cx("metal", lin((60, 66, 70)), a + 0.07, a + 0.23, d + 0.09, d + 0.1, y + 0.2, y + 0.34, "flrtb")

    def interfone(self, s, y=1.35, d=0.0):
        self.cx("metal", lin((225, 225, 222)), s, s + 0.11, d, d + 0.04, y, y + 0.2, "flrtb"); self.cx("metal", lin((50, 52, 55)), s + .025, s + .085, d + .04, d + .045, y + .1, y + .17, "f")

    def lixeira(self, s, d, cor=(96, 92, 84), h=1.05, inclina=0.0):
        """cesto de lixo de ferro no pe, igual o da frente das casas"""
        c = lin(cor); self.tubo("metal", c, (s, d, 0), (s + inclina, d, h), 0.024)
        a, b = s - .42 + inclina, s + .42 + inclina
        for y in (h, h + 0.22):
            for (p, q) in (((a, d - .18, y), (b, d - .18, y)), ((a, d + .18, y), (b, d + .18, y)), ((a, d - .18, y), (a, d + .18, y)), ((b, d - .18, y), (b, d + .18, y))): self.tubo("metal", c, p, q, 0.008, 4)
        for k in range(10):
            x = a + (b - a) * k / 9
            for e in (-.18, .18): self.tubo("metal", c, (x, d + e, h), (x, d + e, h + .22), 0.004, 4)
        for k in range(5): self.tubo("metal", c, (a, d - .18 + .09 * k, h), (b, d - .18 + .09 * k, h), 0.005, 4)

    def postinho(self, s, d, h=6.2, cor=(150, 146, 138), lado=0.13):
        """poste particular da entrada de luz"""
        self.cx("cimento", lin(cor), s - lado / 2, s + lado / 2, d - lado / 2, d + lado / 2, -0.3, h, "aflrt")
        self.cx("metal", lin((120, 122, 120)), s - .1, s + .1, d - .1, d + .1, h - .35, h - .3, "aflrtb")
        for k in range(3): self.cil("pintura", lin((90, 60, 46)), s + .1, d - .06 + .06 * k, h - .34, h - .22, .024, 6)

    def rufo(self, s0, s1, d0, d1, y, cor=(150, 150, 146)):
        self.cx("cimento", lin(cor), s0, s1, d0, d1, y, y + 0.05, "aflrtb")

    def ferros(self, s, d, y, n=4):
        """espera de ferro de coluna (laje que vai subir mais um andar)"""
        for k in range(n):
            a, b = (-.06 if k % 2 else .06), (-.06 if k < 2 else .06); self.tubo("metal", lin((110, 62, 40)), (s + a, d + b, y), (s + a * 1.6, d + b * 1.3, y + .75 + .1 * k), .006, 4)

    def ar(self, s, y, d=0.0):
        self.cx("metal", lin((222, 222, 216)), s, s + .78, d + .08, d + .36, y, y + .54, "aflrtb"); self.cil_frente("metal", lin((60, 62, 64)), s + .3, y + .27, d + .365, .2)
        for k in (.1, .62): self.cx("metal", lin((140, 140, 138)), s + k, s + k + .04, d, d + .38, y - .05, y, "flrtb")

    def cil_frente(self, mat, cor, s, y, d, r, n=16):
        for k in range(n):
            a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
            self.M.tri(mat, (self.pt(s, d, y), self.pt(s + math.cos(a) * r, d, y + math.sin(a) * r), self.pt(s + math.cos(b) * r, d, y + math.sin(b) * r)), ((0, 0), (.1, 0), (0, .1)), ((3, 3),) * 3, cor, self.dir(0, 1, 0))


# -------------------------------------------------------------------- gravador
def grava(path, nos, colisao=None):
    """nos: [(nome, {material: (P,N,UV,UV2,C)})]"""
    partes, views, acc, off = [], [], [], 0
    def add(arr, comp, tipo, alvo, mm=False, norm=False):
        nonlocal off
        b = arr.tobytes(); pad = (-len(b)) % 4; partes.append(b + b"\0" * pad)
        views.append({"buffer": 0, "byteOffset": off, "byteLength": len(b), "target": alvo}); off += len(b) + pad
        a = {"bufferView": len(views) - 1, "componentType": comp, "count": int(arr.shape[0]), "type": tipo}
        if norm: a["normalized"] = True
        if mm: a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
        acc.append(a); return len(acc) - 1
    mats, mi, meshes, gn, tot = [], {}, [], [], 0
    for nome, d in nos:
        pr = []
        for m, (P, N, UV, UV2, C) in d.items():
            P, N, UV, UV2, C = (np.asarray(x, np.float32) for x in (P, N, UV, UV2, C))
            if len(P) == 0: continue
            chave = np.concatenate([np.round(P, 3), np.round(N, 2), np.round(UV, 3), np.round(UV2, 2), np.round(C, 3)], 1)
            _, pri, inv = np.unique(chave, axis=0, return_index=True, return_inverse=True); inv = inv.ravel().astype(np.uint32); tot += len(inv) // 3
            if m not in mi:
                mi[m] = len(mats); mats.append({"name": m, "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 0.9}})
            at = {"POSITION": add(P[pri], 5126, "VEC3", 34962, True), "NORMAL": add(N[pri], 5126, "VEC3", 34962), "TEXCOORD_0": add(UV[pri], 5126, "VEC2", 34962), "TEXCOORD_1": add(UV2[pri], 5126, "VEC2", 34962),
                  "COLOR_0": add(np.clip(np.round(C[pri] * 65535), 0, 65535).astype(np.uint16), 5123, "VEC4", 34962, norm=True)}
            pr.append({"attributes": at, "indices": add(inv, 5125, "SCALAR", 34963), "material": mi[m]})
        meshes.append({"name": nome, "primitives": pr}); gn.append({"name": nome, "mesh": len(meshes) - 1})
    if colisao is not None and len(colisao):
        P = np.asarray(colisao, np.float32); u, inv = np.unique(np.round(P, 3), axis=0, return_inverse=True)
        meshes.append({"name": "Colisao", "primitives": [{"attributes": {"POSITION": add(u.astype(np.float32), 5126, "VEC3", 34962, True)}, "indices": add(inv.ravel().astype(np.uint32), 5125, "SCALAR", 34963)}]}); gn.append({"name": "Colisao-colonly", "mesh": len(meshes) - 1})
    g = {"asset": {"version": "2.0", "generator": "Drops Garage rua_real"}, "scene": 0, "scenes": [{"nodes": list(range(len(gn)))}], "nodes": gn, "meshes": meshes, "materials": mats, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": off}]}
    js = json.dumps(g, separators=(",", ":")).encode(); js += b" " * ((-len(js)) % 4); bb = b"".join(partes)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(bb))); f.write(struct.pack("<II", len(js), 0x4E4F534A) + js); f.write(struct.pack("<II", len(bb), 0x004E4942) + bb)
    return tot
