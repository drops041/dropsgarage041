#!/usr/bin/env python3
"""RODAS DA 2ª LEVA (29/12) — coleção que o dono escolheu no Sketchfab. Usa o mesmo formato e o mesmo alinhamento de rodas_2912.py
e mais: a face é sempre o lado +eixo do arquivo, tira parafuso escondido atrás, simplifica as muito pesadas (erro de até 0,1% do raio)
e troca o logotipo da marca por uma tampa lisa com a gota da Drops.
uso: rodas_3012.py pasta_dos_glb [ids]"""
import os
import sys

import meshoptimizer as mo
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import re  # noqa: E402

import roda_gota as RG  # noqa: E402
from rodas_2912 import alinhar, carregar, gravar  # noqa: E402

ALB, JON = "Alborz Darian / Sketchfab Standard", "jonver87 / CC BY 4.0"
# id: (nome no jogo, arquivo, regex que sai, {regex: classe}, tampa (raio, altura na largura 0..1 ou None = mede sozinho) ou None, autor)
RODAS = {
    "bav5": ("Bávaro 5", "bmw_style_5_wheel_unofficial", r"logo", {}, (0.142, 0.803), ALB),
    "bav12": ("Bávaro Aço 12", "bmw_style_12_wheel_unofficial", r"$^", {}, (0.186, None), ALB),
    "bav16": ("Bávaro 16", "bmw_style_16_wheel_unofficial", r"logo", {}, (0.142, 0.773), ALB),
    "bav74": ("Bávaro 74", "bmw_style_74_wheel_unofficial", r"logo", {}, (0.137, 0.840), ALB),
    "bav128": ("Bávaro 128", "bmw_style_128_wheel_unofficial", r"logo", {}, (0.112, 0.763), ALB),
    "bav271": ("Bávaro 271", "bmw_style_271_wheel_unofficial", r"logo", {}, (0.137, 0.842), ALB),
    "bav295": ("Bávaro 295", "bmw_style_295_wheel_unofficial", r"logo", {}, (0.137, 0.863), ALB),
    "bav406": ("Bávaro 406", "bmw_style_406_wheel_unofficial", r"logo", {"Machined": "LIP", "Black": "RIM"}, (0.150, 0.902), ALB),
    "bav444": ("Bávaro 444", "bmw_style_444_wheel_unofficial", r"logo|i_blue", {"Machined": "LIP", "Black": "RIM"}, (0.108, 0.850), ALB),
    "bav858": ("Bávaro 858", "bmw_style_858m_wheel_unofficial", r"logo|M_badge", {"Machined": "LIP", "Black": "RIM"}, (0.115, 0.832), ALB),
    "bav862": ("Bávaro 862", "bmw_style_862i_wheel_unofficial", r"logo", {"Machined": "LIP", "Dark": "RIM"}, (0.108, 0.844), ALB),
    "raio527": ("H-Raio 527", "hre_527m_wheel_unofficial", r"logo", {}, (0.115, 0.655), ALB),
    "raio201": ("H-Raio 201", "hre_p201_wheel_unofficial", r"logo", {}, (0.115, 0.764), ALB),
    "ciber": ("Ciber Raio", "unplugged_cybrspoke_wheel_unofficial", r"Center_cap", {}, (0.118, 0.812), ALB),
    "fiosolto": ("Fio Solto 01", "unplugged_up-01_wheel_unofficial", r"\|white|\|chrome|gloss_black", {"screw": "BOLT", "steel": "LIP"}, (0.122, 0.905), ALB),
    "triade": ("Tríade", "advan_a3a", r"\|black$|Material\.006", {r"\|material$": "RIM", "Material_00[78]": "BOLT"}, (0.190, 0.840), JON),
    "leque": ("Leque Duplo", "asanti_af510", r"cap_logo|glass|Material_010", {"chrome": "RIM", r"Material\.002": "LIP"}, (0.108, 0.760), JON),
    "agulha14": ("Agulha 14", "avant_garde_f450", r"cap2|Material\.003|Material\.004|Material_007|Material_008", {"bolts": "BOLT", r"Material\.002": "LIP", "Untitled": "BARREL", r"\|Material$": "RIM"}, (0.140, 0.645), JON),
    "forja16": ("Forjada 16", "brixton_forged_cm16", r"Material_004|Material_002$", {"Material_003": "BOLT", "WHEEL_001": "LIP", "dark": "BARREL", "WHEEL": "RIM"}, (0.122, 0.795), JON),
    "apache": ("Apache 4", "enkei_apache_2", r"Material\.002$", {r"Material\.004": "RIM", r"Material\.0(10|09|08|06)": "BOLT"}, (0.146, 0.912), JON),
    "seisdupla": ("Seis Duplas", "enkei_rpt1", r"Material\.001", {}, (0.196, 0.715), JON),
    "rali5": ("Rali 5", "fifteen52_rally_sport", r"\|material$|Material\.001", {}, (0.133, 0.880), JON),
    "afiada": ("Afiada 5", "forgiato_affilato_ecl", r"\|None|Material\.008|Material_01[01]|Material\.00[356]", {r"Material\.010": "BOLT"}, (0.110, 0.432), JON),
    "grelha": ("Grelha 15", "rotiform_bm1", r"Material\.002$", {r"Material\.006": "BOLT", r"Material\.005": "LIP", r"Material_002": "BARREL"}, (0.104, 0.800), JON),
    "colmeia": ("Colmeia", "rotiform_lhr", r"cap_logo", {r"Material\.004": "BOLT", r"Material\.005": "LIP", "WHEEL_LIP": "LIP", "Material_002": "BARREL"}, (0.130, 0.488), JON),
    "vazada5": ("Vazada 5", "rotiform_usf", r"Material\.001", {"WHEEL_LIP": "LIP", "Material_002": "BARREL", "wheel": "RIM"}, (0.116, 0.672), JON),
    "catavento": ("Cata-Vento", "rotiform_wrg", r"$^", {"bolts": "BOLT", "WHEEL_LIP": "LIP", "Material_002": "BARREL", "wheel": "RIM"}, (0.100, 0.632), JON),
    "folha5": ("Cinco Folhas", "rotiform_wro", r"cap_logo", {r"Material\.001": "BOLT", r"Material\.002": "LIP", "WHEEL_LIP": "LIP", "Material_002": "BARREL"}, (0.125, 0.470), JON),
    "petala5": ("Pétala 5", "skol_wheels_sk18", r"Material_00[467]|\|Material$|Material_012", {"Material_010": "BOLT", "Material_003": "LIP", "Material_002": "BARREL", "wheel": "RIM"}, (0.135, 0.478), JON),
    "discof": ("Disco Fórmula", "velare_vlr_f1", r"\|material$", {"chrome": "LIP"}, (0.146, 0.826), JON),
    "tresraios": ("Três Raios SL", "volk_te37sl_3spoke", r"Material\.002", {r"Material$|Material\.003": "BOLT"}, (0.126, None), JON),
    "agulha10": ("Agulha 10", "vorsteiner_v-ff109", r"Material\.00[135]", {}, (0.112, 0.793), JON),
    "fluxo405": ("Fluxo 405", "vorsteiner_vfe405", r"None|Material\.00[45]", {}, (0.128, 0.832), JON),
    "raios16": ("Raios 16", "vorsteiner_vfe_402", r"Material\.002$", {}, (0.122, 0.822), JON),
    "precisa301": ("Precisão 301", "vossen_vps301", r"WHITE|RED", {"chrome": "BOLT"}, (0.105, 0.806), JON),
    "precisa302": ("Precisão 302", "vossen_vps302", r"WHITE|\|material$", {"chrome": "BOLT"}, (0.122, 0.746), JON),
    "flor5": ("Flor 5", "weds_kranze_ratzinger", r"dark_color|Material_007", {"Material_004": "BOLT", "Material_00[35]": "LIP", r"\|Material$": "BARREL", "wheel": "RIM"}, (0.104, 0.578), JON),
    "equipe2": ("Equipe 02", "work_equip_02", r"EQ_carpaint|RK_chrome", {"black": "BARREL"}, (0.128, 0.722), JON),
    "europa": ("Europa", "work_euroline_dh", r"Material\.001$", {r"Material\.002": "BOLT", r"Material\.003": "LIP", "Untitled": "BARREL", r"Material\.004": "RIM"}, (0.166, 0.692), JON),
    "clareza": ("Clareza 7", "work_ls_chiarezza_suv", r"Material_005|\|None|Material_004", {"Material_007": "BOLT", "Material_002": "LIP", "wheel": "RIM", r"\|Material$": "BOLT"}, (0.108, 0.500), JON),
    "estrelakf": ("Estrela KF", "work_vs-kf", r"Material\.003|cap_glass|Material_007", {"gold": "BOLT", r"Material\.005": "BARREL", r"Material\.002": "LIP", "wheel": "RIM"}, (0.126, 0.546), JON),
    "vento5": ("Vento 5", "3d_vossen_lc104t", r"setka|Material\.003|Tex_1315", {r"Material\.002": "LIP", r"\|Material$": "BOLT"}, (0.124, 0.690), JON),
    "mira": ("Mira G2", "aimgain_g2m", r"Material\.002$", {r"Material\.004": "BOLT", "WHEEL_LIP": "LIP", "Material_002": "BARREL"}, (0.122, 0.677), JON),
    "renda": ("Renda 28", "asanti_af828", r"glass|Material_00[34589]|unnamed|Material\.004", {"bolts": "BOLT", "barrel": "BARREL", "Material_0(11|06|07|02)": "LIP", r"Material\.002": "RIM"}, (0.134, 0.716), JON),
    "forjagt": ("Forjada GT", "free_forged_wheels_porsche_911_gt3_992", r"$^", {}, None, "3dlakour / CC BY 4.0"),
    "raiof4": ("H-Raio F4", "hre_ff04", r"cap_texture|Material\.003", {"chrome": "BOLT"}, (0.118, 0.868), JON),
    "eletra": ("Eletra 14", "rim_forged_wheel_porsche_taycan__audi_e-tron_gt", r"$^", {}, (0.150, None), "3dlakour / CC BY 4.0"),
    "aerodisco": ("Aero Disco", "rotiform_aerodisc", r"Material_00[234]", {"Default": "RIM", "Material_001": "BARREL"}, (0.178, 0.822), JON),
    "ventoinha": ("Ventoinha", "rotiform_ccv", r"Material\.007", {r"Material\.004": "BOLT", r"wheel\.001": "LIP", "Material_002": "BARREL", "wheel": "RIM"}, (0.152, 0.744), JON),
    "furada12": ("Furada 12", "rotiform_hvn", r"cap_logo", {r"Material\.004": "BOLT", "cap_black|WHEEL_LIP": "LIP", "Material_002": "BARREL", "wheel": "RIM"}, (0.130, 0.394), JON),
    "petalac": ("Pétala Curva", "rotiform_klu", r"Material\.005", {"bolts": "BOLT", "WHEEL_LIP": "LIP", "Material_002": "BARREL", r"wheel|Material\.001": "RIM"}, (0.144, 0.773), JON),
    "ipsilon": ("Ípsilon 5", "rotiform_kps", r"\|logo", {"wheel_002": "LIP"}, (0.112, 0.863), JON),
    "turbo12": ("Turbo 12", "rotiform_ozr", r"cap_logo", {r"Material\.005": "LIP"}, (0.132, 0.906), JON),
    "galho5": ("Galho 5", "rotiform_sna", r"\|material$", {r"Material\.00[34]": "LIP", r"Material\.005": "BARREL", "wheel": "RIM"}, (0.106, 0.622), JON),
    "vazado16": ("Disco Vazado", "rotiform_vce", r"\|material$", {"cap_plastic": "LIP"}, (0.104, 0.803), JON),
    "trevo": ("Trevo 7", "rotiform_zmo", r"Material\.005", {"bolts": "BOLT", "WHEEL_LIP": "LIP", "Material_002": "BARREL", r"Material\.00[12]": "RIM"}, (0.118, 0.585), JON),
    "malha65": ("Malha 65", "savini_sv65", r"glass|\|None|Material_002", {"bolts": "BOLT", "barrel": "BARREL", "Material_008": "LIP", "Material_001": "LIP", r"\|Material$": "RIM"}, (0.126, 0.636), JON),
    "alemao5": ("Alemão 5", "ssr_koenig", r"cap_logo|Material_007", {r"Material\.00[12]": "BOLT", r"WHEEL_LIP|Material\.006": "LIP", "Material_002": "BARREL", "wheel": "RIM"}, (0.136, 0.736), JON),
    "genese5": ("Gênese 5", "vossen_gns-1", r"Material\.00[34]", {r"\|Material$": "BOLT"}, (0.100, 0.776), JON),
    "helice7": ("Hélice 7", "vossen_lc108t", r"WHITE|\|material$|Material\.001", {r"wheel\.002": "LIP", r"wheel3|\|Material$": "BOLT"}, (0.124, 0.796), JON),
    "etiqueta4": ("Etiqueta 4", "work_import_label_al4", r"Material\.002", {r"Material\.003": "LIP", r"Material\.004": "BARREL"}, (0.124, 0.897), JON),
    "trampoxx": ("Trampo XX", "work_vs-xx_car_rim", r"logo_vs|\|material$", {"lugs|bolts": "BOLT", "metal": "LIP", "paint": "RIM"}, (0.114, 0.846), "LynxCG / CC BY 4.0"),
    # rodas originais dos carros novos (separadas do carro por roda_do_carro.py: o_<carro>.glb)
    "raposa5": ("Raposa 15", "o_raposa", r"Pneu|Cromado", {"Plastico": "BOLT", "Roda": "RIM"}, (0.125, None), "tonielpro520 / CC BY 4.0"),
    "polar18": ("Polar 18", "o_polar", r"Rubber|black|Material__|Iron", {"steel": "LIP", "Onyx": "RIM"}, (0.140, None), "tonielpro520 / CC BY 4.0"),
    "upa14": ("Upa 14", "o_upa", r"Color_00[78]", {"Color_002": "BARREL", "Color_001": "RIM"}, (0.290, None), "tonielpro520 / CC BY 4.0"),
    "calotag5": ("Calota G5", "o_golg5", r"bancos|auto", {"secondary": "RIM"}, (0.110, None), "GARAGISTA / CC BY 4.0"),
}
# roda de peça única: o raio vai quase até a beirada, então a aba polida é só o filete de fora
FILETE = {c: 0.945 for c in ("bav16", "bav74", "bav128", "bav271", "bav295", "raio527", "raio201", "ciber", "rali5", "discof", "agulha10", "fluxo405", "raios16", "precisa301", "precisa302", "tresraios", "seisdupla",
                             "vento5", "raiof4", "eletra", "forjagt", "ipsilon", "turbo12", "vazado16", "genese5", "helice7", "etiqueta4")}
SO_FACE = {"polar18": 1.045, "calotag5": 1.055, "raposa5": 1.04, "upa14": 1.05}      # quanto o aro passa da face
FINO = {"vazado16": (0.0004, 40000), "aerodisco": (0.0004, 40000), "vento5": (0.0005, 30000), "discof": (0.0003, 45000), "bav12": (0.0005, 26000)}          # superfície lisa grande: menos simplificação
# letreiro de fábrica cortado na chapa: vira plaquinha com DROPS por cima (acha o lugar pelas letras que saíram)
PLACA = {"triade": r"\|black$", "rali5": r"\|material$", "equipe2": r"EQ_carpaint", "renda": r"unnamed|Material\.004"}
VIRA = {"apache": r"Material\.004"}          # peça que veio do avesso no arquivo
DUPLA = {"apache": r"Material\.003"}         # peça com parte do avesso: entra dos dois lados
GRAVADO = {"raio527": (0.72, 0.235, 19.0, 0.105, 0.026)}      # nome gravado no raio: (x, y da foto de frente, inclinação em graus, meia largura, meia altura), raio = 1
ERRO, TETO = 0.0010, 22000          # erro (raio = 1) e meta de triângulos por roda


def tampa(R, xb):
    """tampa lisa abaulada com a gota da Drops"""
    for m in RG.MALHAS.values():
        m[0].clear(); m[1].clear()
    ab = 0.10 * R
    cup = lambda r: xb + 0.006 + ab * (1 - (np.asarray(r) / R) ** 2)
    RG.torno("LIP", [(R, xb - 0.16), (R, xb), (R * 0.985, xb + 0.006), (R * 0.95, xb + 0.006)], 64, 25)
    RG.torno("RIM", [(R * 0.95, xb + 0.006), (R * 0.935, float(cup(R * 0.935)))] + [(q, float(cup(q))) for q in np.linspace(R * 0.92, 0.0, 9)], 64, 25)
    RG.emblema(cup, 3.4 * R)
    return [(k, np.concatenate(m[0]).reshape(-1, 3, 3), np.concatenate(m[1]).reshape(-1, 3, 3)) for k, m in RG.MALHAS.items() if m[0]]


def macia(P, T, quina=34.0):
    """normal macia, menos nas quinas mais vivas que 'quina' graus (3 por triângulo)"""
    F = P[T]
    fn = np.cross(F[:, 1] - F[:, 0], F[:, 2] - F[:, 0])
    u = fn / np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-15)
    ar = np.linalg.norm(fn, axis=1)
    v = T.ravel()
    o = np.argsort(v, kind="stable")
    ini = np.searchsorted(v[o], np.arange(len(P) + 1))
    lim = np.cos(np.radians(quina))
    n = np.zeros((len(v), 3))
    for k in range(len(P)):
        c = o[ini[k]:ini[k + 1]]
        if len(c):
            f = c // 3
            M = (u[f] @ u[f].T) > lim
            M |= (ar[f] < 2e-6)[:, None]              # lasca sem área: pega a normal da vizinhança
            n[c] = M.astype(float) @ fn[f]
    return (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-15)).reshape(-1, 3, 3)


def fatiar(V, N, f, val):
    """corta os triângulos que atravessam f = val (f por vértice), pra divisa entre as partes ficar limpa"""
    d = f(V) - val
    lado = d > 0
    cruza = lado.any(1) & ~lado.all(1)
    VV, NN = [V[~cruza]], [N[~cruza]]
    for v, n, e, l in zip(V[cruza], N[cruza], d[cruza], lado[cruza]):
        k = int(np.where(l == (l.sum() == 1))[0][0])          # o vértice que está sozinho de um lado
        a, b, c = k, (k + 1) % 3, (k + 2) % 3
        t1, t2 = e[a] / (e[a] - e[b]), e[a] / (e[a] - e[c])
        p, q = v[a] + (v[b] - v[a]) * t1, v[a] + (v[c] - v[a]) * t2
        m, o = n[a] + (n[b] - n[a]) * t1, n[a] + (n[c] - n[a]) * t2
        VV.append(np.array([[v[a], p, q], [p, v[b], v[c]], [p, v[c], q]]))
        NN.append(np.array([[n[a], m, o], [m, n[b], n[c]], [m, n[c], o]]))
    return np.concatenate(VV), np.concatenate(NN)


def pontos_gravacao(V, B, e, s, onde):
    """nome gravado na chapa: devolve os pontos do retângulo dele, na altura da chapa, pra plaquinha cobrir"""
    x, y, ang, mx, my = onde
    o = [(e + 1) % 3, (e + 2) % 3]                  # eixos do arquivo: pra direita e pra cima de quem olha de frente
    p = np.zeros(3); p[o[0]], p[o[1]] = x, y
    d = np.zeros(3); d[o[0]], d[o[1]] = np.cos(np.radians(ang)), np.sin(np.radians(ang))
    c, d = np.array([B[1] @ p * s, B[2] @ p]), np.array([B[1] @ d * s, B[2] @ d])
    t = np.array([-d[1], d[0]])
    q = V.reshape(-1, 3)
    a, b = (q[:, 1:] - c) @ d, (q[:, 1:] - c) @ t
    topo = np.percentile(q[(np.abs(a) < mx) & (np.abs(b) < my), 0], 99)
    g = [c + d * i * mx + t * j * my for i in np.linspace(-1, 1, 9) for j in (-1, 0, 1)]
    return np.array([[topo, *w] for w in g])


def plaquinha(P):
    """plaquinha arredondada com DROPS em cima do letreiro que saiu (P = pontos das letras, já no formato do jogo)"""
    from shapely.geometry import box
    q = P[:, 1:]
    c = (q.min(0) + q.max(0)) / 2
    w, E = np.linalg.eigh(np.cov((q - q.mean(0)).T))
    d1 = E[:, 1]
    d2 = np.array([-d1[1], d1[0]])
    if d2 @ c < 0:
        d1, d2 = -d1, -d2
    a, b = (q - c) @ d1, (q - c) @ d2
    c = c + d1 * (a.min() + a.max()) / 2 + d2 * (b.min() + b.max()) / 2
    L, H = np.ptp(a) + 0.045, np.ptp(b) + 0.030
    x0 = P[:, 0].max()
    raio = np.linalg.norm(c)
    for m in RG.MALHAS.values():
        m[0].clear(); m[1].clear()

    def mapa(alt):
        def f(U, h):
            if raio > 0.8:                            # na aba: acompanha a curva
                ang = np.arctan2(c[1], c[0]) - U[:, 0] / raio * (1 if c[0] * d1[1] - c[1] * d1[0] < 0 else -1)
                y, z = (raio + U[:, 1]) * np.cos(ang), (raio + U[:, 1]) * np.sin(ang)
            else:
                y, z = c[0] + U[:, 0] * d1[0] + U[:, 1] * d2[0], c[1] + U[:, 0] * d1[1] + U[:, 1] * d2[1]
            return np.stack([np.full(len(U), x0 + alt) + h, y, z], 1)
        return f
    r = H * 0.28
    RG.relevo(box(-L / 2 + r, -H / 2 + r, L / 2 - r, H / 2 - r).buffer(r, 8).segmentize(0.02), 0.016, "RIM", None, mapa(-0.010))
    k = min(L * 0.72, H * 0.60 * 4.4)
    t = RG.texto("DROPS", k, 0.0)
    y0, y1 = t.bounds[1], t.bounds[3]
    from shapely.affinity import translate
    RG.relevo(translate(t, 0, -(y0 + y1) / 2).segmentize(0.02), 0.006, "LIP", None, mapa(0.005))
    return [(k_, np.concatenate(m[0]).reshape(-1, 3, 3), np.concatenate(m[1]).reshape(-1, 3, 3)) for k_, m in RG.MALHAS.items() if m[0]]


def tambor():
    """aba e tambor torneados, pra roda que no carro só tinha a face"""
    for m in RG.MALHAS.values():
        m[0].clear(); m[1].clear()
    RG.torno("LIP", [(1.0, 0.440), (1.0, 0.488), (0.992, 0.500), (0.972, 0.500), (0.962, 0.488), (0.956, 0.440), (0.952, 0.380)], 128, 34)
    RG.torno("BARREL", [(0.952, 0.380), (0.940, 0.200), (0.915, 0.050), (0.905, -0.250), (0.935, -0.440), (0.952, -0.500), (1.0, -0.500), (1.0, -0.440)], 128, 34)
    return [(k, np.concatenate(m[0]).reshape(-1, 3, 3), np.concatenate(m[1]).reshape(-1, 3, 3)) for k, m in RG.MALHAS.items() if m[0]]


def simplificar(V, N, meta, erro):
    """solda por posição, simplifica e refaz as normais"""
    fn = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])
    if ((fn * N.mean(1)).sum(1) < 0).mean() > 0.5:
        V = V[:, ::-1]
    _, pri, inv = np.unique(np.round(V.reshape(-1, 3) / 1e-4).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    P, F = V.reshape(-1, 3)[pri].astype(np.float32).copy(), inv.ravel().astype(np.uint32)
    f = F.reshape(-1, 3)
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    F = f.ravel().copy()
    d = np.zeros_like(F)
    q = mo.simplify(d, F, P, target_index_count=int(meta) * 3, target_error=float(erro / np.ptp(P, axis=0).max()))
    f = d[:q].reshape(-1, 3)
    P = P.astype(float)
    return P[f], macia(P, f)


def fazer(pasta, cid):
    nome, arq, fora, classes, tp, _ = RODAS[cid]
    itens = carregar(os.path.join(pasta, arq + ".glb"), fora)
    m, B = (np.zeros(3), np.eye(3)) if arq.startswith("o_") else alinhar(itens)
    letras = [v for cam, v, _ in carregar(os.path.join(pasta, arq + ".glb"), r"^$") if cid in PLACA and re.search(PLACA[cid], cam)]
    aba = FILETE.get(cid, 0.84)
    erro, teto = FINO.get(cid, (ERRO, TETO))
    e = int(np.argmax(np.abs(B[0])))
    s = 1.0 if B[0][e] > 0 else -1.0                 # a face é o lado + do eixo no arquivo
    V = [(v - m) @ B.T for _, v, _ in itens]
    N = [n @ B.T for _, _, n in itens]
    A = np.concatenate(V)
    R = np.hypot(A[..., 1], A[..., 2]).max()
    lo, hi = A[..., 0].min(), A[..., 0].max()
    if cid in SO_FACE:
        for i in range(len(V)):                      # (o tambor quadradão do carro sai: entra o torneado)
            fica = V[i][..., 0].min(1) > hi - 0.30
            V[i], N[i] = V[i][fica], N[i][fica]
    if cid in SO_FACE:                               # só a face: a largura e o raio vêm do pneu
        hi = hi + 0.02
        lo, R = hi - 0.56, R * SO_FACE[cid]
    meio = (lo + hi) / 2
    out = {}
    antes = 0
    for (cam, _, _), v, n in zip(itens, V, N):
        v = np.stack([(v[..., 0] - meio) * s / (hi - lo), v[..., 1] * s / R, v[..., 2] / R], -1)
        n = np.stack([n[..., 0] * s * (hi - lo), n[..., 1] * s * R, n[..., 2] * R], -1)
        n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-12)
        antes += len(v)
        if cid in VIRA and re.search(VIRA[cid], cam):
            v, n = v[:, ::-1], -n[:, ::-1]
        if cid in DUPLA and re.search(DUPLA[cid], cam):
            v, n = np.concatenate([v, v[:, ::-1]]), np.concatenate([n, -n[:, ::-1]])
        if not any(re.search(rx, cam) for rx in classes):
            v, n = fatiar(v, n, lambda w: w[..., 0], 0.12)
            v, n = fatiar(v, n, lambda w: np.hypot(w[..., 1], w[..., 2]), aba)
        c = v.mean(1)
        q = np.hypot(c[:, 1], c[:, 2])
        k = np.full(len(v), "RIM", object)
        k[(q > 0.80) & (c[:, 0] <= 0.12)] = "BARREL"
        k[(q > aba) & (c[:, 0] > 0.12)] = "LIP"
        for rx, cl in classes.items():
            if re.search(rx, cam):
                k[:] = cl
                break
        for cl in np.unique(k):
            out.setdefault(cl, []).append((v[k == cl], n[k == cl]))
    if tp:
        Rt, xt = tp
        if xt is None:                               # altura do cubo logo em volta do furo
            P = np.concatenate([v for L in out.values() for v, _ in L]).reshape(-1, 3)
            r = np.hypot(P[:, 1], P[:, 2])
            xt = np.percentile(P[(r > Rt * 0.98) & (r < Rt * 1.12), 0], 90) + 0.5 + 0.004
        novas = tampa(Rt, xt - 0.5)
    else:
        novas = []
    if letras:
        P = (np.concatenate(letras).reshape(-1, 3) - m) @ B.T
        P = np.stack([(P[:, 0] - meio) * s / (hi - lo), P[:, 1] * s / R, P[:, 2] / R], 1)
        P = P[np.hypot(P[:, 1], P[:, 2]) > 0.27]     # (o do miolo já é da tampa)
        novas = novas + plaquinha(P)
    if cid in SO_FACE:
        novas = novas + tambor()
    if cid in GRAVADO:
        novas = novas + plaquinha(pontos_gravacao(np.concatenate([v for L in out.values() for v, _ in L]), B, e, s, GRAVADO[cid]))
    tot = sum(len(v) for L in out.values() for v, _ in L)
    Vf, Nf, C = [], [], []
    for cl, L in out.items():
        v, n = np.concatenate([a for a, _ in L]), np.concatenate([b for _, b in L])
        if tot > teto:
            v, n = simplificar(v, n, max(1500, teto * len(v) / tot), erro * (3 if cl in ("BARREL", "BOLT") else 1))
        Vf.append(v); Nf.append(n); C.append(np.full(len(v), cl, object))
    Vf, Nf, C = np.concatenate(Vf), np.concatenate(Nf), np.concatenate(C)
    fn = np.cross(Vf[:, 1] - Vf[:, 0], Vf[:, 2] - Vf[:, 0])
    if ((fn * Nf.mean(1)).sum(1) < 0).mean() > 0.5:
        Vf = Vf[:, ::-1]; Nf = Nf[:, ::-1]
    for cl, v, n in novas:
        Vf, Nf, C = np.concatenate([Vf, v]), np.concatenate([Nf, n]), np.concatenate([C, np.full(len(v), cl, object)])
    print("%6d ->" % antes, end=" ")
    gravar(cid, Vf, Nf, C)


if __name__ == "__main__":
    for cid in sys.argv[2:] or RODAS:
        fazer(sys.argv[1], cid)
