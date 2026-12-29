"""(29/12) Rua Desembargador Cid Campelo, da Radialista ate a Dom Jose (a rua de comercio da esquina da Drops), seguindo as
fotos de rua dos dois lados, e o terreno vazio da Rua Ilhabela com a loja do Drafael.
Posicao = z do mapa (cresce pro sul). "O" = lado oeste (o da Drops), "L" = lado leste. s = 0 na ponta norte de cada lote.
Nas placas vai so o nome padrao do comercio (PANIFICADORA, AUTO ESCOLA...), sem o nome proprio da loja (pedido do dono, 29/12). Sem numero, sem telefone, sem gente."""
import math, random, sys
import numpy as np
from pecas_reais import Face, lin
from ruas_drops import interior, soleira, piso, balaustre, placa, muro, pilares, obra, pilha_tijolo, lona, BR, PR, AL, CIM
import letreiros as LT
from lojas import *

GR, VERM, AMA = (168, 165, 155), (186, 34, 30), (232, 186, 60)
UV = {}


def fazer(R):
    r = R.Rua("cid", (709.6, 404.8), (711.5, 622.0), meia=4.25, frente_s=6.9, frente_n=8.6, sem=29); r.x0, r.x1 = 384.0, 627.0
    UV.update(sinais=LT.nova(8, LT.sinais), cid=LT.nova(4, LT.rua_nome("RUA DES. CID CAMPELO")))
    k = r.rnd; oeste(r, k); leste(r, k); chao_e_fios(r, k)
    tr = travessas(R, r); il = ilhabela(R)
    r.tira = [[686.0, 386.0, 736.0, 625.0]]

    def dentro(tipo, x, y, z, lx, ly, lz):
        c = r.eixo(z)[0]; v = x - c
        if 386 < z < 625:
            if tipo in ("Arvores", "ArvoresC") and -22 < v < 24: return True
            if tipo == "Postes" and (abs(v) < 9 or (lz > 8 and abs(v) < 12)): return True
            if tipo == "Construcoes" and max(lx, lz) < 60 and -19.5 < v < 22: return True
        # quadra vazia de verdade entre a Radialista e a Ilhabela
        if 428 < x < 606 and 408 < z < 474:
            f = 467.8 + (594.7 - x) * .0611 if x < 594.7 else 467.0; n = 412.5 + (576.2 - x) * .0735
            if tipo == "Construcoes": return n + 5.0 < z < f - 4.0
            if tipo == "Postes": return 552 < x < 604 and f - 7 < z < f + 1 and ly < 12 and lx < 6
            if tipo in ("Arvores", "ArvoresC"): return 548 < x < 604 and 434 < z < 470
        return False
    return [r, il] + tr, dentro


def cal(r, z0, z1, lado, mat="calcada", cor=(172, 168, 158), reb=(), **k): r.calcada(z0, z1, lado, mat, cor, rebaixo=reb, **k)


# =============================================================== lado da Drops (oeste)
def oeste(r, k):
    # ---- O0 (esquina norte da Radialista): predio rosa com mural grafitado na lateral e sacada de ferro
    P = Loja(r, 386.5, 399.0, "O", (198, 128, 138), prof=13); P.vistas["b"] = [(2.0, 3.6, 4.4, 5.7, BR, (70, 60, 58)), (6.6, 8.2, 4.4, 5.7, BR, (70, 60, 58))]
    P.terreo([("enrolar", .8, 3.8, 2.6, (150, 60, 56)), ("grade", 4.6, 7.4, 2.6, (92, 70, 66), balcao()), ("enrolar", 8.6, 11.8, 2.6, (188, 186, 178))], h=3.25, base=((160, 84, 92), .9))
    P.andar(3.2, jan=[(1.4, 3.0, .9, 2.2), (9.4, 11.0, .9, 2.2)], portas=[(5.4, 6.4, 2.2)], rec=1.3, guar=("ondas", (54, 50, 50)), pil=(4.2, 8.3), larg=None).laje(.35)
    placa(P.F, 4.4, 11.9, 2.72, 3.3, "SALÃO E ESTÉTICA", (122, 26, 52), (250, 232, 214), sub="CABELO • UNHAS • DEPILAÇÃO", nome="lobster", ic="tesoura", d=.0); cartazes(P.F, [(.12, 1.2, .5, .7, (240, 220, 70)), (7.55, 1.3, .45, .62, (240, 200, 60)), (7.6, .5, .4, .55, (236, 236, 230))])
    m = P.F.lado(P.L, .012, 1); placa(m, .8, 11.6, .1, 2.75, LT.grafite("CIC041", [(250, 250, 246), (30, 28, 40), (240, 90, 40), (60, 170, 200), (250, 200, 50), (150, 60, 150), (90, 180, 90)], 5), esp=0, linhas=2, d=.004)
    P.F.caixa_dagua(3, -6, P.y); P.F.antena(9, -2, P.y)
    cal(r, 384.2, 401.3, "O", cor=(166, 160, 150), pontas="b", some="a")
    # ---- O1a: sobrado escuro com grade branca torcida e planta na sacada (esquina sul da Radialista)
    P = Loja(r, 410.6, 417.4, "O", (120, 116, 104), prof=12, mat="cimento"); P.vistas["a"] = [(2.0, 3.4, 4.3, 5.4), (7.0, 8.4, 4.3, 5.4), (3.0, 4.4, 1.0, 2.1)]
    P.terreo([("aberta", .6, 3.2, 2.65, None, balcao((150, 60, 40), False)), ("enrolar", 3.9, 6.3, 2.65, (118, 120, 118))], h=3.1, cor=(150, 70, 52), dcor=(150, 144, 130))
    P.andar(2.9, jan=[(.9, 2.3, .9, 2.1)], portas=[(3.4, 4.3, 2.1), (5.0, 5.9, 2.1)], rec=1.25, guar=("ondas", (228, 226, 218)), pil=(3.0,)).telhado(FIBRO, .8, .22)
    placa(P.F, .4, 6.4, 2.68, 3.2, "BAR E MERCEARIA", (30, 74, 48), (246, 226, 120), nome="passion-one"); mesa(P.F, 1.9, 1.35, (214, 178, 40), 3, .4)
    for i in range(5): P.r.planta("moita", *(P.F.pt(.6 + i * 1.3, -.35, 3.35)), .45)
    cal(r, 408.3, 417.4, "O", "calcada2", (150, 144, 130), pontas="a")
    # ---- O1b: sobrado claro com sacada comprida de ferro branco, marquise em cima da loja aberta
    P = Loja(r, 417.4, 424.6, "O", (206, 200, 184), prof=12); P.terreo([("aberta", .5, 3.5, 2.6, None, prateleira()), ("aberta", 4.1, 6.8, 2.6, None, prateleira())], h=3.1, cor=(140, 92, 66), dcor=(160, 150, 134))
    P.andar(2.9, jan=[(.8, 2.4, .9, 2.1), (4.9, 6.4, .9, 2.1)], portas=[(3.2, 4.1, 2.1)], rec=1.2, guar=("grade", (236, 236, 232)), pil=(3.6,)).telhado(BARRO, .8, .26)
    toldo(P.F, .1, 7.1, 3.0, 1.6, (150, 84, 56), .45, .3); placa(P.F.tras(0, 1.6), .3, 5.0, 2.27, 2.56, "UTILIDADES", (150, 84, 56), (248, 236, 210), nome="oswald", esp=.01)
    varal(P.F, 4.4, 6.8, -.25, 5.6, k); eletros(P.F, .7, 2.2, .1, k); cal(r, 417.4, 424.6, "O", "calcada", (156, 150, 138), reb=[(.5, 6.8)])
    # ---- O1c: predio de tijolo parado no meio da obra, com escora e forma de madeira
    F = r.lote(424.6, 430.6, "O", topo=3.0); obra(r, F, 0, F.L, .4, 11.5, k); T = F.tras(0, -.9); T.topo = 5.4; T.parede("tijolo", (1, 1, 1, 1), 0, F.L, 3.1, 4.7, [(1.2, 2.6, 3.9, 4.7), (3.6, 5.0, 3.9, 4.7)], topo=5.4)
    for x in range(9): F.cx("madeira", lin((176, 134, 90)), x * .66 + .05, x * .66 + .13, -.95, -.85, 3.1, 5.1, "aflr")
    for y in (3.5, 4.4, 5.0): F.cx("madeira", lin((186, 146, 100)), 0, F.L, -.84, -.8, y, y + .18, "aftb")
    for i in range(3): F.ferros(.5 + i * 2.4, -5, 3.12)
    G = F.tras(0, 1.9); G.cil("metal", lin((40, 42, 44)), 5.4, 0, 0, 3.6, .04, 8); G.colide_cx(5.3, 5.5, -.1, .1, 0, 2); placa(F.lado(5.05, 2.15, 1), -.0, 1.3, 2.75, 3.5, "BARBEARIA", (22, 22, 24), (214, 170, 80), sub="CORTE • BARBA", nome="alfa-slab-one", esp=.1); pilha_tijolo(F, .6, 1.2, 1.5, .8, .6, k)
    r.monte(427.4, -5.7, 1.5, .8, .75, (186, 158, 116), "terra"); cal(r, 424.6, 430.6, "O", "terra", (150, 128, 100))
    # ---- O1d: sobrado terracota com varanda de grade marrom, contabilidade embaixo
    P = Loja(r, 430.6, 438.4, "O", (196, 122, 82), prof=12); P.terreo([("grade", .5, 3.3, 2.55, (60, 58, 58), prateleira()), ("vidro", 4.1, 7.3, 2.55, (40, 42, 44), balcao((90, 70, 60), False))], h=3.2, cor=(176, 104, 70))
    P.andar(3.1, jan=[(1.0, 1.8, 1.0, 1.7), (4.6, 6.4, .9, 2.2)], portas=[(2.4, 3.3, 2.15), (6.7, 7.4, 2.15)], rec=1.4, guar=("grade", (70, 42, 32)), pil=(3.8,)).laje(.4)
    placa(P.F, .2, 5.0, 2.62, 3.32, "ESCRITÓRIO CONTÁBIL", (206, 208, 208), (30, 64, 120), sub="ABERTURA DE EMPRESA • IMPOSTO DE RENDA", nome="oswald"); placa(P.F, 5.1, 7.6, 2.62, 3.32, "ADVOCACIA", (18, 18, 20), (226, 226, 222), sub="TRABALHISTA • PREVIDENCIÁRIO", nome="oswald"); P.F.ar(3.45, 4.9, -1.4); cal(r, 430.6, 438.4, "O", cor=(160, 154, 142), reb=[(.5, 3.3)])
    # ---- O1e: tres andares, frente de ripa bege, sacada de vidro e empena vinho
    P = Loja(r, 438.4, 447.0, "O", (206, 190, 152), prof=12, lat=(112, 34, 44)); P.terreo([("aberta", .6, 3.0, 2.6, None, gas), ("enrolar", 3.6, 5.6, 2.6, (214, 212, 204)), ("porta", 6.1, 7.0, 2.2, (176, 172, 160)), ("janela", 7.4, 8.3, 2.1, None, 1.1)], h=3.15, cor=(206, 92, 36), dcor=(180, 176, 166))
    P.andar(2.9, jan=[(5.2, 7.4, .8, 2.15)], portas=[(1.4, 3.0, 2.15)], mat="pintura", lam=(206, 190, 152), sacada=(.3, 4.2, 1.0, "vidro", AL)); P.andar(2.9, jan=[(.9, 2.6, .9, 2.1), (5.6, 7.4, .9, 2.1)], portas=[(3.6, 4.6, 2.1)], rec=1.2, guar=("vidro", AL), cor=(196, 180, 144)).telhado((120, 44, 50), .5, .2)
    placa(P.F, .5, 5.6, 2.66, 3.3, "GÁS E ÁGUA", (238, 238, 232), (24, 84, 60), sub="ENTREGA RÁPIDA", nome="anton", ic="gas", icor=(30, 90, 170), faixa=(210, 40, 34)); P.F.ar(4.4, 4.6); cal(r, 438.4, 447.0, "O", cor=(166, 160, 150), reb=[(.6, 5.6)])
    cavalete(P.F, 5.9, 1.5, LT.nova(.62, LT.cartaz(["GÁS", "NO", "PIX"], (238, 214, 60), (24, 24, 26), topo=(200, 30, 28)), 2), .3)
    # ---- O1f: amarelo com vidracas grandes em cima e pilares laranja
    P = Loja(r, 447.0, 455.6, "O", (222, 178, 60), prof=13); P.terreo([("vao", .5, 3.0, 2.7, None, prateleira([(150, 110, 70), (196, 160, 110), (110, 78, 50)])), ("vidro", 3.4, 5.4, 2.7, (190, 90, 30), moveis), ("vao", 5.8, 8.2, 2.7, None, moveis)], h=3.3, base=((206, 104, 36), 1.0))
    P.andar(3.0, jan=[(.6, 3.9, .5, 2.5), (4.6, 8.0, .5, 2.5)], d=.55, caix=(66, 66, 68)).laje(.5)
    placa(P.F.tras(0, .55), .6, 7.6, 3.32, 3.75, "MÓVEIS PLANEJADOS", (238, 196, 70), (70, 40, 24), nome="archivo-black", esp=.04); cal(r, 447.0, 455.6, "O", cor=(172, 166, 152), reb=[(.4, 8.3)])
    # ---- O1g: amarelo da esquina da Ilhabela, portas escuras e sacadinha
    P = Loja(r, 455.6, 464.7, "O", (228, 186, 70), prof=13); P.vistas["b"] = [(2.2, 3.8, 4.4, 5.6), (7.0, 8.6, 4.4, 5.6), (10.0, 11.0, 4.6, 5.5)]
    P.terreo([("vao", .6, 2.4, 2.6, None, None), ("grade", 3.0, 4.6, 2.6, (60, 58, 56), None), ("vao", 5.2, 6.6, 2.6, None, None), ("enrolar", 7.1, 8.7, 2.6, (150, 146, 136))], h=3.3, dcor=(120, 104, 60))
    P.andar(3.0, jan=[(1.0, 1.8, 1.1, 2.0), (6.6, 8.2, .8, 2.1)], portas=[(3.4, 4.6, 2.2)], d=.6, sacada=(2.6, 8.8, .75, "chapa", (222, 178, 60))).laje(.35)
    sinal(P.F, 2.7, .06, 5, UV["sinais"], h=1.5, t=.6); cal(r, 455.6, 467.0, "O", cor=(176, 170, 154), pontas="b", reb=[(.6, 8.6)])
    sinal(r.lote(455.6, 467, "O"), 11.0, 2.1, 0, UV["sinais"], (1, 0))
    # ------------------------------------------------------------ quadra da Ilhabela ate a Aristoteles
    # ---- O2a: esquina, sobrado escuro com lanchonete (painel verde e preto)
    P = Loja(r, 476.4, 484.2, "O", (58, 58, 56), prof=12, mat="cimento", lat=(96, 94, 88)); P.vistas["a"] = [(2.0, 3.6, 4.0, 5.2), (6.0, 7.6, 4.0, 5.2)]
    P.terreo([("aberta", .7, 3.6, 2.55, None, balcao((60, 130, 50))), ("enrolar", 4.3, 7.2, 2.55, (70, 72, 72))], h=3.05, dcor=(196, 188, 160)); P.andar(2.9, jan=[(1.0, 2.6, .9, 2.1), (4.8, 6.4, .9, 2.1)], portas=[(3.2, 4.1, 2.1)], rec=1.2, guar=("grade", (120, 120, 116)), pil=(3.9,)).telhado(FIBRO, .9, .2)
    placa(P.F, .1, 5.0, 2.62, 3.5, "LANCHES", (16, 18, 16), (110, 220, 60), sub="X-TUDO • HOT DOG • PORÇÕES", nome="bangers", d=.5); placa(P.F, 5.2, 7.7, 2.62, 3.5, "AÇAÍ", (70, 20, 90), (250, 250, 246), nome="lobster", ic="copo", d=.5, icor=(190, 220, 60)); mesa(P.F, 1.3, 1.5, (200, 40, 34), 4, .5); cal(r, 474.0, 484.2, "O", "calcada", (150, 146, 134), pontas="a")
    sinal(r.lote(474, 484, "O"), .6, 2.1, 0, UV["sinais"], (-1, 0))
    # ---- O2b: sobrado cru, bar com cadeira vermelha na frente
    P = Loja(r, 484.2, 491.6, "O", (176, 168, 150), prof=12, mat="cimento"); P.terreo([("aberta", .5, 3.4, 2.6, None, bar), ("porta", 3.9, 4.8, 2.15, (150, 160, 170)), ("janela", 5.4, 6.8, 2.2, (110, 110, 108), .95, (90, 90, 88))], h=3.1, cor=(214, 208, 192), dcor=(170, 164, 140)); P.andar(2.8, jan=[(.9, 2.4, .8, 2.0), (4.8, 6.4, .8, 2.0)], portas=[(3.2, 4.0, 2.1)], d=.9).telhado(FIBRO, .7, .2, "empena")
    placa(P.F, .3, 3.6, 2.66, 3.1, "BAR E PETISCARIA", (214, 40, 34), (250, 240, 220), nome="righteous"); mesa(P.F, 1.4, 1.5, (206, 34, 30), 4, .2); mesa(P.F, 3.4, 1.6, (206, 34, 30), 3, .9); cartazes(P.F, [(4.95, 1.1, .36, .5, (240, 230, 90)), (3.52, 1.3, .3, .42, (236, 236, 230))]); cal(r, 484.2, 491.6, "O", cor=(150, 146, 136))
    # ---- O2c: lojinha rosa-choque com platibanda branca
    P = Loja(r, 491.6, 497.2, "O", (206, 48, 128), prof=9); P.terreo([("enrolar", .5, 2.6, 2.4, (210, 74, 146)), ("vidro", 3.1, 5.1, 2.4, (240, 240, 238), roupas)], h=2.75); P.andar(1.25, cor=(226, 224, 218), mat="cimento").laje(.0)
    placa(P.F, .7, 4.9, 2.9, 3.6, "ATELIÊ DE COSTURA", (250, 244, 246), (196, 36, 116), sub="REFORMAS • ZÍPER • BAINHA", nome="lobster", ic="tesoura", esp=.05); cal(r, 491.6, 497.2, "O", "calcada", (164, 158, 148))
    # ---- O2d: terreno de muro branco com a tenda de lona na calcada
    F = r.lote(497.2, 503.6, "O", topo=2.4); muro(F, "cimento", (206, 204, 194), 0, F.L, 2.3, [(1.4, 4.8, 0, 2.2)]); F.portao_grade(1.4, 4.8, 2.15, (214, 214, 210), d=-.08, esp=.12, folhas=2); r.casa(F, .3, F.L - .3, 5, 12, 2.9, (196, 190, 176), (150, 148, 142), tipo="laje"); tenda(F, .3, 5.6, -.6, 2.35, 2.55); mesa(F, 2.2, .9, (238, 238, 234), 4, .1); mesa(F, 4.3, 1.1, (238, 238, 234), 3, .6); cal(r, 497.2, 503.6, "O", "paver", (156, 152, 142), reb=[(1.4, 4.8)])
    # ---- O2e: duas portinhas salmao
    P = Loja(r, 503.6, 508.9, "O", (214, 138, 104), prof=9); P.terreo([("enrolar", .5, 2.4, 2.35, (176, 110, 84)), ("vidro", 2.9, 4.8, 2.35, (90, 60, 50), roupas)], h=3.4).laje(.12); P.F.medidor(2.5, 1.2); placa(P.F, .4, 4.9, 2.5, 3.1, "BRECHÓ E ACESSÓRIOS", (240, 214, 190), (150, 50, 40), nome="permanent-marker", esp=.03); cal(r, 503.6, 508.9, "O", cor=(168, 160, 148))
    # ---- O2f: galpaozinho branco e o muro do mural na esquina da Aristoteles
    P = Loja(r, 508.9, 513.6, "O", (196, 196, 192), prof=9, mat="cimento", lat=(182, 178, 166)); P.terreo([("enrolar", .6, 2.7, 2.5, (150, 156, 160))], h=3.5, cor=(204, 206, 206)).laje(.0); P.F.agua("fibro", (120, 122, 122), .2, 3.0, .7, 2.75, 0, 3.0)
    a = [(248, 248, 240), (26, 24, 30), (70, 60, 90), (90, 190, 150), (200, 60, 90), (240, 180, 60), (90, 120, 200)]; placa(P.F, 2.95, 4.68, .05, 2.6, LT.grafite("BR", a, 8), esp=0, linhas=2, d=.004); placa(P.F.lado(P.L, .01, 1), .1, 7.4, .05, 2.7, LT.grafite("BAIRRO", a, 9), esp=0, linhas=2, d=.004)
    F = P.F.lado(P.L, 0, 1); T = Face(F.M, F.o + F.a * 9, F.a, F.n, F.base, 3); T.parede("tijolo", (1, 1, 1, 1), 0, 4, -.4, 3, topo=3); cal(r, 508.9, 515.8, "O", "calcada2", (150, 144, 132), pontas="b")
    sinal(r.lote(508.9, 515.8, "O"), 6.3, 2.1, 0, UV["sinais"], (1, 0)); esquina(r.lote(508.9, 515.8, "O"), 5.6, 2.2, UV["cid"])
    # ------------------------------------------------------------ quadra da Aristoteles ate a rua da Drops
    # ---- O3a: aviario da esquina, bege em cima e amarelo embaixo
    P = Loja(r, 525.2, 535.4, "O", (214, 200, 160), prof=13); P.vistas["a"] = [(2.0, 3.4, 4.3, 5.5), (6.0, 7.4, 4.3, 5.5), (9.6, 11.0, 4.3, 5.5)]
    P.terreo([("aberta", .8, 3.9, 2.55, None, racao), ("aberta", 4.8, 7.6, 2.55, None, racao), ("enrolar", 8.2, 9.8, 2.55, (176, 150, 60))], h=3.35, cor=(222, 172, 40), dcor=(200, 176, 110), lat_base=((222, 172, 40), 1.2)); P.andar(3.0, jan=[(1.4, 2.9, .9, 2.1), (4.4, 5.9, .9, 2.1), (7.6, 9.1, .9, 2.1)]).laje(.3)
    placa(P.F, .1, 10.0, 2.62, 3.42, "AVIÁRIO E RAÇÕES", (24, 96, 176), (250, 250, 246), sub="PINTINHO • PEIXE • RAÇÃO A GRANEL • PET", nome="lobster", ic=["galinha", "galinha"], icor=(250, 250, 246), faixa=(240, 190, 40), fundo2=(70, 160, 220)); sacos(P.F, 4.0, 4.7, .1, k); sacos(P.F, 7.65, 8.15, .1, k); P.F.parabolica(8.8, -.3, P.y + .9, .6)
    cal(r, 522.8, 535.4, "O", cor=(182, 172, 146), pontas="a"); sinal(r.lote(522.8, 535, "O"), .6, 2.1, 0, UV["sinais"], (-1, 0))
    # ---- O3b: garagem baixa com marquise azul
    P = Loja(r, 535.4, 541.4, "O", (152, 150, 144), prof=10, mat="cimento"); P.terreo([("enrolar", .4, 3.4, 2.5, (176, 180, 180)), ("porta", 4.2, 5.2, 2.1, (120, 122, 124))], h=3.0).laje(.15); P.F.agua("fibro", (44, 84, 150), .0, 6.0, 1.3, 2.62, 0, 2.95, forro=(60, 70, 90)); cal(r, 535.4, 541.4, "O", "calcada2", (150, 146, 134), reb=[(.4, 3.4)])
    # ---- O3c: sacolao com a fruta na calcada e armacao de ferro no terraco
    P = Loja(r, 541.4, 549.6, "O", (92, 96, 84), prof=12, mat="cimento"); P.terreo([("vao", .3, 2.7, 2.8, None, frutas), ("vao", 2.95, 5.35, 2.8, None, frutas), ("vao", 5.6, 7.9, 2.8, None, frutas)], h=3.2, dcor=(176, 180, 160)).laje(.0, beira=.7)
    F = P.F; g = lin((128, 134, 128))
    for x in (.1, 2.1, 4.1, 6.1, 8.0): F.tubo("metal", g, (x, .5, 3.3), (x, .5, 5.1), .03, 5); F.tubo("metal", g, (x, -3.5, 3.3), (x, -3.5, 5.1), .03, 5); F.tubo("metal", g, (x, .5, 5.1), (x, -3.5, 5.1), .03, 5)
    for y in (3.8, 4.3, 5.1): F.tubo("metal", g, (.1, .5, y), (8.0, .5, y), .022, 5)
    placa(F, .1, 5.2, 3.35, 4.15, "SACOLÃO", (24, 92, 44), (250, 246, 220), sub="FRUTAS • VERDURAS • LEGUMES", nome="passion-one", ic="fruta", icor=(230, 60, 40), d=.55); feira(F, .4, 7.7, .35, k, 3); cavalete(F, 8.0, 1.7, LT.nova(.62, LT.cartaz(["BANANA", "TOMATE", "BATATA"], (244, 240, 226), (190, 30, 26))), -.2); cal(r, 541.4, 549.6, "O", cor=(150, 146, 134))
    # ---- O3d: sobrado branco com sacada de grade: cabeleireira
    P = Loja(r, 549.6, 555.6, "O", (220, 214, 196), prof=10); P.terreo([("vidro", .5, 2.6, 2.5, (150, 152, 152), balcao((230, 226, 220), False)), ("enrolar", 3.2, 5.5, 2.5, (160, 166, 168))], h=3.05, base=((150, 150, 142), .8)); P.andar(2.9, jan=[(.8, 2.2, .9, 2.1)], portas=[(3.0, 4.2, 2.15)], rec=1.4, guar=("grade", (234, 234, 230)), pil=(3.0,)).laje(.25)
    placa(P.F, .4, 5.4, 2.56, 3.05, "CABELEIREIRA", (236, 232, 222), (120, 40, 90), nome="lobster", esp=.03); cal(r, 549.6, 567.3, "O", cor=(172, 166, 154), pontas="b", reb=[(7.0, 14.6)])
    esquina(r.lote(549.6, 567.3, "O"), 17.1, 2.2, UV["cid"], LT.nova(4, LT.rua_nome("RUA ENG. LUIZ G. MENDES LIMA"))); sinal(r.lote(549.6, 567.3, "O"), 16.4, 2.1, 0, UV["sinais"], (1, 0))
    # ------------------------------------------------------------ quadra da Drops ate a Dom Jose
    cal(r, 574.3, 588.7, "O", cor=(178, 170, 150), pontas="a", reb=[(3.2, 13.0)]); sinal(r.lote(574.3, 588, "O"), .6, 2.1, 0, UV["sinais"], (-1, 0))
    # ---- O4b: pizzaria: platibanda cinza e faixa vermelha e branca
    P = Loja(r, 588.8, 597.6, "O", (150, 148, 140), prof=12, mat="cimento"); P.terreo([("aberta", .8, 4.0, 2.5, None, balcao((180, 40, 34))), ("enrolar", 4.9, 7.9, 2.5, (178, 176, 168))], h=2.9, cor=(228, 224, 212), base=((178, 38, 32), 1.1), dcor=(206, 190, 160)); P.andar(1.6, cor=(140, 138, 130)).laje(.0)
    toldo(P.F, .3, 8.5, 2.95, 1.2, (196, 34, 30), .35, .25, listra=(240, 238, 232)); placa(P.F, 1.8, 7.2, 3.15, 4.15, "PIZZARIA", (28, 20, 18), (250, 214, 90), sub="RODÍZIO • ENTREGA • BROTO", nome="lobster", ic="pizza", icor=(236, 180, 70), faixa=(186, 30, 26)); mesa(P.F, 2.2, 1.4, (238, 238, 234), 3, .4); cavalete(P.F, 8.2, 1.4, LT.nova(.62, LT.cartaz(["PIZZA", "GRANDE", "+ REFRI"], (26, 26, 28), (250, 240, 200)), 1), .25); cal(r, 588.7, 597.6, "O", cor=(158, 154, 144))
    # ---- O4c: casinha baixa com garagem
    P = Loja(r, 597.6, 603.6, "O", (204, 186, 150), prof=11); P.terreo([("grade", .5, 3.4, 2.4, (120, 74, 54), None), ("janela", 4.2, 5.4, 2.1, None, 1.0, BR)], h=2.85, dcor=(170, 160, 140)).telhado(BARRO, .9, .3); cal(r, 597.6, 603.6, "O", "calcada2", (156, 150, 136), reb=[(.5, 3.4)])
    # ---- O4d: casa de carnes, azulejo azul e branco
    P = Loja(r, 603.6, 611.4, "O", (222, 220, 212), prof=11); P.terreo([("vidro", .6, 3.6, 2.45, (206, 206, 202), balcao((240, 240, 238), True, [(180, 40, 40), (150, 30, 34), (226, 190, 180)])), ("aberta", 4.2, 5.8, 2.45, None, prateleira()), ("enrolar", 6.2, 7.4, 2.45, (206, 206, 202))], h=2.95, base=((40, 84, 150), 1.2), dcor=(226, 226, 222)); P.andar(1.2, cor=(214, 210, 198)).laje(.0)
    placa(P.F.tras(0, .9), .1, 7.6, 2.5, 3.2, "CASA DE CARNES", (196, 28, 28), (250, 248, 240), sub="BOVINA • SUÍNA • FRANGO • CARVÃO", nome="alfa-slab-one", ic="boi", icor=(250, 248, 240), faixa=(24, 60, 130), esp=.12); P.F.agua("fibro", (170, 172, 170), .1, 7.6, .95, 3.2, 0, 3.35); P.F.agua("fibro", (190, 190, 186), .1, 7.6, .95, 2.5, 0, 2.5)
    for x in (.3, 7.4): P.F.tubo("metal", lin((60, 100, 160)), (x, .9, 0), (x, .9, 2.5), .035, 7)
    cal(r, 603.6, 611.4, "O", cor=(170, 168, 160))
    # ---- O4e: muro branco com portao de grade, casa baixa atras
    F = r.lote(611.4, 616.2, "O", topo=2.1); muro(F, "cimento", (222, 220, 210), 0, F.L, 1.9, [(.4, 3.2, 0, 1.9), (3.6, 4.5, 0, 1.9)]); F.portao_grade(.4, 3.2, 1.95, (232, 232, 228), d=-.08, folhas=2, pontas=True); F.portao_grade(3.6, 4.5, 1.95, (232, 232, 228), d=-.08); muro(F.lado(F.L, 0, 1), "cimento", (214, 210, 198), 0, 12, 1.9); r.casa(F, .3, F.L - .3, 3.2, 11, 2.8, (216, 206, 184), (170, 96, 62)); cal(r, 611.4, 618.5, "O", "calcada", (164, 160, 148), pontas="b", reb=[(.4, 3.2)])
    esquina(r.lote(611.4, 618.5, "O"), 6.6, 2.2, UV["cid"])


# =============================================================== mercadorias daqui
def gas(F, s0, s1, v0, v1, h, k):
    for i in range(int((s1 - s0) / .42)):
        for j in range(3):
            for q in range(2 if j else 1): F.cil("pintura", lin((64, 110, 170) if (i + j) % 3 else (150, 154, 156)), s0 + .25 + i * .42, -v1 + .4 + j * .42, q * .5 + .02, q * .5 + .42, .18, 10, .16); F.cil("metal", lin((150, 152, 150)), s0 + .25 + i * .42, -v1 + .4 + j * .42, q * .5 + .42, q * .5 + .48, .09, 8)
    for i in range(5): F.cil("vidro", (.08, .16, .3, 0), s1 - .3, -v0 - .6 - i * .34, .02, .46, .13, 10, .13)


def moveis(F, s0, s1, v0, v1, h, k):
    x = s0 + .2
    while x < s1 - .8: w, a = k.uniform(.7, 1.2), k.uniform(.8, 2.0); F.cx("madeira", lin(k.choice([(150, 104, 66), (200, 170, 130), (90, 60, 44), (226, 222, 214)])), x, min(x + w, s1), -v1 + .1, -v1 + .7, 0, a, "aflrt"); x += w + .15
    F.cx("madeira", lin((166, 120, 80)), s0 + .3, s1 - .3, -v0 - 2.0, -v0 - 1.1, .7, .76, "aflrtb"); [F.cx("madeira", lin((150, 106, 70)), x - .04, x + .04, z - .04, z + .04, 0, .7, "aflr") for x in (s0 + .4, s1 - .4) for z in (-v0 - 1.9, -v0 - 1.2)]


def bar(F, s0, s1, v0, v1, h, k):
    balcao((120, 74, 46), False, [(60, 100, 50), (150, 90, 40), (220, 190, 90), (90, 40, 30), (200, 210, 200)])(F, s0, s1, v0, v1, h, k); F.cx("chapa", lin((214, 40, 34)), s1 - .75, s1 - .1, -v0 - 1.6, -v0 - .95, .05, 1.85, "aflrt"); F.cx("vidro", (.1, .12, .12, 0), s1 - .76, s1 - .75, -v0 - 1.55, -v0 - 1.0, .35, 1.5, "l")
    F.cx("madeira", lin((110, 70, 44)), s0 + .5, s0 + 1.7, -v0 - 2.6, -v0 - .6, .75, .85, "aflrtb"); F.cx("pintura", lin((20, 110, 60)), s0 + .58, s0 + 1.62, -v0 - 2.52, -v0 - .68, .85, .86, "t")


def racao(F, s0, s1, v0, v1, h, k):
    prateleira([(214, 60, 40), (240, 190, 50), (50, 110, 170), (80, 150, 70), (236, 228, 210)])(F, s0, s1, v0, v1, h, k); sacos(F, s0 + .6, s1 - .6, -v1 + 1.0, k, 4)


def frutas(F, s0, s1, v0, v1, h, k):
    prateleira([(200, 190, 150), (236, 232, 222), (150, 60, 40), (80, 130, 60)], 4, True)(F, s0, s1, v0, v1, h, k); feira(F, s0 + .1, s1 - .1, -v0 - 2.2, k, 2)


def sacos(F, s0, s1, d, k, n=3):
    x = s0
    while x < s1 - .2:
        c = k.choice([(230, 210, 160), (214, 70, 50), (60, 120, 180), (236, 230, 220), (90, 150, 80)])
        for q in range(k.randint(2, n)): F.cx("pintura", lin([v * k.uniform(.85, 1.05) for v in c]), x + k.uniform(-.02, .02), x + .42, d, d + .62, q * .15 + .01, q * .15 + .15, "aflrt")
        x += .46
    F.colide_cx(s0, s1, d, d + .62, 0, .6)


# =============================================================== lado de la (leste)
def leste(r, k):
    # ---- L1a: tres andares de tijolinho laranja (molduras)
    P = Loja(r, 391.0, 397.6, "L", (204, 134, 86), prof=13, mat="pedra", lat=(196, 176, 150)); P.vistas["a"] = [(3, 4.5, 4.2, 5.4), (7, 8.5, 4.2, 5.4)]
    P.terreo([("vidro", .4, 3.4, 2.7, (60, 62, 64), balcao()), ("enrolar", 3.9, 6.2, 2.7, (180, 178, 170))], h=3.6, cor=(220, 206, 184)); P.andar(3.0, jan=[(.9, 2.3, .7, 2.2), (4.0, 5.6, .7, 2.2)], moldura=(236, 232, 222)); P.andar(3.0, jan=[(.9, 2.3, .7, 2.2), (4.0, 5.6, .7, 2.2)], moldura=(236, 232, 222)).laje(.5)
    placa(P.F, .2, 6.4, 2.82, 3.62, "MOLDURAS E VIDRAÇARIA", (238, 226, 226), (160, 40, 60), sub="BOX • ESPELHO • QUADROS", nome="archivo-black", d=.25); toldo(P.F, .1, 6.5, 2.8, 1.5, (206, 178, 190), .3, .2, d=.0); cal(r, 388.7, 397.6, "L", cor=(166, 162, 152), pontas="a", reb=[(4, 8)])
    # ---- L1b: cinza-esverdeado, sacada de vidro, toldo azul e faixa amarela
    P = Loja(r, 397.6, 407.6, "L", (162, 172, 156), prof=14); P.terreo([("aberta", .6, 3.6, 2.7, None, roupas), ("aberta", 4.2, 6.6, 2.7, None, prateleira()), ("vidro", 7.2, 9.5, 2.7, (190, 192, 190), roupas)], h=3.3, cor=(206, 190, 150)); P.andar(3.0, jan=[(1.0, 2.8, .8, 2.2), (7.0, 8.8, .8, 2.2)], portas=[(4.0, 5.6, 2.2)], rec=1.0, d=.6, guar=("vidro", AL), viga=.34).laje(.3)
    toldo(P.F, .2, 9.8, 3.15, 1.7, (24, 66, 150), .5, .34); placa(P.F.tras(0, 1.705), 1.0, 9.0, 2.32, 2.64, "ARMARINHOS E CONFECÇÕES", (24, 66, 150), (250, 214, 70), nome="oswald", esp=.005)
    placa(P.F.tras(0, 1.2), .4, 3.6, 2.9, 3.75, "PROMOÇÃO", (244, 206, 50), (196, 30, 28), nome="bangers", ic=["fruta"], esp=.02); cavalete(P.F, 8.6, 2.6, LT.nova(.62, LT.cartaz(["AVIA-", "MENTOS", "LINHAS"], (30, 30, 32), (240, 220, 90))), .2); cal(r, 397.6, 407.6, "L", cor=(178, 172, 160), reb=[(.4, 9.4)])
    # ---- L1c: tres andares verde-agua, duas sacadas brancas compridas, auto pecas com toldo azul
    P = Loja(r, 407.6, 418.4, "L", (142, 206, 186), prof=14, lat=(196, 194, 180)); P.terreo([("aberta", .6, 5.0, 2.8, None, oficina), ("aberta", 5.8, 10.2, 2.8, None, oficina)], h=3.4, cor=(120, 116, 108), dcor=(150, 150, 146))
    P.andar(2.9, jan=[(1.0, 2.8, .8, 2.1), (7.6, 9.4, .8, 2.1)], portas=[(4.4, 5.8, 2.2)], sacada=(.1, 10.7, 1.1, "grade", (240, 240, 238))); P.andar(2.9, jan=[(1.0, 2.6, .9, 2.1), (7.0, 8.6, .9, 2.1)], portas=[(4.4, 5.6, 2.2)], sacada=(.1, 10.7, 1.1, "grade", (240, 240, 238))).telhado(BARRO, 1.3, .24, forro=(96, 74, 58))
    toldo(P.F, .1, 10.7, 3.3, 2.3, (22, 50, 122), .6, .5, postes=True); placa(P.F.tras(0, 2.305), .6, 10.2, 2.22, 2.68, "AUTO PEÇAS", (22, 50, 122), (250, 210, 60), nome="archivo-black", esp=.004); pneus(P.F, 5.4, .5, 5); pneus(P.F, .35, .5, 4)
    G = P.F.lado(P.L, 0, 1)
    for x in (4.0, 7.4, 10.8): G.ferros(x, .0, 6.4); G.cx("cimento", lin((150, 146, 136)), x - .1, x + .1, 0, .03, 3.2, 9.0, "flr")
    cal(r, 407.6, 418.4, "L", cor=(160, 156, 146), reb=[(.4, 10.4)])
    # ---- L1d: esquina da Zaro Ramos: terreo no concreto e tijolo, betoneira e areia na calcada
    F = r.lote(418.4, 428.8, "L", topo=3.5); L = F.L; q = [(.6, 3.0, 0, 2.7, .25), (3.7, 6.2, 0, 2.7, .25), (7.0, 9.8, 0, 2.7, .25)]; F.parede("cimento", lin((168, 164, 154)), 0, L, -.5, 3.4, q, topo=3.4)
    for a in q: interior(F, a[0] - .3, a[1] + .3, .26, 7, 2.95, (96, 92, 84))
    for p, v in ((0, -1), (L, 1)): F.lado(p, 0, v).parede("tijolo", (1, 1, 1, 1), 0, 14, -.5, 3.2, [(2.6, 3.8, 1.9, 2.6), (8.4, 9.6, 1.9, 2.6)] if v > 0 else [], topo=3.2); F.lado(p, 0, v).cx("cimento", lin((160, 156, 146)), 0, 14, -.1, .02, 3.05, 3.45, "aflrtb")
    F.cx("cimento", lin((164, 160, 150)), -.1, L + .1, -14, .35, 3.4, 3.58, "aflrtb"); F.colide_cx(0, L, -14, -.2, -.5, 3.4)
    for x in (.4, 3.4, 6.6, L - .4): F.ferros(x, -.2, 3.58); F.ferros(x, -6, 3.58)
    for x in (1.2, 1.9, 4.6, 5.4, 8.0, 8.8): F.cil("madeira", lin((170, 132, 92)), x, -1.4, 0, 2.95, .045, 6)
    betoneira(F, 7.6, 1.6); pilha_tijolo(F, 3.4, 1.1, 1.8, .84, .8, k); r.monte(422.0, 6.2, 2.0, 1.3, 1.0, (188, 160, 118), "terra"); r.monte(427.4, 6.4, 1.5, 1.1, .7, (142, 140, 136)); T = F.tras(0, 3.2); [T.cx("madeira", lin((150, 116, 80)), 9.2 + i * .05, 9.24 + i * .05 + .04, -2, 1, i * .05, i * .05 + .045, "aflrt") for i in range(5)]
    cal(r, 418.4, 431.1, "L", "terra", (156, 138, 110), pontas="b"); sinal(r.lote(418.4, 431.1, "L"), 12.2, 3.8, 0, UV["sinais"], (1, 0)); esquina(r.lote(418.4, 431.1, "L"), 11.6, 3.7, UV["cid"], LT.nova(4, LT.rua_nome("RUA ZARO RAMOS DE PROENÇA")))
    # ------------------------------------------------------------ quadra da Zaro Ramos ate a Saul Brofman
    # ---- L2a: azulao de balaustre branco
    A = (30, 68, 142); P = Loja(r, 440.4, 450.4, "L", A, prof=14); P.vistas["a"] = [(2.4, 4.0, 4.4, 5.6), (7.4, 9.0, 4.4, 5.6)]; P.terreo([("aberta", .7, 4.4, 2.75, None, oficina), ("vao", 5.4, 9.2, 2.75, None, oficina)], h=3.5, dcor=(140, 144, 150)); P.andar(3.0, jan=[(1.2, 3.0, .8, 2.1), (6.8, 8.6, .8, 2.1)], portas=[(4.4, 5.4, 2.15)], d=1.1, rec=1.5, guar=("balaustre", (236, 236, 230)), moldura=(236, 236, 230)).telhado((58, 110, 170), .9, .22, forro=(226, 226, 220))
    placa(P.F, .4, 6.6, 2.84, 3.36, "MECÂNICA E ELÉTRICA", (240, 240, 236), (24, 60, 140), sub="FREIO • SUSPENSÃO • MOTOR", nome="anton", ic="chave", icor=(196, 30, 28)); P.F.lado(P.L, 0, 1).ferros(5, 0, 3.4); cal(r, 438.1, 450.4, "L", cor=(156, 152, 142), pontas="a", reb=[(3.0, 11.8)])
    sinal(r.lote(438.1, 450, "L"), .8, 3.8, 0, UV["sinais"], (-1, 0)); pneus(P.F, 4.9, .45, 4)
    # ---- L2b: em cima no reboco cru sem janela; embaixo amarelo: auto eletrica
    P = Loja(r, 450.4, 459.0, "L", (188, 176, 152), prof=13, mat="cimento"); P.terreo([("aberta", .6, 4.0, 2.7, None, oficina), ("grade", 4.8, 7.9, 2.7, (196, 160, 40), prateleira())], h=3.3, cor=(226, 182, 30), dcor=(170, 164, 146)); F = P.F; y = P.y
    F.parede("cimento", lin((190, 180, 158)), 0, P.L, y, y + 2.9, [(1.0, 3.0, y + .8, y + 2.2), (5.2, 7.2, y + .8, y + 2.2)], topo=y + 2.9)
    for a, b in ((1.0, 3.0), (5.2, 7.2)): F.cx("pintura", (.015, .015, .016, 1), a, b, -1.6, -1.5, y + .8, y + 2.2, "f"); F.cx("tijolo", (1, 1, 1, 1), a, a + .4, -.12, -.02, y + .8, y + 1.1, "ft")
    P._lados(y, y + 2.9, 0.0); P.y = y + 2.9; P.telhado(FIBRO, 1.1, .2, forro=(110, 96, 80)); F.colide_cx(0, P.L, -13, 0, y, y + 2.9)
    toldo(F, .1, 5.0, 3.0, 1.6, (28, 60, 140), .4, .3); placa(F.tras(0, .9), .2, 4.8, 3.2, 4.1, "AUTO ELÉTRICA", (240, 190, 30), (24, 24, 26), sub="INJEÇÃO • SCANNER • BATERIA", nome="archivo-black", ic="raio", icor=(196, 30, 28), zebra=(24, 24, 26)); placa(F, 5.1, 8.5, 2.78, 3.5, "SOM E ALARME", (20, 20, 22), (240, 200, 40), nome="righteous", ic="volante"); cal(r, 450.4, 459.0, "L", "calcada2", (158, 152, 138), reb=[(.4, 8.2)]); r.monte(452.6, 5.8, 1.5, .9, .8, (190, 162, 120), "terra")
    # ---- L2c: predio laranja liso com armacao de ferro na calcada: auto escola
    P = Loja(r, 459.0, 466.4, "L", (208, 98, 50), prof=13, lat=(196, 92, 48)); P.terreo([("vidro", .5, 3.4, 2.6, (70, 72, 74), balcao((60, 90, 150), False)), ("porta", 4.0, 5.0, 2.2, (110, 60, 40)), ("enrolar", 5.5, 7.0, 2.6, (170, 80, 44))], h=3.4); P.andar(3.3, jan=[(.8, 2.2, 1.0, 2.2), (4.2, 6.4, .8, 2.2)], caix=(90, 92, 94)).laje(.2)
    placa(P.F, .2, 4.4, 2.75, 3.65, "AUTO ESCOLA", (196, 26, 28), (250, 226, 70), sub="CATEGORIAS A • B • C • D", nome="anton", ic="volante", icor=(250, 250, 246), zebra=(250, 214, 40), d=.3); F = P.F; g = lin((226, 228, 226))
    for x in (.4, 3.6, 6.9): F.tubo("metal", g, (x, 3.3, 0), (x, 3.3, 2.7), .035, 7); F.colide_cx(x - .05, x + .05, 3.25, 3.35, 0, 2); F.tubo("metal", g, (x, 0, 2.7), (x, 3.3, 2.7), .025, 5); F.tubo("metal", g, (x, 0, 2.95), (x, 3.3, 2.95), .025, 5)
    for y in (2.7, 2.95): F.tubo("metal", g, (.4, 3.3, y), (6.9, 3.3, y), .025, 5)
    for i in range(20): F.tubo("metal", g, (.4 + i * .33, 3.3, 2.7 if i % 2 else 2.95), (.4 + i * .33 + .33, 3.3, 2.95 if i % 2 else 2.7), .012, 4)
    orelhao(F, 7.0, 2.2); cal(r, 459.0, 466.4, "L", "ladrilho", (190, 170, 120), reb=[(5.2, 7.2)])
    # ---- L2d: mercado da esquina da Saul Brofman: faixa vermelha dando a volta, varanda de coluna vermelha
    P = Loja(r, 466.4, 477.7, "L", (206, 192, 178), prof=14, lat=(206, 192, 178)); P.vistas["b"] = [(2.0, 3.4, 4.3, 5.3, BR, (90, 60, 56)), (6.4, 8.0, 4.3, 5.3, BR, (90, 60, 56)), (10.6, 12.0, 4.3, 5.3, BR, (90, 60, 56))]
    P.terreo([("aberta", .7, 4.0, 2.7, None, prateleira()), ("aberta", 4.8, 7.6, 2.7, None, balcao((196, 40, 40))), ("enrolar", 8.4, 10.7, 2.7, (196, 190, 180))], h=3.45, cor=(150, 60, 58), dcor=(226, 222, 210), lat_base=((186, 96, 92), 3.4)); P.andar(3.0, jan=[(1.2, 2.8, .9, 2.1), (6.6, 8.2, .9, 2.1)], portas=[(3.8, 4.8, 2.1), (9.0, 9.9, 2.1)], rec=1.6, guar=("ondas", (110, 60, 56)), pil=(2.9, 5.7, 8.5), cor=(206, 192, 178)).telhado((150, 84, 62), .9, .24)
    for x in (.08, 2.9, 5.7, 8.5, P.L - .08): P.F.cx("pintura", lin((150, 34, 34)), x - .14, x + .14, -.24, .02, P.y - 3.0, P.y - .28, "aflr")
    F = P.F.tras(0, .12); placa(F, .0, 11.3, 2.8, 3.75, "SUPERMERCADO", (206, 34, 40), (250, 250, 246), sub="HORTIFRUTI • AÇOUGUE • PADARIA • ACEITAMOS CARTÃO", nome="passion-one", ic=["fruta", "pao"], icor=(250, 214, 70), faixa=(240, 240, 236), esp=.2); placa(P.F.lado(P.L, .32, 1), .0, 7.6, 2.8, 3.75, "SUPERMERCADO", (236, 236, 232), (40, 90, 170), nome="passion-one", esp=.1)
    cartazes(P.F, [(4.12, 1.2, .56, .8, (244, 220, 60)), (4.12, .35, .56, .8, (244, 220, 60)), (7.7, 1.0, .6, .85, (244, 220, 60)), (.1, 1.2, .5, .7, (240, 240, 236))]); feira(P.F, .9, 2.4, .25, k, 2); cal(r, 466.4, 480.0, "L", cor=(166, 160, 150), pontas="b", reb=[(1.2, 10.4)])
    bicicleta(P.F, 9.4, .5, .08, (40, 80, 160)); sinal(r.lote(466.4, 480, "L"), 12.9, 3.8, 0, UV["sinais"], (1, 0))
    # ------------------------------------------------------------ quadra da Saul Brofman ate a Catarina
    # ---- L3a: terreno cercado de tabua
    F = r.lote(489.4, 499.2, "L", topo=2.2); cerca(F, 0, F.L, 2.1, k); cerca(F.lado(0, 0, -1), 0, 14, 2.1, k); sinal(F, 5.2, .06, 4, UV["sinais"], h=1.1, t=.8); r.casa(F, 3.0, F.L - .3, 8, 14, 2.8, (170, 150, 122), (140, 138, 132), mat="madeira"); tenda(F, 1.0, 3.6, .8, 3.4, 2.4); mesa(F, 2.3, 2.0, (238, 238, 234), 3, .4)
    for i in range(10): r.planta("moita", *F.pt(k.uniform(.6, 9), -k.uniform(1, 6), .0), k.uniform(.8, 1.6))
    r.planta("arvore", *F.pt(1.8, -6.5, -.05), .6); cal(r, 487.0, 499.2, "L", "terra", (140, 116, 92), pontas="a"); sinal(r.lote(487, 499, "L"), .8, 3.8, 0, UV["sinais"], (-1, 0))
    # ---- L3b: moveis usados: pe direito alto, cobogo, geladeira e fogao na calcada
    P = Loja(r, 499.2, 508.2, "L", (190, 186, 174), prof=14, mat="cimento"); P.terreo([("vao", .6, 4.0, 2.9, None, moveis), ("vao", 4.9, 8.4, 2.9, None, moveis)], h=3.5, base=((74, 88, 110), .8), dcor=(140, 134, 122)); P.andar(1.7, cor=(222, 218, 206)).laje(.0); P.F.agua("fibro", (130, 130, 126), .2, 8.8, .7, 3.35, 0, 3.6)
    placa(P.F, .2, 8.8, 3.75, 4.95, "MÓVEIS USADOS", (232, 228, 214), (190, 30, 28), sub="COMPRA • VENDE • TROCA • CONSERTA", nome="alfa-slab-one", ic=["casa"], esp=.06)
    for a in (1.2, 5.4):
        for i in range(7):
            for j in range(3): P.F.cx("barro", lin((170, 84, 60)), a + i * .26, a + i * .26 + .2, -.02, .03, 2.98 + j * .13, 2.98 + j * .13 + .07, "flrtb")
    eletros(P.F, .5, 4.4, .5, k); eletros(P.F, 5.2, 8.6, .5, k); eletros(P.F, 1.0, 3.6, 1.6, k); bicicleta(P.F, 4.8, 1.7, .5, (180, 40, 36)); bicicleta(P.F, 5.3, 1.9, .4, (40, 44, 48)); cavalete(P.F, 6.6, 2.2, LT.nova(.62, LT.cartaz(["COMPRA", "VENDE", "TROCA"], (236, 230, 214), (24, 24, 28), topo=(190, 30, 28))), .3); cal(r, 499.2, 508.2, "L", "calcada2", (150, 144, 130))
    # ---- L3c: creme de dois andares, placa rosa e balizador branco
    P = Loja(r, 508.2, 518.0, "L", (224, 212, 166), prof=13); P.terreo([("vidro", .6, 3.2, 2.6, (70, 60, 56), roupas), ("porta", 3.8, 4.7, 2.2, (60, 62, 66)), ("aberta", 5.3, 7.0, 2.6, None, roupas), ("enrolar", 7.5, 9.3, 2.6, (226, 222, 210))], h=3.3, base=((120, 116, 108), .5)); P.andar(3.0, jan=[(1.0, 2.6, .8, 2.1), (4.2, 5.2, .9, 2.0), (7.0, 8.6, .8, 2.1)], d=.9, sacada=(.2, 9.6, .55, "ondas", (90, 84, 78)), grade=(80, 78, 74)).telhado((110, 78, 64), .9, .28, forro=(120, 100, 84))
    placa(P.F.tras(0, .9), .4, 7.0, 3.36, 4.25, "MODA E CALÇADOS", (232, 170, 186), (90, 24, 44), sub="FEMININO • MASCULINO • INFANTIL", nome="lobster", ic="cabide", esp=.08, d=.56); toldo(P.F, .3, 7.2, 3.2, 1.4, (226, 190, 190), .4, .2)
    for i in range(6): P.F.cil("pintura", lin((236, 236, 232)), .8 + i * 1.5, 3.7, 0, .8, .07, 8); P.F.colide_cx(.72 + i * 1.5, .88 + i * 1.5, 3.62, 3.78, 0, .8)
    P.F.parabolica(9.0, .3, P.y + .5, .65); cal(r, 508.2, 518.0, "L", "ladrilho", (196, 176, 130))
    # ---- L3d: terreno murado, muro grafitado ate a esquina da Catarina
    F = r.lote(518.0, 528.2, "L", topo=2.0); L = F.L; muro(F, "cimento", (178, 170, 152), 0, L, 1.95); muro(F.lado(L, 0, 1), "cimento", (190, 186, 172), 0, 15, 1.75, capa=(170, 166, 156)); a = [(250, 250, 244), (24, 30, 60), (230, 80, 60), (70, 130, 210), (240, 200, 70), (200, 90, 150), (110, 190, 120)]
    placa(F, .3, 8.8, .08, 1.9, LT.grafite("CURITIBA", a, 12, (178, 170, 152)), esp=0, linhas=2, d=.006)
    for i in range(16): r.planta("moita", *F.pt(k.uniform(.6, 9.6), -k.uniform(.8, 10), .0), k.uniform(.9, 1.9))
    for x, d, e in ((3.4, -5, .75), (7.8, -8, .9)): r.planta("arvore", *F.pt(x, d, -.05), e)
    cal(r, 518.0, 530.5, "L", "terra", (150, 126, 96), pontas="b"); sinal(r.lote(518, 530.5, "L"), 11.8, 3.8, 0, UV["sinais"], (1, 0)); esquina(r.lote(518, 530.5, "L"), 11.2, 3.7, UV["cid"], LT.nova(4, LT.rua_nome("RUA CATARINA DOS SANTOS DA SILVA")))
    # ------------------------------------------------------------ quadra da Catarina ate a Cezar Pereira (em frente a rua da Drops)
    # ---- L4a: verde com sacada verde, base cor de barro
    P = Loja(r, 539.8, 548.0, "L", (84, 120, 82), prof=12); P.vistas["a"] = [(2.4, 3.9, 4.2, 5.4), (7.0, 8.4, 4.2, 5.4)]; P.terreo([("enrolar", .7, 3.0, 2.55, (120, 160, 170)), ("porta", 3.7, 4.6, 2.15, (150, 80, 50)), ("enrolar", 5.2, 7.6, 2.55, (120, 160, 170))], h=3.1, cor=(202, 122, 84)); P.andar(2.9, jan=[(.9, 2.4, .8, 2.1), (5.6, 7.1, .8, 2.1)], portas=[(3.4, 4.4, 2.15)], sacada=(.0, 8.2, 1.3, "ondas", (110, 170, 120))).telhado(BARRO, 1.5, .24, forro=(196, 186, 164))
    F = P.F; F.agua("telhado", (150, 78, 60), -.1, 8.3, 3.1, 2.75, 0, 3.05); [F.tubo("metal", lin((150, 74, 60)), (x, 3.0, 0), (x, 3.0, 2.75), .04, 7) for x in (.2, 4.1, 8.0)]; [F.colide_cx(x - .05, x + .05, 2.95, 3.05, 0, 2) for x in (.2, 4.1, 8.0)]; F.parabolica(6.8, 1.2, P.y - 1.2, .4); placa(F, .7, 3.0, 2.58, 3.0, "ALUGA-SE SALA", (236, 234, 224), (190, 30, 28), nome="anton", esp=.02); cal(r, 537.5, 548.0, "L", cor=(170, 158, 140), pontas="a"); sinal(r.lote(537.5, 548, "L"), .8, 3.8, 0, UV["sinais"], (-1, 0))
    # ---- L4b: branco com faixa azul, toldo azul-marinho grande: bazar
    P = Loja(r, 548.0, 558.4, "L", (222, 220, 212), prof=13, lat=(206, 202, 190)); P.terreo([("aberta", .6, 4.6, 2.75, None, prateleira()), ("aberta", 5.4, 9.8, 2.75, None, prateleira())], h=3.35, cor=(90, 74, 60), dcor=(200, 194, 176)); P.andar(3.0, jan=[(1.2, 2.8, .9, 2.1), (4.6, 5.8, .9, 2.1), (7.4, 9.0, .9, 2.1)], cor=(58, 132, 190)).telhado((96, 98, 100), .8, .28); F = P.F
    F.cx("pintura", lin((236, 236, 230)), 0, 4.0, .0, .012, 3.4, 6.3, "f"); [P.F.janela(*w, d=.012, cortina=(180, 176, 166)) for w in ((1.2, 2.8, 4.25, 5.45),)]
    toldo(F, .1, 10.3, 3.35, 2.6, (22, 30, 76), .75, .3, postes=True); placa(F.tras(0, 2.605), 2.2, 8.4, 2.32, 2.6, "BAZAR E PRESENTES", (22, 30, 76), (240, 238, 226), nome="righteous", esp=.004); F.parabolica(4.4, -1.0, P.y + 1.0, .75); F.parabolica(6.0, -1.0, P.y + 1.0, .75); F.antena(8.6, -2, P.y + 1.2, 2.2); eletros(F, .8, 2.4, .3, k); [caixote(F, 5.6 + i * .6, .4, .0, k) for i in range(4)]
    cal(r, 548.0, 558.4, "L", "paver", (168, 160, 146))
    # ---- L4c: amarelo com varanda envidracada: sorveteria e lanche (o que se ve da rua da Drops)
    P = Loja(r, 558.4, 567.8, "L", (226, 182, 88), prof=12); P.terreo([("enrolar", .7, 2.6, 2.5, (232, 230, 224)), ("grade", 3.2, 4.4, 2.5, (90, 92, 94), None), ("aberta", 5.2, 8.6, 2.5, None, bar)], h=3.1, dcor=(196, 180, 140)); P.andar(2.8, jan=[(2.0, 7.4, .3, 2.0)], rec=2.2, d=1.2, viga=.2, guar=("muro", (226, 182, 88))); F = P.F.tras(0, 1.14); y = P.y
    F.q("vidro", (.02, .024, .026, 0), .16, P.L - .16, y - 1.85, y - .2, .0)
    for i in range(9): x = .16 + (P.L - .32) * i / 8; F.cx("metal", lin((44, 46, 48)), x - .025, x + .025, 0, .05, y - 1.85, y - .2, "flr")
    F.cx("metal", lin((44, 46, 48)), 0, P.L, 0, .05, y - 1.2, y - 1.15, "ftb"); P.telhado(FIBRO, .5, .16, "caida"); P.F.cx("fibro", lin((196, 198, 196)), -.2, P.L + .2, -.4, 1.5, y, y + .1, "aflrtb")
    placa(P.F.tras(0, 1.2), .3, 3.4, 3.12, 4.0, "SORVETES", (170, 190, 206), (250, 250, 250), nome="lobster", ic="sorvete", sombra=(60, 80, 110), esp=.1); mesa(P.F, 6.0, 2.0, (238, 236, 228), 4, .3); mesa(P.F, 8.0, 2.3, (238, 236, 228), 3, .8); cartazes(P.F, [(4.55, 1.2, .5, .7, (240, 236, 226)), (4.55, .45, .5, .62, (226, 110, 140))]); cal(r, 558.4, 567.8, "L", cor=(172, 164, 148))
    # ---- L4d: vinho da esquina da Cezar Pereira: material de construcao
    V = (128, 44, 56); P = Loja(r, 567.8, 577.0, "L", V, prof=14, lat=(150, 84, 88)); P.vistas["b"] = [(6.6, 7.6, 4.4, 5.4)]
    P.terreo([("aberta", .7, 4.2, 2.8, None, constr), ("aberta", 5.0, 8.4, 2.8, None, constr)], h=3.5, cor=(96, 44, 48), dcor=(170, 160, 146), lat_base=((112, 40, 50), 1.6)); P.andar(3.0, jan=[(1.4, 2.8, .9, 2.1), (5.6, 7.2, .9, 2.1)], moldura=(226, 220, 210)).laje(.25)
    F = P.F; marquise(F, -.1, 7.0, 3.0, 3.95, 1.4, (230, 230, 226), postes=(.4, 6.7)); placa(F.tras(0, 1.4), .0, 6.9, 3.04, 3.91, "MATERIAIS DE CONSTRUÇÃO", (232, 232, 228), (60, 62, 66), sub="CIMENTO • AREIA • TINTAS • HIDRÁULICA", nome="anton", ic=["casa"], icor=V, esp=.01, faixa=V); placa(F.lado(P.L + .02, 1.35, 1), .0, 2.6, 2.9, 3.9, "DEPÓSITO", (190, 26, 34), (250, 250, 246), nome="passion-one", esp=.08)
    G = F.lado(P.L, 0, 1); varal(G, 1.4, 5.8, .25, 5.8, k); G.cx("grafiato", lin((150, 84, 88)), .8, 6.2, 0, .6, 3.5, 4.35, "flrtb"); tijolos(F, 4.3, .4, k); sacos(F, 7.3, 8.9, .35, k, 6); [F.tubo("pintura", lin((226, 226, 222)), (8.75 + i * .08, .3, .02), (8.9 + i * .06, .02, 2.6), .03, 6) for i in range(4)]; tamb(F, .1, .5); cal(r, 567.8, 579.3, "L", "calcada2", (156, 150, 138), pontas="b", reb=[(.4, 8.4)]); sinal(r.lote(567.8, 579.3, "L"), 10.8, 3.8, 0, UV["sinais"], (1, 0))
    # ------------------------------------------------------------ quadra da Cezar Pereira ate a Dom Jose
    # ---- L5a: bege com a placa verde e preta: conserto de celular
    P = Loja(r, 588.6, 599.0, "L", (186, 176, 148), prof=13); P.vistas["a"] = [(2.4, 3.9, 4.4, 5.6), (7.4, 8.8, 4.4, 5.6)]; P.terreo([("enrolar", .7, 3.3, 2.7, (150, 60, 56)), ("vidro", 4.2, 7.0, 2.7, (30, 32, 34), balcao((30, 32, 34), True, [(30, 32, 34), (60, 150, 70), (220, 220, 216)])), ("enrolar", 7.7, 9.8, 2.7, (60, 62, 64))], h=3.4, cor=(150, 142, 122)); P.andar(2.9, jan=[(1.2, 2.9, .9, 1.9), (7.2, 8.9, .9, 1.9)], d=.5).laje(.7)
    placa(P.F, .3, 3.7, 2.8, 3.38, "MODA MASCULINA E FEMININA", (126, 26, 44), (250, 236, 226), nome="lobster", d=.5); placa(P.F.tras(0, .5), 4.0, 10.2, 3.0, 4.1, "CELL", (20, 24, 20), (60, 196, 80), sub="CELULAR • INFORMÁTICA • ACESSÓRIOS", nome="alfa-slab-one", ic="celular", faixa=(236, 220, 40), esp=.18); G = P.F.lado(3.9, 2.4, -1); placa(G, .0, 1.9, 3.3, 4.3, "CELL", (20, 24, 20), (60, 196, 80), nome="alfa-slab-one", ic="celular", faixa=(236, 220, 40), esp=.12)
    toldo(P.F, 4.0, 10.2, 2.95, 1.2, (30, 34, 30), .3, .2); cavalete(P.F, 9.6, 2.4, LT.nova(.62, LT.cartaz(["TROCA", "DE TELA", "NA HORA"], (24, 26, 24), (230, 220, 60), topo=(60, 190, 80))), .25); cal(r, 586.3, 599.0, "L", cor=(158, 154, 144), pontas="a"); sinal(r.lote(586.3, 599, "L"), .8, 3.8, 0, UV["sinais"], (-1, 0))
    # ---- L5b: loja de roupa de preco unico, placa preta e amarela
    P = Loja(r, 599.0, 606.0, "L", (96, 90, 84), prof=13, mat="cimento"); P.terreo([("aberta", .5, 3.2, 2.6, None, roupas), ("vidro", 3.8, 6.5, 2.6, (60, 60, 62), roupas)], h=3.1, cor=(80, 74, 70), dcor=(176, 172, 164)); P.andar(1.6, cor=(110, 104, 96)).telhado((96, 78, 70), 1.0, .24)
    placa(P.F, .1, 6.9, 2.85, 4.15, "MODAS", (26, 26, 28), (244, 226, 50), sub="PREÇO ÚNICO", nome="bangers", ic=["cabide", "cabide"], icor=(240, 240, 236), d=1.6); [P.F.tubo("metal", lin((190, 192, 190)), (x, 1.68, 0), (x, 1.68, 2.85), .035, 7) for x in (.3, 3.5, 6.7)]; [P.F.colide_cx(x - .05, x + .05, 1.63, 1.73, 0, 2) for x in (.3, 3.5, 6.7)]; P.F.agua("fibro", (150, 150, 146), .1, 6.9, 1.7, 3.0, 0, 3.15); cavalete(P.F, 1.4, 2.9, LT.nova(.62, LT.cartaz(["PEÇAS", "A PARTIR", "DE 19,90"], (24, 24, 26), (240, 240, 236), topo=(236, 200, 40))), -.2); cal(r, 599.0, 606.0, "L", cor=(150, 146, 138))
    # ---- L5c: panificadora da esquina da Dom Jose: marquise laranja dando a volta
    P = Loja(r, 606.0, 621.0, "L", (216, 210, 196), prof=14, lat=(222, 216, 202)); P.vistas["b"] = [(3.0, 4.8, 4.5, 5.7), (9.0, 10.8, 4.5, 5.7), (8.0, 11.0, .1, 2.4, (190, 192, 188), (190, 192, 188))]
    P.terreo([("enrolar", .7, 3.4, 2.7, (110, 56, 40)), ("aberta", 4.4, 8.0, 2.7, None, balcao((150, 60, 30))), ("vidro", 8.8, 11.4, 2.7, (90, 60, 44), balcao((150, 60, 30))), ("enrolar", 12.2, 14.4, 2.7, (190, 188, 180))], h=3.5, base=((96, 50, 36), 1.2), cor=(120, 66, 44), dcor=(226, 214, 190), lat_base=((110, 56, 40), 1.1)); P.andar(3.0, jan=[(1.6, 3.4, .9, 2.1), (6.4, 8.2, .9, 2.1), (11.2, 13.0, .9, 2.1)]).telhado((186, 96, 58), .8, .3)
    F = P.F; LJ = (220, 92, 30); marquise(F, .0, 15.05, 2.95, 4.05, 2.7, LJ, postes=(.4, 5.1, 9.9, 14.7)); placa(F.tras(0, 2.7), .1, 10.0, 2.98, 4.02, "PANIFICADORA E MERCEARIA", LJ, (250, 246, 236), sub="PÃO QUENTINHO TODA HORA", nome="alfa-slab-one", ic="pao", icor=(250, 236, 200), sombra=(120, 40, 10), esp=.01); G = F.lado(P.L + .06, 2.7, 1); marquise(G, 0, 9.0, 2.95, 4.05, .5, LJ); placa(G.tras(0, .5), .4, 7.4, 2.98, 4.02, "PANIFICADORA", LJ, (250, 246, 236), nome="alfa-slab-one", ic="pao", icor=(250, 236, 200), sombra=(120, 40, 10), esp=.01); luzes(F.tras(0, 2.7), .5, 14.5, 4.1, 5)
    F.cx("chapa", lin((214, 40, 34)), 3.6, 4.2, .1, .75, .05, 1.9, "aflrt", col=True); F.cx("vidro", (.1, .12, .12, 0), 3.66, 4.14, .75, .756, .5, 1.7, "f"); mesa(F, 10.4, 1.7, (238, 206, 60), 4, .2); mesa(F, 12.9, 1.8, (238, 206, 60), 4, .7); cavalete(F, 7.9, 3.5, LT.nova(.62, LT.cartaz(["CAFÉ +", "PÃO NA", "CHAPA"], (90, 40, 24), (250, 236, 200))), .2)
    cal(r, 606.0, 623.3, "L", cor=(170, 164, 154), pontas="b", reb=[(.6, 8.0)]); sinal(r.lote(606, 623.3, "L"), 16.6, 3.8, 0, UV["sinais"], (1, 0)); esquina(r.lote(606, 623.3, "L"), 15.9, 3.7, UV["cid"], LT.nova(4, LT.rua_nome("RUA DOM JOSÉ DE CAMARGO BARROS")))


def constr(F, s0, s1, v0, v1, h, k):
    prateleira([(226, 224, 216), (60, 90, 150), (190, 50, 40), (150, 152, 150), (230, 180, 50)])(F, s0, s1, v0, v1, h, k); sacos(F, s0 + .7, s0 + 2.0, -v1 + 1.2, k, 6)
    for i in range(4): F.cil("pintura", lin(k.choice([(236, 236, 232), (200, 60, 50), (60, 110, 180)])), s1 - 1.0, -v0 - 1.6 - i * .4, 0, .38, .15, 12)


def tijolos(F, s, d, k): pilha_tijolo(F, s, d, .62, .5, .7, k)


def tamb(F, s, d):
    F.cil("pintura", lin((40, 90, 160)), s + .35, d + .2, 0, .9, .29, 14); F.cil("pintura", lin((40, 90, 160)), s + .35, d + .9, 0, .9, .29, 14); F.colide_cx(s, s + .7, d - .1, d + 1.2, 0, .9)


# =============================================================== asfalto, carros, postes e fios
def chao_e_fios(r, k):
    for i in range(19):
        z = 392 + i * 12.4 + k.uniform(-2, 2); r.mancha(z, k.choice([-2.4, -1.2, .4, 1.6, 2.6]) + k.uniform(-.4, .4), k.uniform(1.4, 4.2), k.uniform(.6, 1.4), [v + k.uniform(-8, 10) for v in (126, 122, 115)], "asfalto", k.uniform(-.05, .05))
    for z in range(396, 624, 17): r.borrao(z + k.uniform(-4, 4), k.uniform(-3, 3), k.uniform(.8, 2.4), k.uniform(.6, 1.4), k.choice([(112, 108, 103), (142, 138, 130), (120, 116, 110)]))
    for z, d in ((399, .5), (424, -.8), (452, .3), (480, -1.0), (506, .6), (533, -.4), (561, .8), (593, -.6), (615, .4)): r.disco(z, d)
    # carro parado: do lado da Drops ao longo da guia; do outro lado de bico em cima da calcada larga
    C = [("corsa", 413.6, (28, 44, 40)), ("golg2", 419.4, (24, 48, 44)), ("saveiro", 425.8, (226, 226, 220)), ("hilux", 433.6, (214, 214, 210)), ("onix", 441.6, (232, 232, 230)), ("versa", 451.4, (236, 236, 232)), ("golg5", 461.0, (222, 222, 218)), ("clio", 479.6, (170, 174, 178)),
         ("fusca", 487.4, (226, 224, 214)), ("golg5", 531.6, (214, 214, 212)), ("saveirog5", 545.2, (228, 228, 224)), ("golg2", 554.0, (120, 124, 128)), ("logan", 592.6, (206, 208, 210)), ("ranger", 607.6, (226, 226, 222))]
    for i, z, c in C: r.carro(i, z, "O", c, 4.05)
    D = [("golg5", 400.0, (170, 174, 178), 14), ("bora", 405.6, (40, 42, 46), 10), ("clio", 410.0, (150, 24, 28), 16), ("sandero", 414.6, (146, 22, 26), 12), ("corsa", 443.2, (188, 192, 196), 18), ("logan", 447.6, (176, 178, 180), 12), ("tiguan", 455.0, (30, 32, 34), 15), ("s10", 469.4, (232, 232, 228), -8), ("golg5", 577.9, (0, 0, 0), None), ("golg2", 609.6, (196, 198, 200), 10), ("jetta", 591.6, (70, 72, 76), -12)]
    for i, z, c, t in D:
        if t is not None: r.carro(i, z, "L", c, 6.55, torto=t)
    # postes do lado oeste, escuros, com muito fio
    P = [r.poste(z, "O", trafo=t, h=9.4) for z, t in ((387.4, False), (412.6, False), (437.8, True), (465.9, False), (489.0, False), (514.4, False), (540.8, True), (565.9, False))]
    Q = [r.poste(0, existe=(705.6, 574.95), h=9.6)]; Q[0]["n"] = r.ns; Q += [r.poste(z, "O", trafo=t, h=9.4) for z, t in ((600.8, False), (617.2, False))]
    ant = P[0]
    for q in P[1:] + Q: r.fiacao(ant, q); ant = q
    E = [r.poste(z, "L", luz=False, h=8.4, desl=4.75) for z in (430.0, 486.4, 550.6)]
    for a, b in ((P[2], E[0]), (P[4], E[1]), (P[6], E[2])): r.fio([a["p"][0], a["y"] + 7.6, a["p"][1]], [b["p"][0], b["y"] + 8.0, b["p"][1]], .5, .014); r.fio([a["p"][0], a["y"] + 6.2, a["p"][1]], [b["p"][0], b["y"] + 6.9, b["p"][1]], .7, .012)
    todos = P + Q
    def perto(z): return min(todos, key=lambda D: abs(D["p"][1] - z))
    for z, l, h in ((392, "O", 6.2), (414, "O", 5.6), (421, "O", 5.7), (434, "O", 5.9), (443, "O", 8.4), (452, "O", 5.8), (460, "O", 5.8), (480, "O", 5.6), (488, "O", 5.4), (494, "O", 3.8), (506, "O", 3.2), (530, "O", 5.9), (538, "O", 2.9), (545, "O", 3.2), (553, "O", 5.5), (593, "O", 4.2), (600, "O", 2.8), (607, "O", 3.8),
                    (394, "L", 8.6), (402, "L", 5.9), (412, "L", 8.4), (445, "L", 5.9), (454, "L", 5.6), (463, "L", 6.2), (472, "L", 6.0), (503, "L", 4.9), (512, "L", 5.8), (543, "L", 5.6), (553, "L", 5.8), (563, "L", 5.6), (572, "L", 6.0), (593, "L", 5.8), (602, "L", 4.2), (613, "L", 6.0)):
        r.ligar(r.lote(z, z + 1, l), 0, .1, h, perto(z), n=k.choice([1, 2, 2]))


def travessas(R, r):
    """calcada das ruas que chegam na Cid Campelo, ate o fim do predio da esquina"""
    out = []
    def t(nome, A, B, lotes):
        q = R.Rua(nome, A, B, meia=3.5, frente_s=5.75, frente_n=5.75, sem=len(nome), pai=r); q.x0, q.x1 = min(a[0] for a in lotes), max(a[1] for a in lotes)
        for x0, x1, l, mat, cor, reb, some in lotes: q.calcada(x0, x1, l, mat, cor, rebaixo=reb, some=some)
        out.append(q); return q
    g, g2 = (168, 163, 152), (156, 150, 136); W = lambda z: r.eixo(z)[0] - 6.9; E = lambda z: r.eixo(z)[0] + 8.6
    t("radialista", (663.7, 404.6), (709.6, 404.8), [(689.0, W(400), "N", "calcada2", g2, (), "a"), (690.0, W(410), "S", "calcada", g, (), "a")])
    t("ilhabela_o", (657.9, 468.8), (710.2, 470.5), [(689.0, W(465), "N", "calcada", (176, 170, 154), (), "a"), (690.0, W(476), "S", "calcada", g, (), "a")])
    t("aristoteles", (595.4, 521.7), (710.6, 519.3), [(692.0, W(514), "N", "calcada2", g2, (), "a"), (689.0, W(525), "S", "calcada", g, (), "a")])
    t("domjose_o", (596.8, 623.8), (711.5, 622.0), [(691.0, W(617), "N", "calcada", g, (), "a")])
    t("zaro", (709.9, 434.6), (850.4, 434.3), [(E(429), 734.0, "N", "terra", (150, 130, 102), (), "b"), (E(440), 734.0, "S", "calcada", g, (), "b")])
    t("saul", (710.3, 483.5), (851.4, 483.2), [(E(478), 734.0, "N", "calcada", g, (), "b"), (E(489), 734.0, "S", "terra", (140, 118, 92), (), "b")])
    t("catarina", (710.7, 534.0), (852.6, 533.5), [(E(528), 735.0, "N", "terra", (150, 126, 96), (), "b"), (E(540), 732.0, "S", "calcada", g, (), "b")])
    t("cezar", (711.2, 582.8), (855.5, 582.8), [(E(577), 734.0, "N", "calcada2", g2, (), "b"), (E(588), 734.0, "S", "calcada", g, (), "b")])
    t("domjose_l", (711.8, 626.8), (864.5, 626.7), [(E(621), 735.0, "N", "calcada", g, (), "b")])
    return out


# =============================================================== terreno vazio da Ilhabela com a loja do Drafael
def ilhabela(R):
    """a loja fica com a frente em (577, 456.3) olhando pra Ilhabela; aqui vai a calcada, o muro de arrimo e o mato do terreno"""
    r = R.Rua("ilhabela", (429.4, 477.9), (594.7, 467.8), meia=3.5, frente_s=5.8, frente_n=5.8, sem=77); r.x0, r.x1 = 540.0, 601.0; k = r.rnd; r.tira = [[548.0, 436.0, 602.0, 467.2]]
    r.calcada(552.0, 560.0, "N", "terra", (150, 128, 98), some="a"); r.calcada(560.0, 594.0, "N", "paver", (170, 166, 156), rebaixo=[(3.0, 12.0), (22.0, 31.0)]); r.calcada(594.0, 599.6, "N", "terra", (150, 128, 98), some="b")
    F = r.lote(543.0, 599.0, "N", topo=1.0)
    # arrimo do aterro (a loja fica no nivel da rua, o terreno desce uns 2 m atras)
    c = (150, 146, 136); W = lambda x: R.chao(x, 440)
    for (x0, z0, x1, z1) in ((558.6, 462.8, 557.6, 438.4), (557.6, 438.4, 594.9, 436.2), (594.9, 436.2, 596.0, 460.6)):
        a = np.array([x1 - x0, z1 - z0]); L = float(np.linalg.norm(a)); a = a / L; n = np.array([a[1], -a[0]]); n = n if np.dot(n, np.array([577, 450]) - np.array([x0, z0])) < 0 else -n
        G = Face(r.M, (x0, z0), a, n, 4.9, .5); G.parede("cimento", lin(c), 0, L, -3.2, .5, topo=.5); G.cx("cimento", lin((166, 162, 152)), -.05, L + .05, -.2, .03, .45, .55, "aflrtb"); G.cx("cimento", lin(c), 0, L, -.18, 0, -.4, .5, "a"); G.colide_cx(0, L, -.18, 0, -3, .55)
        for q in range(int(L / 3) + 1): G.cx("cimento", lin((160, 156, 146)), min(q * 3, L - .25), min(q * 3, L - .25) + .25, 0, .12, -3.2, .5, "flrt")
        G.tras(0, -.09).grade(0, L, .55, 1.75, (70, 74, 78), esp=.16, b=.02)
    # mato alto no terreno, moita e umas arvores
    for _ in range(420):
        x, z = k.uniform(470, 556), k.uniform(424, 466)
        if z > 467.8 + (594.7 - x) * .0611 - 6.4: continue
        r.planta(k.choice(["moita", "capim_a", "capim_b", "capim_d", "capim_d", "lingua_c"]), x, R.chao(x, z) - .02, z, k.uniform(1.0, 2.4))
    for _ in range(130):
        x, z = k.uniform(556, 604), k.uniform(420, 435); r.planta(k.choice(["moita", "moita", "capim_d", "capim_b"]), x, R.chao(x, z) - .02, z, k.uniform(1.0, 2.2))
    for x, z, e in ((486, 446, 1.0), (503, 434, 1.2), (524, 452, .8), (541, 430, 1.1), (566, 424, .9), (590, 426, 1.0), (601, 442, .7)): y = R.chao(x, z); r.planta("arvore", x, y - .05, z, e); r.obst.append([x, z, .2, round(y, 2)])
    # placa de vende-se no resto do terreno
    G = r.lote(536.0, 540.0, "N", recuo=1.6); [G.cx("madeira", lin((140, 110, 80)), x, x + .08, -.05, .03, -.3, 2.6, "aflr") for x in (.2, 2.6)]; placa(G, .0, 2.9, 1.2, 2.7, LT.cartaz(["TERRENO", "VENDE-SE"], (238, 236, 226), (196, 30, 28), "anton"), linhas=1, esp=.03, d=.03)
    for x in (556.0, 598.6): r.poste(x, "N", h=9.0, desl=4.0)
    r.fiacao(r.postes[0], r.postes[1]); return r
