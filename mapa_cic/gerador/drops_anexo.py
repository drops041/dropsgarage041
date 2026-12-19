"""(18/12 noite) ANEXO da Drops Garage: a oficina cresce pro terreno vazio da esquerda (de quem olha da rua)
e fica mais alta. Este arquivo gera só as peças novas (drops_anexo.glb, carregado junto com drops_garage.glb);
a parede velha da esquerda sai e o telhado sobe com ferramentas/oficina_maior.py.
Mesmas coordenadas do drops_garage.py: xr = direita de quem olha da rua (no modelo vira -X), lote cresce pra +Z.
uso: python3 drops_anexo.py pasta_blocos
"""
import sys, math
import numpy as np
from glb import MeshBuilder, write_glb

OUT = sys.argv[1]


def lin(rgb, a=1.0):
    return [(c / 255.0) ** 2.2 for c in rgb] + [a]


def P(xr, y, z):
    return np.array([-xr, y, z], float)


UVS = {"epoxi": (3, 3), "parede_preta": (3.0, 3.0), "madeira": (2, 2), "fibro": (2, 2), "luz": (1, 1), "reboco": (4, 4),
       "cor": (1, 1)}


def face(mb, mat, corners, n, col):
    us, vs = UVS[mat]
    uv = []
    for (xr, y, z) in corners:
        if abs(n[2]) > 0.5: uv.append((xr / us, 1 - y / vs))
        elif abs(n[0]) > 0.5: uv.append((z / us, 1 - y / vs))
        else: uv.append((xr / us, z / vs))
    mb.quad([P(*c) for c in corners], uv, col, P(*n))


def box(B, mat, x0, x1, y0, y1, z0, z1, col, skip=()):
    c = lin(col) if isinstance(col, tuple) else col
    mb = B[mat]
    if "f" not in skip: face(mb, mat, [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, -1), c)
    if "b" not in skip: face(mb, mat, [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1), c)
    if "l" not in skip: face(mb, mat, [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], (-1, 0, 0), c)
    if "r" not in skip: face(mb, mat, [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)], (1, 0, 0), c)
    if "t" not in skip: face(mb, mat, [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], (0, 1, 0), c)


B = {k: MeshBuilder() for k in UVS}
CINZA_ESC = (92, 94, 98)
PRETO = (24, 24, 27)
LOT1 = 5.2
XC0 = -4.6              # parede velha da esquerda (sai)
XE = -8.2               # parede nova da esquerda (o terreno vazio)
ZO0, ZO1 = 13.5, 28.5   # oficina
HO = 4.5                # pé-direito novo (era 3,4)
HV = 3.4                # altura antiga (o oficina_maior.py sobe tudo de 3,4 pra 4,5)

# piso de epóxi do anexo
face(B["epoxi"], "epoxi", [(XE, 0.025, ZO0), (XC0, 0.025, ZO0), (XC0, 0.025, ZO1), (XE, 0.025, ZO1)], (0, 1, 0), lin((150, 154, 158)))
# parede nova da esquerda (preta por dentro), com 3 vitrôs no alto
VIT = [(15.6, 17.8), (19.9, 22.1), (24.2, 26.4)]
YV0, YV1 = 3.0, 4.0
zs = [ZO0]
for a, b in VIT:
    zs += [a, b]
zs.append(ZO1)
for k in range(0, len(zs), 2):      # trechos inteiros entre os vitrôs
    face(B["cor"], "cor", [(XE, 0, zs[k]), (XE, 0, zs[k + 1]), (XE, HO, zs[k + 1]), (XE, HO, zs[k])], (1, 0, 0), lin(PRETO))
for a, b in VIT:                    # embaixo e em cima do vitrô
    face(B["cor"], "cor", [(XE, 0, a), (XE, 0, b), (XE, YV0, b), (XE, YV0, a)], (1, 0, 0), lin(PRETO))
    face(B["cor"], "cor", [(XE, YV1, a), (XE, YV1, b), (XE, HO, b), (XE, HO, a)], (1, 0, 0), lin(PRETO))
    # vidro canelado (claro, deixa entrar luz) + caixilho
    face(B["luz"], "luz", [(XE - 0.08, YV0, a), (XE - 0.08, YV0, b), (XE - 0.08, YV1, b), (XE - 0.08, YV1, a)], (1, 0, 0), lin((205, 214, 220)))
    face(B["luz"], "luz", [(XE - 0.08, YV0, a), (XE - 0.08, YV0, b), (XE - 0.08, YV1, b), (XE - 0.08, YV1, a)], (-1, 0, 0), lin((150, 158, 165)))
    for zz in np.linspace(a, b, 5):
        box(B, "cor", XE - 0.1, XE - 0.04, YV0, YV1, zz - 0.02, zz + 0.02, (60, 62, 66))
    for yy in (YV0, YV1):
        box(B, "cor", XE - 0.1, XE - 0.04, yy - 0.025, yy + 0.025, a, b, (60, 62, 66))
    # vão na parede (espessura) pra não ficar furo
    box(B, "reboco", XE - 0.2, XE, YV0 - 0.02, YV0, a, b, (165, 165, 162), skip=("f", "b"))
    box(B, "reboco", XE - 0.2, XE, YV1, YV1 + 0.02, a, b, (165, 165, 162), skip=("f", "b"))
# parede de fora (reboco) do lado do terreno, com o recorte dos vitrôs
for k in range(0, len(zs), 2):
    face(B["reboco"], "reboco", [(XE - 0.2, 0, zs[k] if k else ZO0 - 0.2), (XE - 0.2, 0, zs[k + 1] if k + 1 < len(zs) - 1 else ZO1 + 0.2),
                                 (XE - 0.2, HO, zs[k + 1] if k + 1 < len(zs) - 1 else ZO1 + 0.2), (XE - 0.2, HO, zs[k] if k else ZO0 - 0.2)],
         (-1, 0, 0), lin((165, 165, 162)))
for a, b in VIT:
    face(B["reboco"], "reboco", [(XE - 0.2, 0, a), (XE - 0.2, 0, b), (XE - 0.2, YV0, b), (XE - 0.2, YV0, a)], (-1, 0, 0), lin((165, 165, 162)))
    face(B["reboco"], "reboco", [(XE - 0.2, YV1, a), (XE - 0.2, YV1, b), (XE - 0.2, HO, b), (XE - 0.2, HO, a)], (-1, 0, 0), lin((165, 165, 162)))
box(B, "reboco", XE - 0.2, XE, HO - 0.01, HO, ZO0 - 0.2, ZO1 + 0.2, (165, 165, 162), skip=("l", "r", "f", "b"))
# frente do anexo (fecha o terreno; o vão da oficina continua só do corredor pra dentro)
face(B["cor"], "cor", [(XE, 0, ZO0), (XC0, 0, ZO0), (XC0, HO, ZO0), (XE, HO, ZO0)], (0, 0, 1), lin(PRETO))
box(B, "reboco", XE - 0.2, XC0 - 0.2, 0, HO, ZO0 - 0.2, ZO0, (165, 165, 162), skip=("b",))
# corredor: o muro alto da esquerda volta só até a oficina (antes ia até o fundo)
box(B, "reboco", XC0 - 0.2, XC0, 0, 3.3, 0.22, ZO0 - 0.2, CINZA_ESC)
# fundo do anexo: parede preta por dentro, reboco por fora
face(B["parede_preta"], "parede_preta", [(XE, 0, ZO1), (XC0, 0, ZO1), (XC0, HO, ZO1), (XE, HO, ZO1)], (0, 0, -1), lin((255, 255, 255)))
box(B, "reboco", XE - 0.2, XC0 + 0.01, 0, HO, ZO1, ZO1 + 0.2, CINZA_ESC, skip=("f",))
# parede de fora da direita (vizinho): sobe de 3,0 até o telhado novo
box(B, "reboco", LOT1, LOT1 + 0.2, 3.0, HO, ZO0, ZO1 + 0.2, (165, 165, 162), skip=("l",))
# telhado do anexo: mesmo plano do telhado da oficina (que sobe 1,1 m)
DH = HO - HV
face(B["fibro"], "fibro", [(XE - 0.2, HV + DH + 0.05, ZO0 - 0.6), (XC0 - 0.2, HV + DH + 0.05, ZO0 - 0.6), (XC0 - 0.2, HV + DH + 0.55, ZO1 + 0.2),
                            (XE - 0.2, HV + DH + 0.55, ZO1 + 0.2)], (0, 1, 0), lin((120, 122, 120)))
for k in range(9):   # caibros
    zz = ZO0 + 0.6 + k * 1.75
    box(B, "madeira", XE, XC0, HO - 0.12, HO, zz, zz + 0.12, (58, 44, 32))
for xx in (-6.6, -4.65):
    box(B, "madeira", xx, xx + 0.1, HO - 0.25, HO - 0.12, ZO0, ZO1, (52, 40, 30))
box(B, "madeira", XE, XC0, HO - 0.3, HO, ZO0 - 0.15, ZO0 + 0.05, (40, 32, 26))   # viga da frente
# luminárias de tubo no anexo
def tubo(x0, z0, x1, z1, y=HO - 0.45):
    c = ((x0 + x1) / 2, (z0 + z1) / 2); L = math.hypot(x1 - x0, z1 - z0); ang = math.atan2(z1 - z0, x1 - x0)
    ax = np.array([math.cos(ang), math.sin(ang)]); bx = np.array([-ax[1], ax[0]])
    cs = [np.array(c) + ax * s1 * L / 2 + bx * s2 * 0.035 for s1, s2 in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for (y0, nn) in ((y, (0, -1, 0)), (y + 0.06, (0, 1, 0))):
        B["luz"].quad([P(q[0], y0, q[1]) for q in cs], [(0, 0)] * 4, lin((255, 255, 255)), P(*nn))
    for k2 in range(4):
        q0, q1 = cs[k2], cs[(k2 + 1) % 4]
        B["luz"].quad([P(q0[0], y, q0[1]), P(q1[0], y, q1[1]), P(q1[0], y + 0.06, q1[1]), P(q0[0], y + 0.06, q0[1])], [(0, 0)] * 4, lin((255, 255, 255)))
for zz in (16.5, 21.0, 25.5):
    tubo(-7.4, zz, -5.2, zz)
# faixa amarela no chão marcando a vaga nova
for xr0 in (-7.7, -5.0):
    box(B, "cor", xr0, xr0 + 0.1, 0.026, 0.034, 15.0, 27.0, (255, 205, 0))

MATS = {"reboco": dict(tex="tex/reboco.png"), "cor": dict(), "epoxi": dict(tex="tex/epoxi.png", rough=0.22),
        "parede_preta": dict(tex="tex/parede_preta.png"), "madeira": dict(tex="tex/madeira.png"),
        "fibro": dict(tex="tex/fibro.png", double=True), "luz": dict(emissive=[1.0, 1.0, 1.0])}
write_glb(f"{OUT}/drops_anexo.glb", [("Anexo-col", B)], MATS)
print("drops_anexo.glb ok")
