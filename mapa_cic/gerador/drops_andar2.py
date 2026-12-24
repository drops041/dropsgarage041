"""(24/12) SEGUNDO ANDAR da Drops Garage: laje em cima do salão e da cabine, paredes, janelas, telhado e luminárias.
Só as peças novas (drops_andar2.glb, carregado junto com drops_garage.glb e drops_anexo.glb). O telhado velho, os caibros
que passavam no buraco do elevador e o gaveteiro saem/mudam com ferramentas/segundo_andar.py.
Coordenadas = as da oficina (scripts/oficina.gd): x pra esquerda de quem olha da rua, y pra cima, z pro fundo do lote.
uso: python3 drops_andar2.py pasta_blocos
"""
import math
import sys
import numpy as np
from glb import MeshBuilder, write_glb

OUT = sys.argv[1]
X0, X1, Z0, Z1 = -5.2, 8.2, 13.5, 28.5      # por dentro
ESP = 0.2                                    # parede
YB, YP = 4.5, 4.72                           # embaixo da laje, piso de cima
YT0, YT1 = 8.45, 8.85                        # telhado na frente e no fundo
ELEV = (4.22, 7.22, 14.05, 20.15)            # buraco do elevador de carro: x0, x1, z0, z1
CARACOL = (6.30, 8.12, 26.50, 28.32)         # buraco da escada caracol
PRETO, GRAFITE, ACO, AMARELO = (24, 24, 27), (62, 64, 68), (38, 39, 43), (255, 205, 0)
FORA, CLARO = (74, 76, 80), (176, 176, 172)
UVS = {"epoxi": (3, 3), "cor": (1, 1), "reboco": (4, 4), "fibro": (2, 2), "luz": (1, 1), "vidro": (1, 1)}
B = {k: MeshBuilder() for k in UVS}


def lin(c, a=1.0):
    return [(v / 255.0) ** 2.2 for v in c] + [a]


def face(mat, cs, n, col):
    us, vs = UVS[mat]
    uv = []
    for x, y, z in cs:
        if abs(n[2]) > 0.5: uv.append((x / us, 1 - y / vs))
        elif abs(n[0]) > 0.5: uv.append((z / us, 1 - y / vs))
        else: uv.append((x / us, z / vs))
    B[mat].quad([np.array(c, float) for c in cs], uv, lin(col), np.array(n, float))


def caixa(mat, x0, x1, y0, y1, z0, z1, col, sem=""):
    if "f" not in sem: face(mat, [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, -1), col)
    if "t" not in sem: face(mat, [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1), col)
    if "d" not in sem: face(mat, [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], (-1, 0, 0), col)
    if "e" not in sem: face(mat, [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)], (1, 0, 0), col)
    if "c" not in sem: face(mat, [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], (0, 1, 0), col)
    if "b" not in sem: face(mat, [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0), col)


def teto(z):
    return YT0 + (YT1 - YT0) * (z - (Z0 - 0.6)) / (Z1 + ESP - (Z0 - 0.6))


# ------------------------------------------------------------------ laje com os dois buracos
furos = [ELEV, CARACOL]
xs = sorted({X0, X1} | {f[0] for f in furos} | {f[1] for f in furos})
zs = sorted({Z0, Z1} | {f[2] for f in furos} | {f[3] for f in furos})
for a, b in zip(zs, zs[1:]):
    ini = None
    for i, (c, d) in enumerate(list(zip(xs, xs[1:])) + [(None, None)]):
        livre = c is not None and not any(f[0] <= c and d <= f[1] and f[2] <= a and b <= f[3] for f in furos)
        if livre and ini is None:
            ini = c
        if not livre and ini is not None:
            fim = xs[i]
            face("epoxi", [(ini, YP, a), (fim, YP, a), (fim, YP, b), (ini, YP, b)], (0, 1, 0), (118, 121, 126))
            face("cor", [(ini, YB, a), (fim, YB, a), (fim, YB, b), (ini, YB, b)], (0, -1, 0), PRETO)
            ini = None
for x0, x1, z0, z1 in furos:            # beirada do buraco: aço com cantoneira amarela no piso
    for p, q, n in [((x0, z0), (x1, z0), (0, 0, 1)), ((x0, z1), (x1, z1), (0, 0, -1)), ((x0, z0), (x0, z1), (1, 0, 0)), ((x1, z0), (x1, z1), (-1, 0, 0))]:
        face("cor", [(p[0], YB - 0.02, p[1]), (q[0], YB - 0.02, q[1]), (q[0], YP, q[1]), (p[0], YP, p[1])], n, ACO)
    # viga de aço embaixo, em volta
    for a in [(x0 - 0.12, x1 + 0.12, z0 - 0.12, z0), (x0 - 0.12, x1 + 0.12, z1, z1 + 0.12), (x0 - 0.12, x0, z0, z1), (x1, x1 + 0.12, z0, z1)]:
        caixa("cor", a[0], min(a[1], X1 - 0.01), YB - 0.26, YB, a[2], min(a[3], Z1 - 0.01), ACO, "c")
x0, x1, z0, z1 = ELEV
for a in [(x0 - 0.1, x1 + 0.1, z0 - 0.1, z0), (x0 - 0.1, x0, z0, z1), (x1, x1 + 0.1, z0, z1)]:
    caixa("cor", a[0], a[1], YP, YP + 0.008, a[2], a[3], AMARELO, "b")
# régua de LED branca embaixo da viga, em volta do buraco do elevador (no lugar do tubo que passava ali)
for a in [(x0 - 0.09, x0 - 0.03, z0 + 0.2, z1 - 0.2), (x1 + 0.03, x1 + 0.09, z0 + 0.2, z1 - 0.2)]:
    caixa("luz", a[0], a[1], YB - 0.285, YB - 0.26, a[2], a[3], (255, 255, 255), "c")

# ------------------------------------------------------------------ paredes: [eixo, posição, normal pra dentro, janelas]
JF = [(-4.4, -0.6), (0.4, 3.7), (4.7, 7.7)]                    # frente (x), pra laje da sinuca e pra rua
JE = [(15.2, 17.6), (18.6, 21.0), (22.4, 24.8)]                # esquerda (z), pro terreno do lado
JY0, JY1 = 5.75, 7.75


def parede(eixo, pos, dentro, vao, a0, a1, cor_d, cor_f, mat_d="cor"):
    """parede com janelas: por dentro e por fora, moldura do vão, vidro e caixilho"""
    fora = pos - dentro * ESP
    def pt(a, y, p): return (a, y, p) if eixo == "z" else (p, y, a)
    nd = (0, 0, dentro) if eixo == "z" else (dentro, 0, 0)
    nf = tuple(-v for v in nd)
    def topo(a, p): return teto(p if eixo == "z" else a)
    def pano(p, n, mat, cor, b0, b1, y0, y1=None, yb=YB):
        t0, t1 = (y1, y1) if y1 is not None else (topo(b0, p), topo(b1, p))
        face(mat, [pt(b0, y0, p), pt(b1, y0, p), pt(b1, t1, p), pt(b0, t0, p)], n, cor)
    for p, n, mat, cor, chao, e0, e1 in [(pos, nd, mat_d, cor_d, YP, a0, a1), (fora, nf, "reboco", cor_f, YB, a0 - ESP, a1 + ESP)]:
        cs = [e0] + [v for j in vao for v in j] + [e1]
        for k in range(0, len(cs), 2):
            pano(p, n, mat, cor, cs[k], cs[k + 1], chao)
        for j0, j1 in vao:
            pano(p, n, mat, cor, j0, j1, chao, JY0)
            pano(p, n, mat, cor, j0, j1, JY1)
    lo, hi = min(pos, fora), max(pos, fora)
    for j0, j1 in vao:
        def cx(b0, b1, y0, y1, p0, p1, cor, mat="cor"):
            if eixo == "z": caixa(mat, b0, b1, y0, y1, p0, p1, cor)
            else: caixa(mat, p0, p1, y0, y1, b0, b1, cor)
        cx(j0 - 0.05, j1 + 0.05, JY0 - 0.05, JY0 + 0.02, lo - 0.03, hi + 0.03, ACO)      # peitoril
        cx(j0, j1, JY1 - 0.04, JY1, lo, hi, ACO)
        cx(j0, j0 + 0.04, JY0, JY1, lo, hi, ACO)
        cx(j1 - 0.04, j1, JY0, JY1, lo, hi, ACO)
        m = (lo + hi) / 2
        n = max(2, round((j1 - j0) / 0.8))
        for k in range(1, n):
            a = j0 + (j1 - j0) * k / n
            cx(a - 0.02, a + 0.02, JY0, JY1, m - 0.03, m + 0.03, ACO)
        for y in (JY0 + 0.66, JY0 + 1.33):
            cx(j0, j1, y - 0.015, y + 0.015, m - 0.025, m + 0.025, ACO)
        for n2 in (nd, nf):
            face("vidro", [pt(j0, JY0, m), pt(j1, JY0, m), pt(j1, JY1, m), pt(j0, JY1, m)], n2, (255, 255, 255))


parede("z", Z0, 1, JF, X0, X1, PRETO, FORA)
parede("z", Z1, -1, [], X0, X1, PRETO, FORA)
parede("x", X1, -1, JE, Z0, Z1, PRETO, FORA)
parede("x", X0, 1, [], Z0, Z1, CLARO, FORA, "reboco")
# rodapé de aço e faixa amarela fina na altura do olho (paredes pretas)
for a in [(X0, X1, Z0, Z0 + 0.015), (X0, X1, Z1 - 0.015, Z1), (X0, X0 + 0.015, Z0, Z1), (X1 - 0.015, X1, Z0, Z1)]:
    caixa("cor", a[0], a[1], YP, YP + 0.12, a[2], a[3], ACO, "b")
# fachada: faixa amarela por fora, na altura da laje (marca o andar novo)
for a in [(X0 - ESP - 0.02, X1 + ESP + 0.02, Z0 - ESP - 0.02, Z0 - ESP), (X1 + ESP, X1 + ESP + 0.02, Z0 - ESP, Z1 + ESP)]:
    caixa("cor", a[0], a[1], YB + 0.02, YB + 0.24, a[2], a[3], AMARELO)

# ------------------------------------------------------------------ telhado: telha escura, terças e tesouras de aço
XF0, XF1, ZF0, ZF1 = X0 - ESP - 0.15, X1 + ESP + 0.15, Z0 - 0.6, Z1 + ESP + 0.1
for dy, n, cor in [(0.0, (0, -1, 0), (70, 72, 76)), (0.05, (0, 1, 0), (96, 98, 100))]:
    face("fibro", [(XF0, teto(ZF0) + 0.03 + dy, ZF0), (XF1, teto(ZF0) + 0.03 + dy, ZF0), (XF1, teto(ZF1) + 0.03 + dy, ZF1), (XF0, teto(ZF1) + 0.03 + dy, ZF1)], n, cor)
caixa("cor", XF0, XF1, teto(ZF0) - 0.12, teto(ZF0) + 0.1, ZF0 - 0.03, ZF0, ACO)          # testeira
for k in range(6):                                    # tesouras atravessadas (perfil I)
    z = Z0 + 1.0 + k * 2.6
    y = teto(z)
    caixa("cor", X0, X1, y - 0.36, y - 0.33, z - 0.07, z + 0.07, ACO, "de")
    caixa("cor", X0, X1, y - 0.33, y - 0.08, z - 0.012, z + 0.012, ACO, "de")
    caixa("cor", X0, X1, y - 0.08, y - 0.05, z - 0.07, z + 0.07, ACO, "de")
for k in range(8):                                    # terças no comprido, acompanhando a queda
    x = X0 + 0.7 + k * 1.72
    a, b = Z0, Z1
    for (dx, n) in ((-0.03, (-1, 0, 0)), (0.03, (1, 0, 0))):
        face("cor", [(x + dx, teto(a) - 0.05, a), (x + dx, teto(b) - 0.05, b), (x + dx, teto(b) + 0.03, b), (x + dx, teto(a) + 0.03, a)], n, ACO)
    face("cor", [(x - 0.03, teto(a) - 0.05, a), (x + 0.03, teto(a) - 0.05, a), (x + 0.03, teto(b) - 0.05, b), (x - 0.03, teto(b) - 0.05, b)], (0, -1, 0), ACO)

# ------------------------------------------------------------------ luminárias: colmeia de LED na tunagem, réguas no dinamômetro
YL = 7.85


def regua(xa, za, xb, zb, larg=0.045, alt=0.05, y=YL):
    d = np.array([xb - xa, zb - za]); L = np.linalg.norm(d); u = d / L; v = np.array([-u[1], u[0]]) * larg / 2
    cs = [np.array([xa, za]) - v, np.array([xb, zb]) - v, np.array([xb, zb]) + v, np.array([xa, za]) + v]
    br = lin((255, 255, 255))
    for yy, n in ((y, (0, -1, 0)), (y + alt, (0, 1, 0))):
        B["luz" if yy == y else "cor"].quad([np.array([c[0], yy, c[1]]) for c in cs], [(0, 0)] * 4, br if yy == y else lin(ACO), np.array(n, float))
    for k in range(4):
        p, q = cs[k], cs[(k + 1) % 4]
        n = np.array([q[1] - p[1], 0, -(q[0] - p[0])])
        B["luz"].quad([np.array([p[0], y, p[1]]), np.array([q[0], y, q[1]]), np.array([q[0], y + alt, q[1]]), np.array([p[0], y + alt, p[1]])], [(0, 0)] * 4, br, n / np.linalg.norm(n))


R = 0.86                                              # lado do hexágono
feitos = set()
for q, r in [(q, r) for q in range(-2, 3) for r in range(-2, 3) if abs(q + r) <= 2 and (q, r) not in ((2, -2), (-2, 2))]:
    cx, cz = -0.9 + R * 1.5 * q, 20.6 + R * math.sqrt(3) * (r + q / 2)
    v = [(cx + R * math.cos(math.radians(60 * k)), cz + R * math.sin(math.radians(60 * k))) for k in range(6)]
    for k in range(6):
        a, b = v[k], v[(k + 1) % 6]
        ch = tuple(sorted([(round(a[0], 2), round(a[1], 2)), (round(b[0], 2), round(b[1], 2))]))
        if ch in feitos:
            continue
        feitos.add(ch)
        regua(*a, *b)
for x in (4.35, 7.1):
    regua(x, 20.6, x, 26.2, 0.07, 0.06)
    regua(x, 14.3, x, 19.9, 0.07, 0.06)
LX = [c for ch in feitos for c in ch]
print("colmeia x %.1f..%.1f z %.1f..%.1f, %d réguas" % (min(c[0] for c in LX), max(c[0] for c in LX), min(c[1] for c in LX), max(c[1] for c in LX), len(feitos)))

# ------------------------------------------------------------------ escada caracol do canto (quem sobe é o E; ver segundo_andar.gd)
CX, CZ, RE, NP = 7.21, 27.41, 0.84, 20
SOBE = (YP - 0.03) / NP


def setor(a0, a1, r0, r1, y0, y1, col, topo=None, n=4):
    """fatia de degrau: a em graus"""
    an = [math.radians(a0 + (a1 - a0) * k / n) for k in range(n + 1)]
    pt = lambda r, a, y: (CX + r * math.cos(a), y, CZ + r * math.sin(a))
    for a, b in zip(an, an[1:]):
        face("cor", [pt(r0, a, y1), pt(r1, a, y1), pt(r1, b, y1), pt(r0, b, y1)], (0, 1, 0), topo or col)
        face("cor", [pt(r0, a, y0), pt(r1, a, y0), pt(r1, b, y0), pt(r0, b, y0)], (0, -1, 0), col)
        m = (a + b) / 2
        B["cor"].quad([np.array(pt(r1, a, y0)), np.array(pt(r1, b, y0)), np.array(pt(r1, b, y1)), np.array(pt(r1, a, y1))], [(0, 0)] * 4, lin(col), np.array((math.cos(m), 0, math.sin(m))))
    for a, sg in ((an[0], -1), (an[-1], 1)):
        B["cor"].quad([np.array(pt(r0, a, y0)), np.array(pt(r1, a, y0)), np.array(pt(r1, a, y1)), np.array(pt(r0, a, y1))], [(0, 0)] * 4, lin(col), np.array((-math.sin(a) * sg, 0, math.cos(a) * sg)))


def cano(p, q, r, col, n=8):
    p, q = np.array(p, float), np.array(q, float)
    t = (q - p) / np.linalg.norm(q - p)
    u = np.cross(t, (0, 1, 0) if abs(t[1]) < 0.9 else (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(t, u)
    for k in range(n):
        a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        A, C, M = u * math.cos(a) + v * math.sin(a), u * math.cos(b) + v * math.sin(b), u * math.cos((a + b) / 2) + v * math.sin((a + b) / 2)
        B["cor"].quad([p + A * r, q + A * r, q + C * r, p + C * r], [(0, 0)] * 4, lin(col), M)


cano((CX, 0.02, CZ), (CX, YP + 1.05, CZ), 0.065, ACO, 14)
antes = None
for k in range(NP):
    a = 180 + 18.0 * k
    y = 0.03 + SOBE * (k + 1)
    setor(a - 1, a + 21, 0.05, RE, y - 0.035, y, (52, 54, 58))
    setor(a - 1, a + 2.2, 0.10, RE - 0.01, y - 0.001, y + 0.003, AMARELO)                 # friso amarelo na ponta
    m = math.radians(a + 10)
    x, z = CX + (RE - 0.02) * math.cos(m), CZ + (RE - 0.02) * math.sin(m)
    cano((x, y, z), (x, y + 0.92, z), 0.011, ACO, 6)
    if antes:
        cano(antes, (x, y + 0.92, z), 0.021, AMARELO, 8)
    antes = (x, y + 0.92, z)
# guarda-corpo do buraco dela em cima (aberto do lado de quem chega)
f = CARACOL
for (xa, za, xb, zb) in [(f[0] - 0.04, f[2] - 0.04, f[1] - 0.04, f[2] - 0.04), (f[0] - 0.04, 27.92, f[0] - 0.04, f[3] + 0.04)]:
    for y, r, c in ((1.05, 0.025, AMARELO), (0.70, 0.013, ACO), (0.38, 0.013, ACO)):
        cano((xa, YP + y, za), (xb, YP + y, zb), r, c)
    n = max(1, round(math.hypot(xb - xa, zb - za) / 0.9))
    for k in range(n + 1):
        t = k / n
        cano((xa + (xb - xa) * t, YP, za + (zb - za) * t), (xa + (xb - xa) * t, YP + 1.05, za + (zb - za) * t), 0.022, ACO)

MATS = {"reboco": dict(tex="tex/reboco.png"), "cor": dict(), "epoxi": dict(tex="tex/epoxi.png", rough=0.22),
        "fibro": dict(tex="tex/fibro.png", double=True), "luz": dict(emissive=[1.0, 1.0, 1.0]), "vidro": dict(color=[0.6, 0.7, 0.75, 0.25], rough=0.05)}
write_glb(f"{OUT}/drops_andar2.glb", [("Andar2-col", B)], MATS)
print("drops_andar2.glb ok", {k: len(m.P) // 3 for k, m in B.items()})
