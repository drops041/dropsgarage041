"""CARROS NOVOS (30/12/2026) — segunda leva, mesma receita de ferramentas/carros_novos_2912.py (as funções são as de lá).
Uso: python3 ferramentas/carros_novos_3012.py PASTA_DOS_ORIGINAIS [id ...]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import carros_novos_2912 as B  # noqa: E402
from carros_novos_2912 import CINZA, ESC, METAL, PLAST, PRETO, S  # noqa: E402,F401

VID = (0.08, 0.09, 0.09, 0.4)
P = "M_2023_Volkswagen_Polo_GTI_"
CARROS = {
    "raposa": dict(arq="2004_volkswagen_fox.glb", nome="Raposa", preco=22000,
        motor=dict(cv=103, kgfm=14.5, giro_cv=5750, giro_torque=3250, corte=6300, tipo="aspirado", peso=1010),
        padrao=dict(cor="#b21d1d", acabamento="metal", placa="RAPOSA1", roda="gota", aro=17),
        sub="hatch altinho anos 2000 · suspensão a ar", comp=3.805, dx=-0.0197,
        emblemas=[("CROMO", (-0.09, 0.57, 1.9), (0.09, 0.72, 2.05)), ("CROMO", (-0.6, 0.875, -1.66), (0.6, 0.93, -1.59))],
        tampinha=[((-0.09, 0.87, -1.7), (0.09, 1.01, -1.6))], cintura=0.99,
        fica=[((.6, .28, -.5), (.7, 1.12, -.06))], corte={"F": [(.79, .262), (.80, .5), (.81, .75), (.812, .9), (.79, 1.0), (.75, 1.14), (.62, 1.205), (.42, 1.305), (.28, 1.355), (.10, 1.41), (0, 1.425), (-.2, 1.443),
                     (-.42, 1.447), (-.46, 1.44), (-.468, 1.42), (-.455, 1.1), (-.452, .9), (-.445, .75), (-.42, .55), (-.385, .36), (-.35, .30), (-.30, .285), (0, .275), (.4, .267)]},
        tira=["Carro_Freio", "Carro_Freio_Disco"], mat={
            "Carro_Pneu": ("PNEU__velho", None, 0, 0.8), "Carro_Roda": ("ARO__velho", None, 1, 0.3),
            "Carro_Plastico": ("INTERIOR__preto", PLAST, 0, 0.6), "Carro_Interno": ("INTERIOR__cabine", ESC, 0, 0.8),
            "Carro_Pintura": ("PAINT__lataria", None, 0, 0.4), "Carro_Cromado": ("CROMO__detalhes", (0.7, 0.7, 0.72), 1, 0.12),
            "Carro_Metal_Farol": ("REFLETOR__farol", (0.75, 0.75, 0.77), 1, 0.12), "Carro_Vidros": ("GLASS__vidros", VID, 0, 0.03),
            "Carro_Vidro_R": ("LENTE__frente", (0.9, 0.95, 1, 0.16), 0, 0.03), "Carro_Vidros_Vermelhos": ("TAIL__tras", (0.55, 0.02, 0.02), 0, 0.1),
            "Carro_Refletor_Farol": ("PISCA__canto", None, 0, 0.2), "Carro_Refletor_Farol_1": ("REFLETOR__parabola", None, 1, 0.1),
            "Carro_Refletor_Farol_2": ("REFLETOR__parabola2", None, 1, 0.1), "Carro_Espelhos": ("CROMO__espelhos", (0.8, 0.8, 0.82), 1, 0.05),
            "Carro_Refletor_Lanterna": ("TAIL__fundo", None, 0, 0.3), "Carro_Refletor_Lanterna_1": ("TAIL__fundo1", None, 0, 0.3),
            "Carro_Refletor_Lanterna_2": ("RE__tras", None, 0, 0.3), "Carro_Refletor_Lanterna_3": ("RE__tras2", None, 0, 0.3),
            "Carro_Metal_Lanterna_Traseira": ("REFLETOR__tras", None, 1, 0.2), "Carro_Vidro_Laranja": ("PISCA__tras", (0.9, 0.35, 0.02), 0, 0.1)}),
    "upa": dict(arq="2011_volkswagen_up.glb", nome="Upa", preco=38000,
        motor=dict(cv=105, kgfm=16.8, giro_cv=5000, giro_torque=1500, corte=6200, tipo="turbo", peso=950),
        padrao=dict(cor="#f0a020", acabamento="brilho", placa="UPAUPA1", roda="samurai", aro=16),
        sub="compacto turbinho · suspensão a ar", comp=3.60, tira=["material"],
        emblemas=[("CROMO|INTERIOR", (0.28, 0.77, -1.68), (0.43, 0.85, -1.6)), ("CROMO", (-0.14, 0.45, 1.82), (0.14, 0.53, 1.85)), ("CROMO", (-0.14, 0.51, -1.75), (0.14, 0.6, -1.7))],
        cintura=1.0, corte={"F": [(.765, .322), (.79, .45), (.79, .75), (.785, .88), (.765, .985), (.70, 1.14), (.58, 1.205), (.42, 1.285), (.24, 1.355), (.10, 1.385), (-.14, 1.405),
                              (-.335, 1.405), (-.297, 1.0), (-.29, .75), (-.275, .55), (-.262, .332)],
               "R": [(-.262, .332), (-.275, .55), (-.29, .75), (-.297, 1.0), (-.335, 1.405), (-.65, 1.41), (-1.04, 1.397), (-1.12, 1.35), (-1.175, 1.25), (-1.19, 1.15), (-1.19, 1.0),
                     (-1.165, .93), (-1.12, .83), (-1.0, .63), (-.88, .44), (-.80, .36), (-.74, .328)]},
        tampinha=[((-0.09, 0.66, 1.70), (0.09, 0.84, 1.83)), ((-0.075, 0.88, -1.69), (0.075, 1.02, -1.64))], mat={
            "Color_I05": ("PAINT__lataria", None, 0, 0.4), "Color_008": ("INTERIOR__preto", PLAST, 0, 0.6), "Color_009": ("preto_acetinado", PRETO, 0, 0.45),
            "Color_0091": ("INTERIOR__preto2", PRETO, 0, 0.6), "Color_001": ("CROMO__prata", (0.75, 0.75, 0.77), 1, 0.2), "FrontColor": ("CROMO__detalhes", (0.75, 0.75, 0.77), 1, 0.12),
            "Color_002": ("INTERIOR__claro", CINZA, 0, 0.7), "Color_007": ("INTERIOR__cinza", ESC, 0, 0.7), "Color_006": ("INTERIOR__cinza2", CINZA, 0, 0.7),
            "Color_001_1": ("GLASS__vidros", VID, 0, 0.03), "Color_000_1": ("LENTE__frente", (0.9, 0.95, 1, 0.16), 0, 0.03), "Color_004": ("INTERIOR__c4", CINZA, 0, 0.7),
            "Color_005": ("INTERIOR__c5", CINZA, 0, 0.7), "Color_C01": ("PISCA__cantos", None, 0, 0.1), "Color_A06": ("TAIL__a06", (0.55, 0.02, 0.02), 0, 0.12),
            "Color_A01_1": ("TAIL__a01", (0.55, 0.02, 0.02), 0, 0.12), "Color_A01_2": ("TAIL__tras", (0.55, 0.02, 0.02), 0, 0.1)}),
    "polar": dict(arq="2023_volkswagen_polo_gti.glb", nome="Polar GTX", preco=135000,
        motor=dict(cv=207, kgfm=32.6, giro_cv=5250, giro_torque=1500, corte=6500, tipo="turbo", peso=1290),
        padrao=dict(cor="#f2f2f0", acabamento="brilho", placa="POLAR01", roda="concava", aro=18),
        sub="hatch esportivo · suspensão a ar", comp=4.07,
        fica=[((.5, .45, -.26), (.72, 1.1, .08)), ((.5, .45, -.66), (.7, .7, -.2)), ((.5, .55, -1.1), (.7, 1.06, -.6))],
        cintura=1.0, corte={"F": [(.795, .313), (.82, .36), (.84, .55), (.845, .72), (.835, .85), (.81, .93), (.845, .94), (.88, .957), (.77, 1.04), (.59, 1.13), (.4, 1.235), (.23, 1.315),
                              (.08, 1.355), (-.12, 1.372), (-.335, 1.378), (-.265, 1.01), (-.262, .98), (-.23, .85), (-.22, .7), (-.225, .47), (-.215, .4), (-.225, .333)],
               "R": [(-.225, .333), (-.215, .4), (-.225, .47), (-.22, .7), (-.23, .85), (-.262, .98), (-.265, 1.01), (-.335, 1.378), (-.5, 1.378), (-.7, 1.368), (-.9, 1.352), (-.965, 1.345),
                     (-.985, 1.30), (-1.10, 1.06), (-1.13, .97), (-1.135, .92), (-1.12, .87), (-1.0, .66), (-.9, .49), (-.81, .355), (-.77, .333)]},
        emblemas=[("CROMO|INTERIOR", (-0.065, 0.595, 2.01), (0.065, 0.715, 2.08)), ("CROMO|INTERIOR", (-0.056, 0.83, -1.88), (0.056, 0.945, -1.855)), ("CROMO|vermelho", (-0.08, 0.78, -1.88), (0.085, 0.825, -1.85)),
                  ("CROMO", (-0.83, 0.825, 0.83), (-0.8, 0.845, 0.91)), ("CROMO", (0.8, 0.825, 0.83), (0.83, 0.845, 0.91))], tira=["Philippine_License_Plate_Recovered"], mat={
            P + "Rubber_Rough": ("PNEU__velho", None, 0, 0.8), P + "Rubber_Rough222": ("PNEU__velho2", None, 0, 0.8),
            P + "Carpaint_Simple_Onyx21": ("preto_brilhante", PRETO, 0, 0.25), P + "Carpaint_Simple_Ruby": ("PAINT__lataria", None, 0, 0.4),
            P + "black": ("INTERIOR__preto", PLAST, 0, 0.6), P + "black222": ("ARO__freio", None, 1, 0.3), P + "black4": ("vermelho_detalhe", (0.35, 0.01, 0.01), 0, 0.35),
            P + "steel3443": ("CROMO__aco", (0.65, 0.65, 0.67), 1, 0.2), P + "Material__2125677809": ("ARO__a", None, 1, 0.3), P + "Material__2125677808": ("ARO__b", None, 1, 0.3),
            P + "red2": ("MASCARA__tras", (0.03, 0.02, 0.02), 0, 0.3), P + "Red_Light": ("TAIL__tras", (0.55, 0.02, 0.02), 0, 0.12), P + "Material__2125671033": ("GLASS__vidros", VID, 0, 0.03),
            P + "Iron_Clean_Distorted": ("ARO__disco", None, 1, 0.3), P + "glasss2222": ("LENTE__frente", (0.9, 0.95, 1, 0.16), 0, 0.03), P + "red_glass": ("TAIL__lente", (0.5, 0.01, 0.01), 0, 0.08),
            P + "light": ("LUZ_head__farol", None, 0, 0.15), P + "mirror": ("CROMO__espelhos", (0.8, 0.8, 0.82), 1, 0.05), P + "12125659012": ("LUZ_head__milha", None, 0, 0.15),
            P + "red3": ("vermelho_friso", (0.5, 0.01, 0.01), 0, 0.3), P + "red": ("CROMO__escape", (0.5, 0.5, 0.52), 1, 0.25), P + "Chrome111": ("CROMO__c111", (0.8, 0.8, 0.82), 1, 0.1)}),
    "golg5": dict(arq="vwgolg5.glb", nome="G5", preco=35000, ordem=1, alivio=0.003,
        motor=dict(cv=104, kgfm=15.6, giro_cv=5250, giro_torque=2500, corte=6300, tipo="aspirado", peso=960),
        padrao=dict(cor="#58625f", acabamento="metal", cor2="#8a5cd6", placa="GOL5R18", roda="tsi", aro=18),
        sub="hatch 4 portas · suspensão a ar", comp=3.90, cintura=1.0, recuo=0.055, vai=[((.55, .3, -1.2), (.74, 1.06, .8))],
        tampinha=[((-0.066, 0.59, 1.95), (0.066, 0.735, 2.04)), ((-0.066, 0.76, -1.79), (0.066, 0.9, -1.75))],
        corte={"F": [(.79, .283), (.81, .42), (.82, .55), (.828, .68), (.82, .80), (.805, .9), (.785, .98), (.74, 1.06), (.655, 1.125), (.55, 1.19), (.42, 1.26), (.28, 1.32), (.15, 1.355),
                     (.05, 1.375), (-.1, 1.388), (-.28, 1.395), (-.25, 1.2), (-.212, .97), (-.20, .85), (-.192, .7), (-.192, .55), (-.198, .4), (-.203, .315)],
               "R": [(-.203, .315), (-.198, .4), (-.192, .55), (-.192, .7), (-.20, .85), (-.212, .97), (-.25, 1.2), (-.28, 1.395), (-.5, 1.392), (-.7, 1.382), (-.85, 1.365), (-.97, 1.33),
                     (-1.06, 1.28), (-1.13, 1.21), (-1.18, 1.14), (-1.2, 1.09), (-1.195, 1.03), (-1.17, .94), (-1.13, .85), (-1.09, .78), (-1.02, .70), (-.93, .6), (-.875, .53), (-.85, .46),
                     (-.835, .4), (-.82, .35), (-.79, .332)]}, mat={
            "bancos_4": ("INTERIOR__preto", PLAST, 0, 0.6), "auto_3": ("INTERIOR__cabine", ESC, 0, 0.7), "auto_22": ("PAINT__lataria", (1, 1, 1), 0, 0.4),
            "secondary_003": ("CROMO__prata", None, 1, 0.3), "Color_M00": ("CROMO__detalhes", (0.7, 0.7, 0.72), 1, 0.15), "Color_B08": ("TAIL__tras", (0.5, 0.02, 0.02), 0, 0.1),
            "Color_M01": ("REFLETOR__tras", (0.8, 0.8, 0.82), 1, 0.12), "bancos_2": ("INTERIOR__claro", CINZA, 0, 0.6), "auto_31": ("CROMO__b", None, 1, 0.3),
            "Translucent_Glass_Blue": ("TAIL__lente", (0.45, 0.01, 0.01), 0, 0.1), "Translucent_Glass_Tinted": ("LENTE__frente", (0.9, 0.95, 1, 0.16), 0, 0.03),
            "Translucent_Glass_Blue_1": ("INTERIOR__relogio", (0.05, 0.06, 0.08), 0, 0.2), "Translucent_Glass_Dark_Green": ("GLASS__vidros", VID, 0, 0.03),
            "Translucent_Glass_Gray": ("LENTE__cinza", (0.9, 0.95, 1, 0.2), 0, 0.03), "painel_4": ("INTERIOR__p4", None, 0, 0.5), "painel_5": ("INTERIOR__p5", None, 0, 0.5),
            "interior_4": ("INTERIOR__i4", CINZA, 0, 0.6)}),
}
ANDA = {"raposa": [49, 8.4], "upa": [51, 8.8], "polar": [64, 12.0], "golg5": [52, 8.6]}
MOTORISTA = {     # v = meio do volante, g = inclinação, r = raio, b = canto do assento com o encosto (perfil do banco cortado no meio)
    "golg5": {"v": [0.336, 0.879, 0.504], "g": 18.5, "r": 0.155, "b": [0.336, 0.455, 0.035]},
    "raposa": {"v": [0.343, 0.937, 0.408], "g": 26.0, "r": 0.163, "b": [0.343, 0.505, -0.04]},
    "upa": {"v": [0.332, 0.86, 0.395], "g": 11.3, "r": 0.138, "b": [0.31, 0.45, -0.1]},
    "polar": {"v": [0.399, 0.963, 0.42], "g": 16.0, "r": 0.131, "b": [0.36, 0.56, 0.08]},
}
B.CARROS = CARROS
SEPARA_RODA = ("upa", "golg5")          # pneu vem no mesmo material do resto: acha pelo formato


def separa_rodas(g):
    """acha os 4 pneus (peça redonda encostada no chão) e passa o que está dentro deles pra PNEU__velho / ARO__velho"""
    import numpy as np
    ms = g.j["materials"]
    pr = g.primitivas()
    P = np.concatenate([p["pw"] for p in pr])
    lo, hi = P.min(0), P.max(0)
    L = max(hi[0] - lo[0], hi[2] - lo[2])
    e = 0 if hi[0] - lo[0] > hi[2] - lo[2] else 2         # eixo do comprimento
    labs, pneus = [], []
    for p in pr:
        tri = p["idx"].reshape(-1, 3)
        lab = B.componentes(p["pw"] * 4.0 / L, tri)
        cs = {}
        for k in np.unique(lab):
            q = p["pw"][tri[lab == k]].reshape(-1, 3)
            a, b = q.min(0), q.max(0)
            cs[k] = (a, b)
            d = b - a
            if a[1] - lo[1] < 0.012 * L and 0.12 * L < d[1] < 0.2 * L and abs(d[1] / d[e] - 1) < 0.06:
                pneus.append((a, b))
        labs.append((p, tri, lab, cs))
    rodas = []
    for a, b in pneus:
        c = (a + b) / 2
        if not any(np.linalg.norm(c - x) < 0.05 * L for x, _ in rodas):
            rodas.append((c, (b[1] - a[1]) / 2))
    print("  pneus achados pelo formato:", len(rodas), [np.round((c - lo) / L, 3).tolist() + [round(r / L, 3)] for c, r in rodas])
    for n, cor in (("PNEU__velho", 0.03), ("ARO__velho", 0.6)):
        if not any(m.get("name") == n for m in ms):
            ms.append({"name": n, "pbrMetallicRoughness": {"baseColorFactor": [cor, cor, cor, 1], "metallicFactor": 0, "roughnessFactor": 0.8}})
    ip, ia = [next(i for i, m in enumerate(ms) if m.get("name") == n) for n in ("PNEU__velho", "ARO__velho")]
    o = 2 - e
    for p, tri, lab, cs in labs:
        qual = np.zeros(int(lab.max()) + 1, int)
        for k, (a, b) in cs.items():
            for c, r in rodas:
                if np.hypot(max(abs(a[1] - c[1]), abs(b[1] - c[1])), 0) < r * 1.03 and max(abs(a[e] - c[e]), abs(b[e] - c[e])) < r * 1.03 and abs((a[o] + b[o]) / 2 - c[o]) < 0.05 * L:
                    qual[k] = 1 if (b[1] - a[1]) > 1.9 * r else 2
        s = qual[lab]
        if not s.any():
            continue
        malha = next(m for m in g.j["meshes"] if any(x is p["prim"] for x in m["primitives"]))
        for v, mat in ((1, ip), (2, ia)):
            if (s == v).any():
                malha["primitives"].append(dict(p["prim"], attributes=dict(p["prim"]["attributes"]), material=mat, indices=B.ind(g, tri[s == v])))
        if (s == 0).any():
            p["prim"]["indices"] = B.ind(g, tri[s == 0])
        else:
            malha["primitives"] = [x for x in malha["primitives"] if x is not p["prim"]]


_prep = B.preparar


def preparar(cid, pasta, sai):
    _prep(cid, pasta, sai)
    if cid in SEPARA_RODA:
        g = B.GLB(sai)
        separa_rodas(g)
        B.compactar(g)                 # o importador mede pelos vértices: cada peça só com os dela
        g.salvar(sai)


B.preparar = preparar


def disco(g, c, n, r, mat, alto=0.006):
    """tampinha lisa (levemente abaulada) no lugar do emblema: centro, normal e raio"""
    import numpy as np
    n = n / np.linalg.norm(n)
    u = np.cross(n, [0, 1, 0]); u /= np.linalg.norm(u); v = np.cross(n, u)
    anel, V, N, T = 48, [], [], []
    perfil = [(1.0, -0.004), (1.0, 0.0), (0.94, 0.45 * alto), (0.7, 0.8 * alto), (0.35, 0.97 * alto), (0.0, alto)]
    for f_, h in perfil:
        for a in np.arange(anel) * 2 * np.pi / anel:
            d = u * np.cos(a) + v * np.sin(a)
            V.append(c + d * r * f_ + n * h)
            m = d * (1.0 if h <= 0 else 0.35 * f_) + n * (0.2 if h <= 0 else 1.0)
            N.append(m / np.linalg.norm(m))
    for i in range(len(perfil) - 1):
        for k in range(anel):
            a, b, c2, d2 = i * anel + k, i * anel + (k + 1) % anel, (i + 1) * anel + (k + 1) % anel, (i + 1) * anel + k
            T += [[a, b, c2], [a, c2, d2]]
    V, N, T = np.array(V), np.array(N), np.array(T)
    fn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    vira = (fn * N[T].mean(1)).sum(1) < 0
    T[vira] = T[vira][:, ::-1]
    B.nova_malha(g, "tampinha", V, T, mat, N)


def tampinhas(g, caixas):
    """tira TUDO que cabe na caixa (letras do emblema e o fundo picotado) e fecha com a tampinha lisa"""
    import numpy as np
    for lo, hi in caixas:
        pts = []
        for p in g.primitivas():
            tri = p["idx"].reshape(-1, 3)
            lab = B.componentes(p["pw"], tri)
            ok = np.ones(len(tri), bool)
            for k in np.unique(lab):
                q = p["pw"][tri[lab == k].ravel()]
                if (q.min(0) >= lo).all() and (q.max(0) <= hi).all():
                    ok[lab == k] = False
                    pts.append(q)
            if not ok.all():
                p["prim"]["indices"] = B.ind(g, tri[ok] if ok.any() else tri[:1] * 0)
        q = np.concatenate(pts)
        c = (q.min(0) + q.max(0)) / 2
        n = np.linalg.eigh(np.cov((q - q.mean(0)).T))[1][:, 0]
        s = np.sign(c[2])
        n = n if n[2] * s > 0 else -n
        n[0] = 0
        n /= np.linalg.norm(n)
        r = max(np.ptp(q[:, 0]), np.ptp(q @ np.cross(n, [1, 0, 0]))) / 2 + 0.002
        c = c + n * ((q - c) @ n).max()
        c[0] = 0
        disco(g, c - n * 0.002, n, r, B.material(g, "preto_tampinha", (0.02, 0.02, 0.022), 0, 0.22))
        print("  tampinha em", np.round(c, 3), "raio", round(float(r), 3))


def juntar(g):
    """peças com o mesmo material na mesma malha viram uma só (o Godot só aceita 256 por malha)"""
    import numpy as np
    for m in g.j["meshes"]:
        gr = {}
        for p in m["primitives"]:
            gr.setdefault((p.get("material"), "TEXCOORD_0" in p["attributes"]), []).append(p)
        novas = []
        for (mat, uv), ps in gr.items():
            if len(ps) == 1:
                novas.append(ps[0])
                continue
            at = {}
            for k in ("POSITION", "NORMAL") + (("TEXCOORD_0",) if uv else ()):
                at[k] = B.add_acc(g, np.concatenate([g.accessor(p["attributes"][k]) for p in ps]).astype(np.float32), "VEC2" if k == "TEXCOORD_0" else "VEC3")
            o, I = 0, []
            for p in ps:
                I.append(g.accessor(p["indices"]).ravel().astype(np.int64) + o)
                o += len(g.accessor(p["attributes"]["POSITION"]))
            novas.append({"attributes": at, "indices": B.ind(g, np.concatenate(I).reshape(-1, 3)), "material": mat})
        m["primitives"] = novas


_ajustar = B.ajustar


def ajustar(cid, c):
    arq = os.path.join(B.RAIZ, "modelos", "carros", cid + ".glb")
    if "dx" in c:                      # carro que veio fora do centro
        g = B.GLB(arq)
        next(x for x in g.j["nodes"] if x.get("name") == "CarroImportado")["matrix"][12] += c["dx"]
        g.salvar(arq)
    _ajustar(cid, c)
    if "tampinha" in c:
        g = B.GLB(arq)
        tampinhas(g, c["tampinha"])
        B.compactar(g)
        g.salvar(arq)


B.ajustar = ajustar


def aliviar(g, erro=0.0012, minimo=2500):
    """interior com malha exagerada (tela de alto-falante, costura): simplifica com erro de até 1,2 mm, sem mexer na lataria"""
    import meshoptimizer as mo
    import numpy as np
    from g4_4portas import add_acc, ind
    a = d = 0
    for p in g.primitivas():
        if p["mat"] is None or not g.j["materials"][p["mat"]]["name"].startswith("INTERIOR") or len(p["idx"]) < minimo * 3:
            continue
        at = p["prim"]["attributes"]
        if "TEXCOORD_0" in at and "baseColorTexture" in g.j["materials"][p["mat"]].get("pbrMetallicRoughness", {}):
            continue
        P = g.accessor(at["POSITION"]).astype(np.float32)[p["idx"]]
        N = g.accessor(at["NORMAL"]).astype(np.float32)[p["idx"]]
        esc = np.linalg.norm(p["W"][:3, 0])
        K = np.concatenate([np.round(P * esc / 2e-4), np.round(N * 12)], 1).astype(np.int64)
        _, r, i = np.unique(K, axis=0, return_index=True, return_inverse=True)
        V, M, F = P[r].copy(), N[r].copy(), i.ravel().astype(np.uint32)
        # solda as quinas pra simplificar por posição, mas guarda a normal de cada vértice
        n = np.zeros_like(F)
        q = mo.simplify(n, F, V, target_index_count=0, target_error=erro / esc / max(float(np.ptp(V, axis=0).max()), 1e-6))
        a, d = a + len(F) // 3, d + q // 3
        F = n[:q]
        u, F = np.unique(F, return_inverse=True)
        p["prim"]["attributes"] = {"POSITION": add_acc(g, V[u], "VEC3"), "NORMAL": add_acc(g, M[u], "VEC3")}
        p["prim"]["indices"] = ind(g, F.reshape(-1, 3))
    print("  interior aliviado: %d -> %d triângulos" % (a, d))


def acabar(cid):
    arq = os.path.join(B.RAIZ, "modelos", "carros", cid + ".glb")
    g = B.GLB(arq)
    aliviar(g, CARROS[cid].get("alivio", 0.0012))
    juntar(g)
    B.compactar(g)
    g.salvar(arq)
    print("  arquivo final: %.1f MB, %d malhas, no máximo %d peças numa malha" % (os.path.getsize(arq) / 1e6, len(g.j["meshes"]), max(len(m["primitives"]) for m in g.j["meshes"])))
B.ANDA.update(ANDA)

if __name__ == "__main__":
    import json
    pasta, ids = sys.argv[1], sys.argv[2:] or list(CARROS)
    cj = os.path.join(B.RAIZ, "carros.json")
    guarda = {c["id"]: c for c in json.load(open(cj, encoding="utf8"))}     # luzes e cofre já medidos não se perdem quando roda de novo
    for cid in ids:
        sys.argv = [sys.argv[0], pasta, cid]
        c = CARROS[cid]
        if "corte" in c:                # porta cortada pelo risco (ferramentas/cortar_portas.py), não pelas peças soltas
            c["pula"] = ["separar_portas.py", "portas.py", "forros.py", "vidros_portas.py"]
        B.main()
        if "corte" in c:
            from cortar_portas import cortar
            cortar(cid, c["corte"], c.get("fica", ()), c.get("vai", ()), c.get("cintura"), recuo=c.get("recuo", 0.0))
        acabar(cid)
    import re                         # carros.json no formato de sempre (lista de números numa linha só)
    lista = json.load(open(cj, encoding="utf8"))
    for cid in ids:                   # carro que substitui um antigo volta pro lugar dele na lista
        if "ordem" in CARROS[cid]:
            e = next(x for x in lista if x["id"] == cid)
            lista.remove(e)
            lista.insert(CARROS[cid]["ordem"], e)
    for e in lista:
        if e["id"] in ids:
            for k in ("cofre_vazio", "luzes"):
                if k in guarda.get(e["id"], {}):
                    e[k] = guarda[e["id"]][k]
            e["motorista"] = MOTORISTA[e["id"]]
    json.dump(lista, open(cj, "w", encoding="utf8"), ensure_ascii=False, indent=1)
    t = open(cj, encoding="utf8").read()
    n = r"-?[\d.]+(?:e-?\d+)?"
    t = re.sub(r"\[\s*((?:%s,\s*)*%s)\s*\]" % (n, n), lambda m: "[" + re.sub(r"\s+", " ", m.group(1)) + "]", t)
    open(cj, "w", encoding="utf8").write(t)
