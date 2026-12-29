"""(29/12) PREDIO DE COMERCIO de bairro, andar por andar: terreo com porta de enrolar/vidro/loja aberta com mercadoria,
andar de cima com varanda, sacada ou janela, testeira, toldo, telhado; e as coisas de calcada (cavalete, cadeira, orelhao...).
Usado pelo ruas_cid.py. Medidas em metros no lote: s = ao longo da frente (0 = ponta norte), d = pra rua, y = altura."""
import math
import numpy as np
from pecas_reais import Face, lin
from ruas_drops import interior, soleira, piso, balaustre, placa, muro, pilares, pilha_tijolo, BR, PR, AL, CIM
import letreiros as LT

BARRO, FIBRO, ESC = (176, 100, 66), (150, 148, 142), (52, 54, 58)
CORES = [(196, 40, 36), (230, 180, 40), (36, 92, 160), (40, 130, 70), (236, 232, 222), (240, 130, 40), (120, 50, 120), (90, 60, 44), (24, 26, 30), (214, 80, 120), (60, 160, 180), (180, 170, 150)]
FRUTA = [(206, 40, 30), (236, 140, 30), (240, 204, 60), (70, 140, 50), (120, 170, 60), (130, 50, 90), (180, 130, 80), (214, 90, 40)]


def guarda(F, tipo, cor, s0, s1, y, h=.95, d=0.0):
    """parapeito da varanda"""
    c = lin(cor)
    if s1 - s0 < .15: return
    if tipo == "balaustre": balaustre(F, s0, s1, y, h, cor, d)
    elif tipo == "grade": F.grade(s0, s1, y + .06, y + h, cor, d=d, esp=.115, b=.018)
    elif tipo == "ondas":        # ferro torcido barrigudo
        F.cx("metal", c, s0, s1, d - .02, d + .02, y + h - .04, y + h, "aflrtb"); F.cx("metal", c, s0, s1, d - .02, d + .02, y + .06, y + .1, "aflrtb"); n = max(2, int((s1 - s0) / .13))
        for i in range(n + 1):
            x = s0 + (s1 - s0) * i / n; q = [(x, d + b, y + .08 + (h - .1) * t) for t, b in ((0, 0), (.2, .11), (.45, .13), (.7, .03), (1, 0))]
            for a, b in zip(q[:-1], q[1:]): F.tubo("metal", c, a, b, .008, 4)
    elif tipo == "vidro":
        F.cx("metal", lin((176, 180, 182)), s0, s1, d - .025, d + .025, y + h - .04, y + h, "aflrtb"); n = max(1, round((s1 - s0) / 1.3))
        for i in range(n + 1): x = s0 + (s1 - s0) * i / n; F.cx("metal", lin((176, 180, 182)), x - .02, x + .02, d - .02, d + .02, y, y + h, "aflr")
        for sg in (1, -1): F.M.quad("vidro", [F.pt(s0, d + .004 * sg, y + .1), F.pt(s1, d + .004 * sg, y + .1), F.pt(s1, d + .004 * sg, y + h - .06), F.pt(s0, d + .004 * sg, y + h - .06)], [(0, 1), (1, 1), (1, 0), (0, 0)], [(s1 - s0, h)] * 4, (.05, .07, .075, 0), F.dir(0, sg, 0))
    elif tipo == "chapa":
        F.cx("chapa", c, s0, s1, d - .03, d, y + .05, y + h, "aflrtb")
    elif tipo == "muro":
        F.cx("grafiato", c, s0, s1, d - .14, d, y, y + h, "aflrtb"); F.cx("cimento", lin([min(255, v * 1.06) for v in cor]), s0 - .03, s1 + .03, d - .17, d + .03, y + h, y + h + .05, "aflrtb")


class Loja:
    """um predio: chame terreo(), andar() quantos quiser e fecha()"""
    def __init__(s, r, u0, u1, lado, cor, prof=11.0, mat="grafiato", lat=None, recuo=0.0):
        s.r, s.k, s.u0, s.u1, s.lado = r, r.rnd, u0, u1, lado; s.F = r.lote(u0, u1, lado, recuo=recuo); s.L = s.F.L; s.cor, s.mat, s.prof = cor, mat, prof
        s.lat = lat or tuple(v * .92 for v in cor); s.y = 0.0; s.dt = 0.0; s.dentro = []; s.vistas = {"a": [], "b": []}
        s.F.topo = 7.0

    # ------------------------------------------------------------ paredes do lado e de tras
    def _lados(s, y0, y1, d, base=None):
        F = s.F
        for q, p, v in (("a", 0, -1), ("b", s.L, 1)):
            l = F.lado(p, d, v); fu = [w for w in s.vistas[q] if y0 - .01 <= w[2] and w[3] <= y1 + .01]; fu = [(w[0] + d, w[1] + d, w[2], w[3]) for w in fu]
            if base and y0 <= 0: l.parede(s.mat, lin(base[0]), 0, s.prof + d, y0, base[1], [w for w in fu if w[2] < base[1]], topo=y1); l.parede(s.mat, lin(s.lat), 0, s.prof + d, base[1], y1, [w for w in fu if w[2] >= base[1]], topo=y1)
            else: l.parede(s.mat, lin(s.lat), 0, s.prof + d, y0, y1, fu, topo=y1)
            for w, o in zip(fu, [w for w in s.vistas[q] if y0 - .01 <= w[2] and w[3] <= y1 + .01]): l.janela(w[0], w[1], w[2], w[3], caix=o[4] if len(o) > 4 else (214, 214, 210), cortina=s.k.choice([None, (182, 176, 160), (160, 166, 176)]), grade=o[5] if len(o) > 5 else None)
        B = Face(F.M, F.o - F.n * s.prof, F.a, -F.n, F.base, y1); B.parede("cimento", lin([v * .9 for v in s.lat]), 0, s.L, y0, y1, topo=y1)

    # ------------------------------------------------------------ terreo
    def terreo(s, vaos, h=3.2, cor=None, mat=None, base=None, fundo=6.0, lat_base=None, dcor=(196, 192, 180)):
        """vaos: (tipo, s0, s1, altura, cor, extra). tipos: enrolar, meia, vidro, grade, porta, aberta, janela, vao"""
        F, L = s.F, s.L; c = lin(cor or s.cor); mat = mat or s.mat; fu = []
        for v in vaos: fu.append((v[1], v[2], v[5], v[3]) if v[0] == "janela" else (v[1], v[2], 0, v[3], .28 if v[0] != "porta" else .14))
        F.topo = h
        if base: F.parede(mat, lin(base[0]), 0, L, -.6, base[1], [(a[0], a[1], a[2], min(a[3], base[1])) + tuple(a[4:]) for a in fu if a[2] < base[1]], topo=h, prof=.13); F.parede(mat, c, 0, L, base[1], h, [(a[0], a[1], max(a[2], base[1]), a[3]) + tuple(a[4:]) for a in fu if a[3] > base[1]], topo=h)
        else: F.parede(mat, c, 0, L, -.6, h, fu, topo=h)
        s._lados(-.6, h, 0.0, lat_base); abertas = []
        for v in vaos:
            t, a, b, hh = v[:4]; co = v[4] if len(v) > 4 and v[4] else (150, 152, 150); ex = v[5] if len(v) > 5 else None
            if t == "enrolar": F.enrolar(a, b, hh, co, d=-.22); soleira(F, a, b)
            elif t == "porta": F.portao_chapa(a, b, hh - .02, co, d=-.09); soleira(F, a, b)
            elif t == "janela": F.janela(a, b, ex, hh, caix=co, grade=v[6] if len(v) > 6 else None, cortina=(176, 172, 158))
            else:
                p0, p1 = max(.15, a - .5), min(L - .15, b + .5); abertas.append((p0, p1)); interior(F, p0, p1, .28, fundo, h - .12, [q * .62 for q in dcor], "pintura")
                F.cx("lampada", lin((255, 246, 226)), (p0 + p1) / 2 - .6, (p0 + p1) / 2 + .6, -fundo * .55, -fundo * .55 + .12, h - .2, h - .13, "aflrb")
                if ex: ex(F, p0 + .08, p1 - .08, .3, fundo - .05, h - .2, s.k)
                soleira(F, a, b)
                if t == "grade": F.portao_grade(a, b, hh - .03, co, d=-.16, esp=.1)
                elif t == "meia": y = hh * .45; F.q("enrolar", lin(co), a, b, y, hh, -.22, hh); F.cx("metal", lin((110, 110, 108)), a, b, -.22, -.19, y, y + .09, "ftb")
                elif t == "vidro":
                    n = max(1, round((b - a) / 1.25)); F.q("vidro", (.025, .03, .032, 0), a, b, .1, hh, -.2)
                    for i in range(n + 1): x = a + (b - a) * i / n; F.cx("metal", lin(co), max(a, x - .03), min(b, x + .03), -.22, -.16, 0, hh, "flr")
                    for y in (.0, 2.1, hh - .07): F.cx("metal", lin(co), a, b, -.22, -.16, y, y + .07, "ftb")
                    F.M.colide([F.pt(a, -.2, -.2), F.pt(b, -.2, -.2), F.pt(b, -.2, hh), F.pt(a, -.2, hh)])
        # batida: miolo atras das lojas abertas; na frente, so os pedacos de parede
        s.dentro = abertas; f = fundo if abertas else 0.0; F.colide_cx(0, L, -s.prof, -f, -.6, h)
        if abertas:
            x = 0.0; livres = sorted((v[1], v[2]) for v in vaos if v[0] in ("aberta", "vao", "meia"))
            for a, b in livres + [(L, L)]:
                if a - x > .02: F.colide_cx(x, a, -.28, 0, -.6, h)
                x = b
            for p0, p1 in abertas:
                for q in (p0, p1): F.colide_cx(q - .05, q + .05, -f, -.28, -.6, h)
        s.y = h; s.dt = 0.0; return s

    # ------------------------------------------------------------ andar de cima
    def andar(s, h, jan=(), cor=None, mat=None, d=0.0, rec=0.0, guar=None, pil=(), larg=None, portas=(), viga=.28, sacada=None, moldura=None, caix=(222, 222, 218), grade=None, lam=None):
        """jan = [(s0, s1, y0, y1)] medido do piso do andar. d = quanto avanca pra cima da calcada; rec = varanda recuada
        guar = (tipo, cor); sacada = (s0, s1, avanco, tipo, cor); pil = colunas (s) da varanda; lam = cor da ripa horizontal"""
        F, L, k = s.F, s.L, s.k; y0, y1 = s.y, s.y + h; c = lin(cor or s.cor); mat = mat or s.mat; T = F.tras(0, d - rec); T.topo = y1
        J = [(a, b, y0 + e, y0 + g) for a, b, e, g in jan] + [(a, b, y0 + .02, y0 + g) for a, b, g in portas]
        T.parede(mat, c, 0, L, y0, y1, J, topo=y1)
        for i, w in enumerate(J):
            if i < len(jan): T.janela(*w, caix=caix, folhas=max(1, round((w[1] - w[0]) / .75)), cortina=k.choice([None, (190, 184, 170), (166, 170, 180), (178, 160, 146)]), moldura=moldura, grade=grade, meio=(w[3] - w[2]) > 1.25)
            else: T.portao_chapa(w[0], w[1], w[3], k.choice([(110, 78, 54), (206, 204, 196), (90, 66, 50)]), d=-.08, y0=y0 + .02)
        if lam:      # ripas (placa cimenticia/siding)
            for i in range(int(h / .2)): T.cx("pintura", lin([v * .82 for v in lam]), 0, L, 0, .008, y0 + i * .2, y0 + i * .2 + .018, "ftb")
        s._lados(y0, y1, d)
        if rec > 0:
            F.cx("cimento", lin((166, 162, 152)), 0, L, d - rec, d, y0 - .16, y0 + .005, "aflrtb"); F.cx(mat, c, 0, L, d - .16, d, y1 - viga, y1, "aflrtb"); F.cx("pintura", lin((206, 202, 192)), 0, L, d - rec, d - .16, y1 - .06, y1, "b")
            for x in (0, L): F.cx(mat, c, max(0, x - .16), min(L, x + .16) if x else .16, d - rec, d, y0, y1, "aflr")
            for x in pil: F.cx(mat, c, x - .11, x + .11, d - .22, d, y0, y1 - viga, "aflr")
            if guar:
                q = [.16] + [v for x in pil for v in (x - .11, x + .11)] + [L - .16]
                for a, b in zip(q[::2], q[1::2]): guarda(F.tras(0, d - .06), guar[0], guar[1], a, b, y0)
        elif d > .05: F.cx(mat, c, 0, L, 0, d, y0 - .14, y0, "flrb")
        if sacada:
            a, b, av, tp, cg = sacada; F.cx("cimento", lin((186, 182, 172)), a, b, d - .02, d + av, y0 - .14, y0 + .02, "aflrtb"); guarda(F.tras(0, d + av - .05), tp, cg, a + .03, b - .03, y0 + .02)
            for x, v in ((a + .03, -1), (b - .03, 1)): guarda(F.lado(x, d + av - .03, v), tp, cg, 0, av - .03, y0 + .02)
        s.F.colide_cx(0, L, -s.prof, max(d - rec, 0) if rec == 0 else d - rec, y0, y1); s.y = y1; s.dt = d; return s

    # ------------------------------------------------------------ em cima
    def laje(s, par=.45, cor=None, capa=(170, 166, 156), so_frente=False, beira=0.0):
        """laje com platibanda (mureta)"""
        F, L, y, d = s.F, s.L, s.y, s.dt; c = lin(cor or s.cor)
        F.cx("cimento", lin((140, 136, 126)), 0, L, -s.prof, d, y - .1, y + .02, "t")
        if par > 0:
            F.cx(s.mat, c, 0, L, d - .15, d + .012, y - .02, y + par, "aflrt"); F.cx("cimento", lin(capa), -.03, L + .03, d - .18, d + .05, y + par, y + par + .05, "aflrtb")
            if not so_frente:
                for x in (0, L - .14): F.cx(s.mat, lin(s.lat), x, x + .14, -s.prof, d - .15, y, y + par, "aflrt")
                F.cx("cimento", lin(s.lat), 0, L, -s.prof, -s.prof + .14, y, y + par, "aflrt")
        if beira: F.cx("cimento", lin(capa), -.1, L + .1, -s.prof - .1, d + beira, y, y + .13, "aflrtb")
        return s

    def telhado(s, cor=BARRO, beiral=.7, inc=.32, tipo="agua", forro=(120, 92, 70), lados=.35):
        """agua: cumeeira paralela a rua. caida: uma agua so, atras da platibanda. empena: cumeeira pra dentro (o triangulo aparece na rua)"""
        F, L, y, d, D = s.F, s.L, s.y, s.dt, s.prof; m = "telhado" if cor[0] > cor[2] * 1.25 else "fibro"
        if tipo == "agua":
            me = (D + d) / 2; hc = y + me * inc; F.agua(m, cor, -lados, L + lados, d + beiral, y - beiral * inc + .06, d - me, hc + .06, forro=forro, esp=.12); F.agua(m, cor, -lados, L + lados, -D - .4, y - .4 * inc + .06, d - me, hc + .06, forro=forro, esp=.12)
            for q, p, v in (("a", 0, -1), ("b", L, 1)): l = F.lado(p, d, v); F.M.tri(s.mat, (l.pt(0, 0, y), l.pt(2 * me, 0, y), l.pt(me, 0, hc)), ((0, -y), (2 * me, -y), (me, -hc)), ((y, hc - y), (y, hc - y), (hc, 0)), lin(s.lat), l.dir(0, 1, 0))
        elif tipo == "caida": F.agua(m, cor, -.02, L + .02, d - .12, y + .55, -D - .3, y + .02, forro=forro, esp=.08)
        else:
            hc = y + L / 2 * inc; P = F.pt; pt = [(-lados, y - lados * inc), (L / 2, hc), (L + lados, y - lados * inc)]; W = math.hypot(L / 2 + lados, (L / 2 + lados) * inc)
            for (a, b) in ((pt[0], pt[1]), (pt[2], pt[1])):
                q = [P(a[0], d + beiral, a[1] + .06), P(b[0], d + beiral, b[1] + .06), P(b[0], -D - .3, b[1] + .06), P(a[0], -D - .3, a[1] + .06)]; uv = [(0, 0), (0, W), (D + 1, W), (D + 1, 0)]
                F.M.quad(m, q, uv, [(9, 9)] * 4, lin(cor), (0, 1, 0)); F.M.quad("pintura", [v - np.array([0, .12, 0]) for v in q], uv, [(9, 9)] * 4, lin(forro), (0, -1, 0)); F.M.quad("pintura", [q[0] - np.array([0, .12, 0]), q[1] - np.array([0, .12, 0]), q[1], q[0]], [(0, 0), (W, 0), (W, .1), (0, .1)], [(9, 9)] * 4, lin(forro), F.dir(0, 1, 0))
            for dd, sg in ((d, 1), (-D, -1)): F.M.tri(s.mat, (P(0, dd, y), P(L, dd, y), P(L / 2, dd, hc)), ((0, -y), (L, -y), (L / 2, -hc)), ((y, hc - y), (y, hc - y), (hc, 0)), lin(s.cor), F.dir(0, sg, 0))
        return s

    def ferros(s, n=3):
        for i in range(n): s.F.ferros(.4 + (s.L - .8) * i / max(1, n - 1), s.dt - .2, s.y)
        return s


# =============================================================== toldo e marquise
def toldo(F, s0, s1, y, av, cor, queda=.55, saia=.24, listra=None, postes=False, d=0.0, mat="lona"):
    """toldo de lona: agua, saia e os triangulos do lado. listra = segunda cor. postes = canos ate o chao"""
    n = max(1, round((s1 - s0) / .34)) if listra else 1; P = F.pt; U = [(6, 9)] * 4
    for i in range(n):
        a, b = s0 + (s1 - s0) * i / n, s0 + (s1 - s0) * (i + 1) / n; c = lin(cor if i % 2 == 0 or not listra else listra); q = [P(a, d, y), P(b, d, y), P(b, d + av, y - queda), P(a, d + av, y - queda)]; w = [(a, 0), (b, 0), (b, av), (a, av)]
        F.M.quad(mat, q, w, U, c, F.dir(0, .3, 1)); F.M.quad(mat, [v - np.array([0, .012, 0]) for v in q], w, U, tuple(x * .55 for x in c[:3]) + (1.0,), F.dir(0, -.3, -1))
        if saia:
            e = [P(a, d + av, y - queda - saia), P(b, d + av, y - queda - saia), P(b, d + av, y - queda), P(a, d + av, y - queda)]
            for sg in (1, -1): F.M.quad(mat, [v + np.array([F.n[0], 0, F.n[1]]) * .004 * sg for v in e], [(a, 0), (b, 0), (b, saia), (a, saia)], U, c, F.dir(0, sg, 0))
    for x, v in ((s0, -1), (s1, 1)):
        for sg in (1, -1): F.M.tri(mat, (P(x, d, y), P(x, d + av, y - queda), P(x, d, y - queda)), ((0, 0), (av, queda), (0, queda)), ((6, 9),) * 3, lin(cor), F.dir(v * sg, 0, 0))
    c = lin((150, 152, 150)); F.tubo("metal", c, (s0, d + av, y - queda), (s1, d + av, y - queda), .02); m = max(1, round((s1 - s0) / 2.6))
    for i in range(m + 1):
        x = s0 + .04 + (s1 - s0 - .08) * i / m; F.tubo("metal", c, (x, d, y - queda), (x, d + av, y - queda), .014, 5)
        if postes: F.tubo("metal", lin((214, 214, 210)), (x, d + av - .06, 0), (x, d + av - .06, y - queda), .032, 8); F.colide_cx(x - .04, x + .04, d + av - .1, d + av - .02, 0, 2)


def marquise(F, s0, s1, y0, y1, av, cor, faces="flr", postes=(), forro=(210, 206, 196)):
    """caixa de letreiro avancada (chapa) com canos de apoio"""
    c = lin(cor); F.cx("chapa", c, s0, s1, 0, av, y0, y1, "flr"); F.cx("pintura", lin(forro), s0, s1, 0, av, y0, y0 + .02, "b"); F.cx("fibro", lin((170, 168, 160)), s0, s1, 0, av, y1 - .02, y1, "t")
    for x in postes: F.tubo("metal", lin((226, 226, 222)), (x, av - .1, 0), (x, av - .1, y0), .04, 8); F.colide_cx(x - .05, x + .05, av - .15, av - .05, 0, 2)


def luzes(F, s0, s1, y, n, d=.14):
    """refletorzinho de braco em cima da placa"""
    for i in range(n): x = s0 + (s1 - s0) * (i + .5) / n; F.tubo("metal", lin((70, 72, 74)), (x, d - .1, y), (x, d + .55, y + .32), .014, 5); F.cx("metal", lin((54, 56, 58)), x - .1, x + .1, d + .46, d + .68, y + .24, y + .36, "aflrt"); F.cx("lampada", lin((255, 240, 210)), x - .08, x + .08, d + .48, d + .66, y + .232, y + .242, "b")


# =============================================================== mercadoria (dentro da loja)
def prateleira(cores=None, nivel=5, fundo_so=False):
    def f(F, s0, s1, v0, v1, h, k):
        C = cores or CORES
        def parede(T, a, b):
            T.cx("madeira", lin((150, 120, 90)), a, b, .0, .02, 0, 2.2, "f")
            for q in range(nivel):
                y = .12 + q * (2.0 / nivel); T.cx("metal", lin((214, 214, 210)), a, b, .02, .4, y - .025, y, "ftb"); x = a + .03
                while x < b - .12:
                    w = k.uniform(.09, .3); g = k.uniform(.12, 2.0 / nivel - .08)
                    if k.random() < .9 and x + w < b: co = k.choice(C); m = sum(co) / 3; e = k.uniform(.62, .95); T.cx("pintura", lin([(v * .68 + m * .32) * e for v in co]), x, x + w - .012, .08, k.uniform(.3, .38), y, y + g, "flrt")
                    x += w
        parede(F.tras(0, -v1), s0, s1)
        if not fundo_so:
            for p, v in ((s0, 1), (s1, -1)): l = F.lado(p, 0, v); parede(l, v0 + .5, v1 - .5)
    return f


def balcao(cor=(226, 222, 212), vitrine=True, cores=None):
    e = prateleira(cores, 5, False)
    def f(F, s0, s1, v0, v1, h, k):
        e(F, s0, s1, v0, v1, h, k); a, b = s0 + .5, s1 - .9; d = -v1 + 1.5; F.cx("pintura", lin(cor), a, b, d - .5, d, 0, .95, "aflrt"); F.cx("cimento", lin((90, 88, 86)), a - .03, b + .03, d - .53, d + .05, .95, 1.0, "aflrtb"); F.colide_cx(a, b, d - .5, d, 0, 1.1)
        if vitrine:
            F.cx("vidro", (.05, .06, .06, 0), a, b, d - .4, d - .02, 1.0, 1.4, "flr"); F.cx("metal", lin((190, 192, 190)), a, b, d - .42, d, 1.4, 1.43, "aflrtb")
            for i in range(int((b - a) / .24)): F.cil("pintura", lin(k.choice([(206, 150, 80), (186, 120, 60), (232, 200, 150), (150, 80, 50)])), a + .15 + i * .24, d - .02 + .014, 1.05, 1.13, .07, 7)
        F.cx("metal", lin((40, 42, 46)), b - .5, b - .15, d - .4, d - .12, 1.0, 1.3, "aflrt")
    return f


def roupas(F, s0, s1, v0, v1, h, k):
    for v in (1.6, 3.2):
        for (a, b) in ((s0 + .3, (s0 + s1) / 2 - .4), ((s0 + s1) / 2 + .4, s1 - .3)):
            if b - a < .6: continue
            F.tubo("metal", lin(AL), (a, -v, 1.45), (b, -v, 1.45), .015); x = a + .05
            for q in (a, b): F.tubo("metal", lin(AL), (q, -v, 0), (q, -v, 1.45), .015)
            while x < b - .05: c = lin([v2 * k.uniform(.75, 1.05) for v2 in k.choice(CORES)]); g = k.uniform(.6, .95); F.cx("pintura", c, x, x + .035, -v - .22, -v + .22, 1.4 - g, 1.4, "aflr"); x += k.uniform(.05, .11)
    T = F.tras(0, -v1 + .02); x = s0 + .3
    while x < s1 - .5: T.cx("pintura", lin(k.choice(CORES)), x, x + .42, 0, .05, 1.3, 1.95, "flrtb"); T.cx("pintura", lin(k.choice(CORES)), x, x + .42, 0, .05, .5, 1.15, "flrtb"); x += .6


def oficina(F, s0, s1, v0, v1, h, k):
    prateleira([(40, 42, 46), (190, 40, 34), (150, 152, 150), (230, 190, 40), (60, 90, 140)], 4, True)(F, s0, s1, v0, v1, h, k)
    for i in range(3): pneus(F, s0 + .5 + i * .75, -v1 + 1.2, k.randint(2, 5))
    F.cx("madeira", lin((130, 100, 76)), s1 - 2.0, s1 - .3, -v1 + .7, -v1 + 1.4, .8, .88, "aflrtb"); F.cx("metal", lin((60, 64, 70)), s1 - 1.9, s1 - .4, -v1 + .75, -v1 + 1.35, 0, .8, "aflr")


def pneus(F, s, d, n, r=.31):
    for q in range(n): F.cil("lona", lin((26, 26, 27)), s, d, q * .2 + .01, q * .2 + .1, r * .93, 14, r, tampa=False); F.cil("lona", lin((26, 26, 27)), s, d, q * .2 + .1, q * .2 + .19, r, 14, r * .93, tampa=q == n - 1)


def caixote(F, s, d, y, k, inc=0.0, fruta=None):
    """caixa de feira cheia"""
    g = k.uniform(.8, 1.1); c = lin([v * g for v in (190, 150, 104)]); w, p, h = .52, .34, .2
    F.cx("madeira", c, s, s + w, d, d + p, y, y + h, "aflr"); cor = fruta or k.choice(FRUTA)
    F.cx("pintura", lin([v * .5 for v in cor]), s + .01, s + w - .01, d + .01, d + p - .01, y, y + h - .03, "t"); nx, ny = 6, 4
    for i in range(nx):
        for j in range(ny):
            x, z = s + (i + .5) * w / nx, d + (j + .5) * p / ny; g = lin([min(255, v * k.uniform(.75, 1.15)) for v in cor]); e = .046; b = y + h - .05
            t = F.pt(x, z, b + .085 * k.uniform(.85, 1.2)); q = [F.pt(x - e, z - e, b), F.pt(x + e, z - e, b), F.pt(x + e, z + e, b), F.pt(x - e, z + e, b)]; m = F.pt(x, z, b)
            for a in range(4): n = (q[a] + q[(a + 1) % 4]) / 2 - m; F.M.suave("pintura", [q[a], q[(a + 1) % 4], t], [n / np.linalg.norm(n), n / np.linalg.norm(n), np.array([0, 1.0, 0])], [(0, 0), (.1, 0), (0, .1)], [(3, 3)] * 3, g)


def feira(F, s0, s1, d, k, fila=2):
    """banca de verdura na frente do sacolao"""
    x = s0
    while x < s1 - .5:
        cor = [k.choice(FRUTA) for _ in range(2)]
        for f in range(fila): F.cx("madeira", lin((140, 104, 74)), x + .02, x + .5, d + f * .36, d + f * .36 + .32, 0, .62 - f * .22, "aflr"); caixote(F, x, d + f * .36, .62 - f * .22, k, fruta=cor[f % 2])
        x += .56
    F.colide_cx(s0, s1, d, d + fila * .36, 0, .8)


# =============================================================== coisas de calcada
def cavalete(F, s, d, uv, giro=0.0, h=1.0, w=.62, cor=(120, 90, 60)):
    """cavalete de propaganda: duas folhas encostadas em cima. uv = casa do atlas (LT.nova)"""
    c, k = math.cos(giro), math.sin(giro); a = F.a * c + F.n * k; n = -F.a * k + F.n * c
    for sg in (1, -1):
        G = Face(F.M, F.o + F.a * s + F.n * d + n * .0, a, n * sg, F.base); b, t = .24, .03; p = [G.pt(-w / 2, b, .04), G.pt(w / 2, b, .04), G.pt(w / 2, t, h), G.pt(-w / 2, t, h)]; q = [(uv[0], uv[3]), (uv[2], uv[3]), (uv[2], uv[1]), (uv[0], uv[1])]
        if (G.a[0] * G.n[1] - G.a[1] * G.n[0]) < 0: q = [(uv[0] + uv[2] - u, v) for u, v in q]
        F.M.quad("letreiro", p, q, [(9, 9)] * 4, (1, 1, 1, 1), G.dir(0, 1, .2)); F.M.quad("madeira", [v - np.array([n[0], 0, n[1]]) * .01 * sg for v in p], [(0, 0), (w, 0), (w, h), (0, h)], [(9, 9)] * 4, lin(cor), G.dir(0, -1, -.2))
        for x in (-w / 2, w / 2): F._tubo_mundo("madeira", lin(cor), G.pt(x, b + .02, 0), G.pt(x, t, h + .02), .016, 4)
    F.colide_cx(s - .3, s + .3, d - .25, d + .25, 0, .9)


def cadeira(F, s, d, giro, cor):
    """cadeira de plastico de bar"""
    G = Face(F.M, F.o + F.a * s + F.n * d, F.a * math.cos(giro) + F.n * math.sin(giro), -F.a * math.sin(giro) + F.n * math.cos(giro), F.base); c = lin(cor)
    G.cx("chapa", c, -.21, .21, -.2, .22, .41, .44, "aflrtb"); G.cx("chapa", c, -.22, .22, -.24, -.2, .44, .86, "aflrt")
    for x in (-.2, .2):
        for z in (-.2, .2): G.tubo("chapa", c, (x, z, .42), (x * 1.18, z * 1.18, 0), .017, 4)
        G.cx("chapa", c, x - .02, x + .02, -.2, .16, .62, .65, "aflrtb"); G.cx("chapa", c, x - .015, x + .015, .13, .16, .42, .62, "aflr")


def mesa(F, s, d, cor, cad=4, giro=.3, k=None):
    c = lin(cor); F.cx("chapa", c, s - .35, s + .35, d - .35, d + .35, .7, .73, "aflrtb")
    for x in (-.3, .3):
        for z in (-.3, .3): F.tubo("chapa", c, (s + x, d + z, .7), (s + x * 1.05, d + z * 1.05, 0), .02, 4)
    for q in range(cad): a = giro + q * 2 * math.pi / 4; cadeira(F, s - math.sin(a) * .72, d + math.cos(a) * .72, a + math.pi, cor)
    F.colide_cx(s - .4, s + .4, d - .4, d + .4, 0, .8)


def orelhao(F, s, d, cor=(28, 92, 166), giro=0.0):
    """telefone publico: concha de fibra no poste"""
    F.cil("metal", lin((120, 122, 122)), s, d - .02, -.1, 2.0, .05, 8); n, m = 12, 7
    def P(i, j, r):
        t = math.pi * (.0 + j / m * .78); a = math.pi * 2 * (.12 + .76 * i / n) + giro; x, z = math.sin(t) * math.sin(a), math.sin(t) * math.cos(a); return F.pt(s - x * r * .95, d + .3 - z * r, 1.42 + math.cos(t) * r * 1.05)
    for i in range(n):
        for j in range(m):
            for r, sg, c in ((.5, 1, cor), (.475, -1, [min(255, v * 1.3 + 40) for v in cor])):
                q = [P(i, j, r), P(i + 1, j, r), P(i + 1, j + 1, r), P(i, j + 1, r)]; ce = F.pt(s, d + .3, 1.42); nn = (q[0] + q[2]) / 2 - ce; F.M.quad("chapa", q, [(0, 0), (.1, 0), (.1, .1), (0, .1)], [(3, 3)] * 4, lin(c), nn * sg)
    F.cx("metal", lin((60, 62, 66)), s - .13, s + .13, d + .02, d + .16, 1.1, 1.55, "aflrtb"); F.cx("metal", lin((24, 24, 26)), s - .11, s - .05, d + .16, d + .21, 1.2, 1.5, "aflrtb"); F.colide_cx(s - .3, s + .3, d - .1, d + .4, 0, 1.8)


def tenda(F, s0, s1, d0, d1, h, cor=(226, 224, 214)):
    """tenda piramidal branca de lona"""
    ms, md = (s0 + s1) / 2, (d0 + d1) / 2; n = 8; c = lin(cor)
    def P(u, v): x, z = s0 + (s1 - s0) * u, d0 + (d1 - d0) * v; e = max(abs(u - .5), abs(v - .5)) * 2; return F.pt(x, z, h + .95 * (1 - e) ** 1.7 - .12 * math.sin(math.pi * u) * (e > .98) * 0)
    for i in range(n):
        for j in range(n):
            q = [P(i / n, j / n), P((i + 1) / n, j / n), P((i + 1) / n, (j + 1) / n), P(i / n, (j + 1) / n)]
            for sg in (1, -1): F.M.quad("lona", q, [(i * .4, j * .4), (i * .4 + .4, j * .4), (i * .4 + .4, j * .4 + .4), (i * .4, j * .4 + .4)], [(9, 9)] * 4, c, (0, sg, 0))
    F.cx("lona", c, s0, s1, d1 - .01, d1 + .01, h - .24, h, "af"); F.cx("lona", c, s0, s1, d0 - .01, d0 + .01, h - .24, h, "af")
    for x in (s0, s1):
        F.cx("lona", c, x - .01, x + .01, d0, d1, h - .24, h, "lr")
        for z in (d0, d1): F.tubo("metal", lin((190, 192, 190)), (x, z, 0), (x, z, h), .03, 7); F.colide_cx(x - .05, x + .05, z - .05, z + .05, 0, 2)


def eletros(F, s0, s1, d, k):
    """geladeira, fogao, maquina, armario usado na calcada"""
    x = s0
    while x < s1 - .7:
        t = k.choice(["gela", "fogao", "maq", "armario", "gela", "fogao"]); b = [v * k.uniform(.88, 1.0) for v in (232, 232, 226)]
        if t == "gela": w, p, h = .6, .62, k.uniform(1.45, 1.75); F.cx("chapa", lin(b), x, x + w, d, d + p, .04, h, "aflrt"); F.cx("metal", lin((90, 92, 94)), x, x + w, d + p, d + p + .006, h * .68, h * .68 + .015, "f"); F.cx("metal", lin((140, 142, 142)), x + .05, x + .08, d + p, d + p + .04, h * .4, h * .64, "aflrtb"); F.cx("metal", lin((140, 142, 142)), x + .05, x + .08, d + p, d + p + .04, h * .72, h * .9, "aflrtb")
        elif t == "fogao":
            w, p, h = .52, .58, .86; F.cx("chapa", lin(b), x, x + w, d, d + p, .06, h, "aflrt"); F.cx("vidro", (.02, .02, .022, 0), x + .08, x + w - .08, d + p, d + p + .008, .3, .62, "f"); F.cx("chapa", lin(b), x, x + w, d, d + .04, h, h + .34, "aflrt")
            for i in range(4): F.cil("metal", lin((40, 40, 42)), x + .14 + (i % 2) * .24, d + .18 + (i // 2) * .24, h, h + .025, .08, 9); F.cx("metal", lin((40, 40, 42)), x + .09 + i * .1, x + .12 + i * .1, d + p, d + p + .025, .74, .77, "flrtb")
        elif t == "maq": w, p, h = .55, .55, .92; F.cx("chapa", lin(b), x, x + w, d, d + p, .04, h, "aflrt"); F.cx("chapa", lin((150, 170, 190)), x, x + w, d, d + .12, h, h + .1, "aflrt")
        else: w, p, h = k.uniform(.8, 1.1), .42, 1.8; c = k.choice([(120, 78, 50), (226, 220, 206), (96, 62, 44)]); F.cx("madeira" if c[0] < 200 else "pintura", lin(c), x, x + w, d, d + p, .06, h, "aflrt"); F.cx("metal", lin((60, 50, 40)), x + w / 2 - .004, x + w / 2 + .004, d + p, d + p + .004, .1, h - .04, "f")
        F.colide_cx(x, x + w, d, d + p, 0, h); x += w + k.uniform(.08, .5)


def bicicleta(F, s, d, giro, cor):
    G = Face(F.M, F.o + F.a * s + F.n * d, F.a * math.cos(giro) + F.n * math.sin(giro), -F.a * math.sin(giro) + F.n * math.cos(giro), F.base); c = lin(cor); p = lin((24, 24, 26))
    for x in (-.5, .5):
        for q in range(14): a, b = 2 * math.pi * q / 14, 2 * math.pi * (q + 1) / 14; G.tubo("lona", p, (x + math.cos(a) * .32, 0, .34 + math.sin(a) * .32), (x + math.cos(b) * .32, 0, .34 + math.sin(b) * .32), .018, 4)
        for q in range(6): a = math.pi * q / 6; G.tubo("metal", lin(AL), (x + math.cos(a) * .31, 0, .34 + math.sin(a) * .31), (x - math.cos(a) * .31, 0, .34 - math.sin(a) * .31), .002, 3)
    for a, b in (((-.5, .34), (-.2, .78)), ((-.5, .34), (-.05, .32)), ((-.05, .32), (-.2, .78)), ((-.05, .32), (.33, .74)), ((-.2, .72), (.33, .74)), ((.5, .34), (.32, .86))): G.tubo("metal", c, (a[0], 0, a[1]), (b[0], 0, b[1]), .014, 5)
    G.tubo("metal", lin(AL), (.32, -.27, .92), (.32, .27, .92), .012, 5); G.tubo("metal", lin(AL), (.32, 0, .86), (.32, 0, .92), .012, 5); G.cx("lona", p, -.32, -.1, -.06, .06, .8, .84, "aflrtb")


def sinal(F, s, d, i, uv, vira=(0, 1), h=2.1, t=.55, losango=False):
    """placa de transito no poste. i = qual das 8 da casa 'sinais'; vira = pra onde a face aponta (ds, dd)"""
    F.cil("metal", lin((150, 152, 152)), s, d, -.2, h + t * .8, .028, 7); v = np.array(vira, float); v /= np.linalg.norm(v); n = F.a * v[0] + F.n * v[1]; a = np.array([n[1], -n[0]]); G = Face(F.M, F.o + F.a * s + F.n * d + n * .035, a, n, F.base)
    q0, q1 = uv[0] + (uv[2] - uv[0]) * (i + .03) / 8, uv[0] + (uv[2] - uv[0]) * (i + .97) / 8; e = t / 2; y = h + e; N = 8 if i == 0 else (18 if i in (2, 3) else 4); f = {8: 22.5, 18: 0, 4: 45}[N]; R = {8: e * 1.08, 18: e, 4: e * math.sqrt(2)}[N]; pts = []
    for k in range(N):
        b = math.radians(f + 360 * k / N); x, z = math.cos(b) * R, math.sin(b) * R; pts.append((x, z))
    esq = (G.a[0] * G.n[1] - G.a[1] * G.n[0]) < 0; ro = math.radians(45) if losango else 0
    for k in range(N):
        A, B = pts[k], pts[(k + 1) % N]; w = lambda p: ((q0 + q1) / 2 + (-1 if esq else 1) * p[0] / t * (q1 - q0) * .97, (uv[1] + uv[3]) / 2 - p[1] / t * (uv[3] - uv[1]) * .97); g = lambda p, dd: G.pt(p[0] * math.cos(ro) - p[1] * math.sin(ro), dd, y + p[0] * math.sin(ro) + p[1] * math.cos(ro))
        F.M.tri("letreiro", (g((0, 0), 0), g(A, 0), g(B, 0)), (w((0, 0)), w(A), w(B)), ((9, 9),) * 3, (1, 1, 1, 1), G.dir(0, 1, 0)); F.M.tri("metal", (g((0, 0), -.004), g(A, -.004), g(B, -.004)), ((0, 0), (.1, 0), (0, .1)), ((9, 9),) * 3, lin((120, 122, 122)), G.dir(0, -1, 0))


def esquina(F, s, d, uv, uv2=None):
    """placa azul com o nome da rua no poste da esquina"""
    F.cil("metal", lin((150, 152, 152)), s, d, -.2, 2.9, .03, 8)
    for (u, a, y) in ((uv, 0, 2.62), (uv2, 1, 2.36)):
        if u is None: continue
        for sg in (1, -1):
            G = Face(F.M, F.o + F.a * s + F.n * d, F.n if a else F.a, (F.a if a else F.n) * sg, F.base); placa(G, .03, .93, y, y + .22, None, uv=u, esp=0, d=.004)


def betoneira(F, s, d):
    c = lin((196, 120, 40)); f = lin((90, 92, 94))
    for x in (-.35, .35): F.tubo("metal", f, (s + x, d - .5, 0), (s + x, d, .8), .03); F.tubo("metal", f, (s + x, d + .5, 0), (s + x, d, .8), .03)
    F.tubo("metal", f, (s - .45, d, .8), (s + .45, d, .8), .035); G = F
    pts = [(-.42, .2), (-.3, .36), (.05, .42), (.35, .3), (.5, .2)]; ux, uy = .55, .83
    for (a, r0), (b, r1) in zip(pts[:-1], pts[1:]):
        for q in range(14):
            t0, t1 = 2 * math.pi * q / 14, 2 * math.pi * (q + 1) / 14; H = lambda l, r, t: F.pt(s + r * math.cos(t), d + l * ux - r * math.sin(t) * uy, 1.0 + l * uy + r * math.sin(t) * ux); p = [H(a, r0, t0), H(a, r0, t1), H(b, r1, t1), H(b, r1, t0)]; ce = F.pt(s, d + (a + b) / 2 * ux, 1.0 + (a + b) / 2 * uy); F.M.quad("chapa", p, [(0, 0), (.1, 0), (.1, .1), (0, .1)], [(3, 3)] * 4, c, (p[0] + p[2]) / 2 - ce)
    F.cx("metal", lin((60, 90, 130)), s + .4, s + .8, d - .2, d + .2, .3, .7, "aflrtb"); F.colide_cx(s - .5, s + .8, d - .5, d + .5, 0, 1.3)


def cerca(F, s0, s1, h, k, cor=(132, 112, 90)):
    """cerca de tabua velha"""
    x = s0
    while x < s1: w = k.uniform(.16, .3); g = k.uniform(.7, 1.15); F.cx("madeira", lin([v * g for v in cor]), x, min(s1, x + w - .012), -.03, 0, -.2, h * k.uniform(.93, 1.05), "aflrt"); x += w
    for y in (.5, h * .8): F.cx("madeira", lin([v * .8 for v in cor]), s0, s1, -.09, -.03, y, y + .07, "atb")
    F.colide_cx(s0, s1, -.1, 0, -.3, h)


def cartazes(F, L, d=.004):
    """papel colado na parede: [(s, y, largura, altura, cor)]"""
    for s, y, w, h, c in L: F.cx("pintura", lin(c), s, s + w, d - .004, d, y, y + h, "f"); F.cx("pintura", lin([v * .35 for v in c]), s + w * .12, s + w * .88, d, d + .001, y + h * .62, y + h * .82, "f"); F.cx("pintura", lin([v * .5 for v in c]), s + w * .2, s + w * .8, d, d + .001, y + h * .2, y + h * .4, "f")


def varal(F, s0, s1, d, y, k):
    F.tubo("metal", lin(AL), (s0, d, y), (s1, d, y), .005, 3); x = s0 + .1
    while x < s1 - .4: w = k.uniform(.3, .5); F.cx("pintura", lin(k.choice(CORES)), x, x + w, d - .008, d + .008, y - k.uniform(.45, .75), y, "af"); x += w + k.uniform(.05, .2)
