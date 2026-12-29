"""(28/12) Rua Engenheiro Luiz Gastao Mendes Lima, entre a Haroldo Maravalhas e a Cid Campelo: lote por lote, seguindo as
fotos de rua. S = lado da Drops, N = lado de la. Sem numero de casa, sem nome de gente e sem marca de verdade."""
import math, random
from pecas_reais import Face, lin

BR, PR, AL = (228, 227, 222), (38, 38, 40), (150, 152, 150)
CIM = (150, 147, 138)
LARANJA, MARROM = (206, 112, 58), (92, 62, 52)


def pilares(F, mat, cor, xs, y1, lado=.26, d=.02):
    for x in xs: F.cx(mat, lin(cor), x - lado / 2, x + lado / 2, -lado + d, d, -.5, y1, "aflrt", col=True)


def muro(F, mat, cor, s0, s1, y1, furos=(), esp=.16, capa=None, topo=None):
    F.parede(mat, lin(cor), s0, s1, -.6, y1, furos, topo=topo or y1, prof=esp)
    B = Face(F.M, F.o - F.n * esp, F.a, -F.n, F.base); B.parede(mat, lin(cor), s0, s1, -.6, y1, furos, topo=topo or y1, prof=.001)
    F.cx(mat, lin(cor), s0, s1, -esp, 0, -.6, y1, "lrt")
    if capa: F.cx("cimento", lin(capa), s0 - .02, s1 + .02, -esp - .04, .04, y1, y1 + .05, "aflrtb")
    F.colide_cx(s0, s1, -esp, 0, -.6, y1)


def interior(F, s0, s1, v0, v1, h, cor=(120, 116, 106)):
    """comodo atras de um portao aberto: fundo, lados, teto e piso (escuro por dentro, nao aparece o ceu)"""
    c = lin(cor); P = F.pt; f = [(0, 0), (s1 - s0, 0), (s1 - s0, 3), (0, 3)]; q = [(3, 9)] * 4
    F.M.quad("cimento", [P(s0, -v1, -.05), P(s1, -v1, -.05), P(s1, -v1, h), P(s0, -v1, h)], f, q, c, F.dir(0, 1, 0)); F.M.quad("cimento", [P(s0, -v0, h), P(s1, -v0, h), P(s1, -v1, h), P(s0, -v1, h)], f, q, c, (0, -1, 0))
    for s, k in ((s0, 1), (s1, -1)): F.M.quad("cimento", [P(s, -v0, -.05), P(s, -v1, -.05), P(s, -v1, h), P(s, -v0, h)], f, q, c, F.dir(k, 0, 0))
    F.M.quad("calcada", [P(s0, -v0, -.01), P(s1, -v0, -.01), P(s1, -v1, -.01), P(s0, -v1, -.01)], f, [(1, 9)] * 4, lin((128, 124, 116)), (0, 1, 0))


def soleira(F, s0, s1, cor=CIM): F.cx("cimento", lin(cor), s0, s1, -.22, .02, -.6, .03, "aft")
def piso(F, s0, s1, v0, v1, cor=(158, 155, 146), mat="calcada", y=-.02): F.M.quad(mat, [F.pt(s0, -v0, y), F.pt(s1, -v0, y), F.pt(s1, -v1, y), F.pt(s0, -v1, y)], [(s0, v0), (s1, v0), (s1, v1), (s0, v1)], [(1, 9)] * 4, lin(cor), (0, 1, 0))


def fazer(R):
    r = R.Rua("drops", (449.5, 574.6), (711.1, 570.8)); r.x0, r.x1 = 600.0, 708.0
    r.tira = []
    k = r.rnd
    sul(r, k); norte(r, k); fim(r, k); chao_e_fios(r, k)

    # ---- tira as casas antigas do trecho (frente dos dois lados + o que ficava na calcada)
    def dentro(tipo, x, y, z, lx, ly, lz):
        c = r.eixo(x)[1]; v = z - c
        if tipo in ("Arvores", "ArvoresC"): return 600 < x < 708 and -20 < v < 18
        if tipo == "Postes": return 601 < x < 699 and abs(v) < 8 or (lx > 8 and 560 < x < 700 and abs(v) < 8)
        if tipo == "Sinalizacao": return 600 < x < 697 and abs(v) < 3.4
        if tipo == "Construcoes": return (600.5 < x < 708 and -18.5 < v < 19 and lx < 40) or (716.5 < x < 731 and 558.5 < z < 577.5)
        return False
    R.recorta(["bloco_6_7", "bloco_5_7"], dentro, R.os.path.join(R.RAIZ, "mapa_cic/blocos"))
    r.tira = [[600.0, 551.0, 708.0, 592.0]]        # arvores e postes (listas do mapa) dentro deste retangulo saem
    return [r]


# =============================================================== lado da Drops (sul), da Haroldo pra Cid Campelo
def sul(r, k):
    M = r.M
    # ---- esquina da Haroldo: mureta velha com mato (o sobrado verde comeca depois)
    F = r.lote(602.6, 608.6, "S"); muro(F, "cimento", (146, 142, 132), 0, F.L, 1.25); muro(F.lado(0, 0, -1), "cimento", (146, 142, 132), 0, 12, 1.25)
    r.calcada(602.6, 608.6, "S", "calcada2", (150, 146, 134))
    # ---- S6: predio verde-agua, comercio embaixo e terraco com grade em cima
    F = r.lote(608.6, 622.4, "S", topo=4.5); V = (92, 146, 130); L = F.L
    portas = [(.9, 3.9, 0, 2.75, .3), (4.6, 5.7, 0, 2.2, .3), (6.9, 10.2, 0, 2.8, .3), (10.7, 13.2, 0, 2.8, .3)]
    F.parede("grafiato", lin(V), 0, L, -.6, 4.5, portas, topo=4.5)
    interior(F, .6, 5.9, .32, 7, 2.95); interior(F, 10.5, 13.5, .32, 7, 2.95, (104, 100, 92))
    F.portao_grade(.9, 3.9, 2.75, (52, 60, 58), d=-.2, esp=.10, chapa=.35); F.portao_chapa(4.6, 5.7, 2.2, (70, 78, 74), d=-.2)
    F.enrolar(6.9, 10.2, 2.8, (112, 116, 112), d=-.25); F.portao_grade(10.7, 13.2, 2.8, (52, 60, 58), d=-.2, esp=.10)
    for a, b in ((6.6, 13.5), (.6, 4.2)): F.agua("fibro", (120, 124, 120), a, b, .95, 2.86, 0, 3.12)
    for l in (F.lado(0, 0, -1), F.lado(L, 0, 1)): l.parede("cimento" if l.a @ F.a < 1 and l is not None else "grafiato", lin((138, 140, 132)), 0, 11, -.6, 4.5, topo=4.5)
    F.cx("cimento", lin((150, 148, 140)), 0, L, -11, 0, -.6, 4.5, "t", col=True); F.cx("grafiato", lin(V), 0, L, -.15, .04, 4.45, 4.72, "aflrtb")
    F.grade(5.2, L, 4.72, 5.95, (98, 92, 84), d=-.06, esp=.12, pontas=True)
    # o pedaco da esquina tem sacada de balaustre e beiral escuro
    balaustre(F, 0, 5.0, 4.72, .82, (222, 218, 206), d=-.06); casa_em_cima(F, .3, 5.4, 1.8, 9, 4.5, 2.6, (96, 142, 128), (74, 62, 56))
    F.caixa_dagua(8.6, -4.5, 4.5, (58, 96, 150)); F.antena(11.5, -1.4, 4.5, 2.4, .9)
    F.descida(6.2, 0, 0, 4.4, (120, 150, 138)); F.ar(8.6, 3.5)
    r.calcada(608.6, 622.4, "S", "calcada", (182, 178, 168), rebaixo=[(.9, 3.9), (6.9, 13.2)])
    # ---- S5: muro bege com telhinha laranja, sobrado branco atras com parabolica
    F = r.lote(622.4, 633.3, "S", topo=2.35); L = F.L; B = (216, 200, 166)
    muro(F, "pintura", B, 0, L, 2.35, [(.7, 1.7, 0, 2.1), (3.1, 6.1, 0, 2.15)])
    F.portao_chapa(.7, 1.7, 2.1, (196, 186, 160), d=-.1); F.portao_chapa(3.1, 6.1, 2.15, (190, 188, 176), d=-.1); soleira(F, .7, 1.7); soleira(F, 3.1, 6.1)
    for x in (2.35, 7.6, L - .25): F.cx("pintura", lin((206, 188, 150)), x - .16, x + .16, 0, .07, -.5, 2.35, "flrt")
    F.telha(-.1, L + .1, .34, 2.38, -.12, 2.62, LARANJA, k); F.telha(-.1, L + .1, -.58, 2.38, -.12, 2.62, LARANJA, k)
    F.interfone(2.0); F.medidor(8.3, 1.0, n=2)
    sobrado(r, F, .6, 9.8, 4.6, 12.5, (222, 216, 204), MARROM, k); F.tras(0, -4.55).parabolica(8.6, .35, 3.3, .45)
    r.calcada(622.4, 633.3, "S", "paver", (150, 150, 146), rebaixo=[(3.1, 6.1)])
    # ---- (633.5 a 649: barracao do jogo; 651 a 664.3: Drops) so a calcada
    r.calcada(633.3, 649.4, "S", "calcada", (170, 167, 157), rebaixo=[(1.0, 15)], ate=6.36); r.calcada(649.4, 664.6, "S", "calcada", (178, 174, 164), rebaixo=[(1.8, 14.6)])
    # ---- S3: muro cinza-claro com duas grades brancas, portao branco e pergolado de ferro
    F = r.lote(664.7, 675.2, "S", topo=2.5); L = F.L; G = (164, 170, 164)
    muro(F, "pintura", G, 0, L, 2.5, [(.75, 2.95, .72, 2.1), (3.75, 5.35, .72, 2.1), (6.5, 9.9, 0, 2.3)], capa=(200, 200, 194))
    for a, b in ((.75, 2.95), (3.75, 5.35)): F.grade(a, b, .74, 2.08, BR, d=-.06, esp=.115, b=.03)
    F.portao_grade(6.5, 9.9, 2.28, BR, d=-.08, esp=.075, b=.045, travessas=(.5,), folhas=2); soleira(F, 6.5, 9.9); F.descida(3.35, 0, 0, 2.3, (226, 226, 222)); F.interfone(6.15); F.medidor(5.62, .95)
    for x in range(9): F.tubo("metal", lin((232, 232, 228)), (x * 1.28 + .12, .25, 2.72), (x * 1.28 + .12, -3.4, 3.35), .03, 4)
    for d, y in ((.25, 2.72), (-1.6, 3.04), (-3.4, 3.35)): F.tubo("metal", lin((232, 232, 228)), (.1, d, y), (L - .1, d, y), .035, 4)
    for x in (.12, 5.2, L - .15): F.tubo("metal", lin((232, 232, 228)), (x, -.08, 2.5), (x, -.08, 2.8), .035, 4)
    piso(F, 0, L, .2, 6, (166, 150, 128), "ladrilho"); r.casa(F, .2, L - .2, 5.4, 13.5, 3.0, (206, 206, 198), (150, 150, 146), tipo="gable"); F.postinho(.32, -.4, 6.4)
    F.lixeira(4.6, 1.35, (222, 222, 218)); r.calcada(664.7, 675.2, "S", "calcada", (168, 163, 150), rebaixo=[(6.5, 9.9)])
    # ---- S2: muro verde-oliva com telha laranja por cima
    F = r.lote(675.2, 685.2, "S", topo=2.75); L = F.L; O = (134, 142, 110)
    muro(F, "grafiato", O, 0, L, 2.72, [(.55, 5.2, 1.12, 2.08), (6.35, 9.45, 0, 2.35)])
    F.grade(.55, 2.85, 1.14, 2.06, BR, d=-.05, esp=.1, b=.045); F.grade(2.9, 5.2, 1.14, 2.06, BR, d=-.05, esp=.1, b=.045)
    F.portao_chapa(6.35, 9.45, 2.33, (232, 232, 228), d=-.07, giro=math.pi / 2)
    for y in (.95, 1.3): F.cx("metal", lin((40, 40, 42)), 8.0, 9.0, -.06, -.02, y, y + .035, "flrtb")
    for q in range(9): F.cx("metal", lin((60, 62, 60)), 7.35, 7.95, -.068, -.05, 1.0 + q * .115, 1.03 + q * .115, "f")
    soleira(F, 6.35, 9.45); F.telha(-.12, L + .12, .62, 2.42, -.5, 3.0, LARANJA, k, forro=(70, 58, 50)); F.telha(-.12, L + .12, -1.6, 2.42, -.5, 3.0, LARANJA, k)
    F.interfone(5.75); F.cx("metal", lin((190, 190, 186)), 5.68, 5.9, 0, .02, .95, 1.2, "flrtb"); piso(F, 0, L, .2, 6, (160, 156, 148))
    r.casa(F, .2, L - .2, 4.4, 13.5, 3.1, (150, 156, 128), (178, 96, 60)); F.lixeira(4.9, 1.3, (74, 70, 64)); r.calcada(675.2, 685.2, "S", "calcada", (166, 161, 148), rebaixo=[(6.35, 9.45)])
    # ---- S1b: sobrado mostarda com o andar de cima avancado
    F = r.lote(685.2, 693.4, "S", topo=6.5); L = F.L; W = (184, 156, 108)
    F.parede("grafiato", lin(W), 0, L, -.6, 3.0, [(.45, 3.15, 0, 2.5, .3), (4.05, 6.65, 0, 2.55, .3), ], topo=3.0)
    F.portao_grade(.45, 3.15, 2.48, (58, 60, 64), d=-.18, esp=.085, b=.03, travessas=(.33, .66), folhas=2); F.enrolar(4.05, 6.65, 2.55, (126, 118, 106), d=-.22); soleira(F, .45, 3.15); soleira(F, 4.05, 6.65)
    F.cx("cimento", lin((96, 90, 82)), .2, L - .2, -4.8, -.32, -.5, 2.95, "", col=False)
    interior(F, .2, 3.6, .32, 6, 2.9)
    C = F.tras(0, .62); C.topo = 6.4
    C.parede("grafiato", lin(W), .55, L - .55, 3.0, 6.0, [(1.2, 2.75, 4.05, 5.45), (4.85, 6.4, 4.05, 5.45)], d=-.42, topo=6.4)
    for a, b in ((1.2, 2.75), (4.85, 6.4)): C.janela(a, b, 4.05, 5.45, d=-.42, grade=(214, 212, 204), cortina=(176, 170, 156), folhas=3, meio=True)
    for a, b in ((0, .55), (L - .55, L)): C.cx("grafiato", lin(W), a, b, -.62, 0, 2.72, 6.45, "flrtb")
    C.cx("grafiato", lin(W), 0, L, -.62, 0, 5.95, 6.45, "aftb"); C.cx("grafiato", lin((170, 138, 88)), 0, L, -.62, .02, 2.72, 3.02, "flrtb")
    for l in (F.lado(0, 0, -1), F.lado(L, 0, 1)): l.parede("grafiato", lin((158, 160, 128)), 0, 11, -.6, 6.4, topo=6.4)
    F.cx("cimento", lin((150, 147, 138)), 0, L, -11, 0, -.6, 6.2, "t", col=True)
    muro(F.tras(0, -5.0), "tijolo", (255, 255, 255), .1, L - .1, 7.0); F.caixa_dagua(2.0, -7.2, 6.2, (92, 92, 90)); F.caixa_dagua(4.0, -7.2, 6.2, (52, 56, 62), r=.6, h=.7)
    F.antena(L - .4, -.2, 6.45, 2.2, .2); F.cx("metal", lin((214, 176, 60)), 1.6, 1.95, -.17, -.155, 1.7, 1.9, "f")
    r.calcada(685.2, 693.4, "S", "calcada", (180, 172, 152), rebaixo=[(.45, 6.65)])
    # ---- S1a: predio mostarda da esquina, parede lisa comprida
    F = r.lote(693.4, 706.4, "S", topo=6.6); L = F.L; W = (204, 172, 112)
    fu = [(.7, 4.0, 0, 2.55, .25), (6.0, 6.75, 1.95, 2.42), (8.9, 9.65, 1.95, 2.42), (11.4, 12.0, 1.95, 2.42), (2.2, 4.1, 3.95, 5.5), (8.1, 9.5, 3.95, 5.35), (6.2, 6.8, 4.35, 5.2)]
    F.parede("grafiato", lin(W), 0, L, -.6, 6.6, fu, topo=6.6)
    interior(F, .4, 4.3, .28, 7, 2.9, (150, 140, 118)); F.portao_grade(.7, 4.0, 2.52, (168, 170, 168), d=-.16, esp=.12, b=.03, travessas=(.62,), folhas=2); soleira(F, .7, 4.0)
    for q in fu[1:4]: F.janela(*q, caix=(70, 66, 60), folhas=1, peitoril=False)
    F.janela(*fu[4], cortina=(176, 178, 182), folhas=3, meio=True); F.janela(*fu[5], cortina=(182, 176, 166), folhas=2, meio=True); F.janela(*fu[6], caix=(60, 52, 46), folhas=1, grade=(60, 52, 46))
    for a, b in ((0, .68), (4.02, L)): F.cx("pintura", lin((226, 214, 184)), a, b, 0, .02, 1.3, 1.37, "ftb")
    F.descida(4.6, 0, 0, 2.95, (222, 216, 200), .05); F.tubo("pintura", lin((222, 216, 200)), (4.6, .06, 2.95), (6.0, .06, 3.02), .05)
    P = Face(F.M, F.o + F.a * L, -F.n, F.a, F.base, 6.6); D = 12.0       # fachada da Cid Campelo
    fp = [(1.0, 4.2, 0, 2.7, .3), (5.0, 6.0, 0, 2.2, .2), (7.0, 10.4, 0, 2.7, .3), (1.6, 3.4, 4.0, 5.4), (5.2, 7.0, 4.0, 5.4), (8.6, 10.4, 4.0, 5.4)]
    P.parede("grafiato", lin(W), 0, D, -.6, 6.6, fp, topo=6.6); P.enrolar(1.0, 4.2, 2.7, (128, 130, 128), d=-.25); P.enrolar(7.0, 10.4, 2.7, (150, 52, 44), d=-.25); P.portao_chapa(5.0, 6.0, 2.2, (110, 84, 60), d=-.1)
    for q in fp[3:]: P.janela(*q, cortina=(180, 176, 166), folhas=2)
    placa(P, .8, 10.6, 2.85, 3.6, "MERCEARIA E BAZAR DA ESQUINA", (196, 40, 34), (248, 240, 214))
    F.lado(0, 0, -1).parede("cimento", lin((156, 150, 136)), 0, D, 3.0, 6.6, topo=6.6); F.cx("cimento", lin(CIM), 0, L, -D, 0, -.6, 6.6, "", col=True)
    F.agua("fibro", (150, 154, 156), -.12, L + .12, .14, 6.62, -D / 2, 7.5); F.agua("fibro", (150, 154, 156), -.12, L + .12, -D - .1, 6.62, -D / 2, 7.5)
    for l, vi in ((F.lado(0, 0, -1), -1), (P, 1)): F.M.tri("grafiato", (l.pt(0, 0, 6.6), l.pt(D, 0, 6.6), l.pt(D / 2, 0, 7.45)), ((0, -6.6), (D, -6.6), (D / 2, -7.4)), ((6, .8), (6, .8), (7, 0)), lin(W), l.dir(0, 1, 0))
    r.calcada(693.4, 706.4, "S", "calcada", (186, 180, 162), rebaixo=[(.7, 4.0)])


# =============================================================== lado de la (norte)
def norte(r, k):
    M = r.M
    # ---- N10: predinho de 3 andares verde-acinzentado, sacadas
    F = r.lote(602.8, 612.2, "N", topo=9.4); L = F.L; V = (176, 184, 164); D = 10.5
    F.parede("grafiato", lin(V), 0, L, -.6, 9.4, [(.6, 3.6, 0, 2.5, .3), (4.4, 5.4, 0, 2.2, .2), (6.4, 8.6, .9, 2.1), (1.0, 2.6, 3.0, 5.1), (5.4, 7.6, 3.9, 5.1), (1.0, 2.6, 5.9, 8.0), (5.4, 7.6, 6.8, 8.0)], topo=9.4)
    interior(F, .4, 3.9, .32, 7, 2.8); F.portao_grade(.6, 3.6, 2.45, (70, 72, 74), d=-.2, esp=.1); F.portao_chapa(4.4, 5.4, 2.2, (96, 74, 58), d=-.12); F.janela(6.4, 8.6, .9, 2.1, grade=BR)
    for y in (3.0, 5.9):
        F.janela(1.0, 2.6, y, y + 2.1, cortina=(188, 180, 164)); F.janela(5.4, 7.6, y + .9, y + 2.1, folhas=3, cortina=None if y > 4 else (150, 158, 172))
        F.cx("grafiato", lin(V), 0, 4.6, 0, 1.05, y - .16, y, "flrtb"); T = F.tras(0, 1.0); balaustre(T, 0.05, 4.55, y, .92, (232, 230, 220)); 
        for s, v in ((0.05, -1), (4.55, 1)): balaustre(F.lado(s, 1.0, v), 0, 1.0, y, .92, (232, 230, 220))
    for s, v in ((0, -1), (L, 1)):
        l = F.lado(s, 0, v); q = [(1.4, 5.6, 6.9, 7.9), (7.4, 8.8, 6.9, 7.9), (2.0, 3.6, 3.9, 5.0), (6.4, 8.0, 3.9, 5.0)]
        l.parede("grafiato", lin((166, 174, 156)), 0, D, -.6, 9.4, q, topo=9.4)
        for i, a in enumerate(q): l.janela(*a, caix=(56, 58, 60), folhas=4 if i == 0 else 2, cortina=None)
        if v > 0:       # roupa no varal da janela
            for a, b, c in ((2.2, 2.9, (206, 60, 58)), (2.95, 3.5, (232, 228, 224)), (3.55, 4.1, (196, 66, 70))): l.cx("pintura", lin(c), a, b, .1, .115, 6.2, 6.95, "af")
            l.tubo("metal", lin(AL), (1.9, .11, 6.95), (4.6, .11, 6.95), .006, 4)
    F.cx("cimento", lin(CIM), 0, L, -D, 0, -.6, 9.4, "", col=True); F.agua("fibro", (134, 132, 126), -.3, L + .3, 1.2, 9.45, -D - .2, 10.3, forro=(110, 92, 78))
    F.caixa_dagua(7.4, -6.5, 9.9, (58, 96, 150)); F.descida(4.95, 0, 0, 9.3, (196, 200, 184)); F.antena(8.6, -1.5, 9.6, 2.0, 1.2)
    r.calcada(602.8, 612.2, "N", "calcada", (164, 160, 150), rebaixo=[(.6, 3.6)])
    # ---- N9: tijolinho marrom com portao escuro
    F = r.lote(612.2, 619.4, "N", topo=2.75); L = F.L
    muro(F, "pedra", (178, 146, 116), 0, L, 3.05, [(1.2, 3.8, 0, 2.45), (4.7, 5.65, 0, 2.2)]); F.portao_chapa(1.2, 3.8, 2.42, (62, 44, 38), d=-.09); F.portao_chapa(4.7, 5.65, 2.18, (58, 42, 36), d=-.09); soleira(F, 1.2, 5.65)
    F.telha(-.1, L, 1.0, 2.7, -2.4, 3.95, (96, 66, 56), k, forro=(64, 46, 38)); F.interfone(4.25); r.casa(F, .3, L - .2, 3.0, 11, 3.2, (188, 176, 150), (110, 78, 64))
    r.calcada(612.2, 619.4, "N", "ladrilho", (214, 206, 196), rebaixo=[(1.2, 3.8)])
    # ---- N8: garagem de canjiquinha com portoes brancos frisados, telhado escuro na calcada
    F = r.lote(619.4, 632.2, "N", topo=3.0); L = F.L
    muro(F, "pedra", (188, 152, 116), 0, L, 3.18, [(1.6, 5.2, 0, 2.42), (5.32, 6.52, 0, 2.42), (6.64, 11.0, 0, 2.42)])
    for a, b in ((1.6, 5.2), (5.32, 6.52), (6.64, 11.0)): F.portao_chapa(a, b, 2.4, (236, 236, 232), d=-.05, giro=.42, quadro=.09)
    soleira(F, 1.6, 11.0); F.telha(0, L + .15, 1.15, 2.78, -2.6, 4.2, (88, 60, 52), k, forro=(58, 42, 36)); F.interfone(1.2)
    sobrado(r, F, .8, 11.8, 4.2, 13.5, (208, 194, 166), (100, 78, 68), k, h=6.0, beiral=.9)
    r.calcada(619.4, 632.2, "N", "ladrilho", (206, 200, 192), rebaixo=[(1.6, 11.0)])
    # ---- N7: muretinha branca velha com planta
    F = r.lote(632.2, 635.8, "N", topo=1.3); L = F.L
    muro(F, "cimento", (196, 192, 180), 0, L, 1.05, [(1.3, 2.4, 0, 1.05)]); F.portao_grade(1.3, 2.4, 1.3, (188, 186, 178), d=-.05, esp=.1)
    for x in (.2, .7, 2.8, 3.3): F.cx("cimento", lin((206, 202, 190)), x, x + .16, -.12, 0, 1.05, 1.5, "aflrt")
    r.casa(F, 0, L, 6.0, 13, 3.0, (196, 188, 170), (150, 146, 138), tipo="laje"); r.calcada(632.2, 635.8, "N", "calcada2", (150, 145, 132))
    # ---- N6: moldura verde com grade branca, garagem aberta e parede de tijolo do lado
    F = r.lote(635.8, 645.2, "N", topo=2.15); L = F.L; G = (120, 176, 138)
    for a, b in ((0, 2.35), (7.1, L)): muro(F, "pintura", G, a, b, .55); F.grade(a + .15, b - .15, .57, 1.92, BR, d=-.08, esp=.1, b=.03)
    pilares(F, "pintura", G, (.13, 2.35, 7.1, L - .13), 2.15, .28); F.cx("pintura", lin(G), 0, 2.35, -.2, .02, 1.92, 2.15, "aflrtb"); F.cx("pintura", lin(G), 7.1, L, -.2, .02, 1.92, 2.15, "aflrtb")
    F.portao_grade(2.5, 6.95, 1.95, (226, 224, 214), d=-.1, esp=.105, b=.04, travessas=(.12, .88)); soleira(F, 2.5, 6.95); piso(F, 0, L, 0, 8, (170, 148, 128), "calcada")
    T = F.tras(0, -8.0); T.topo = 3.3; T.parede("tijolo", lin((255, 255, 255)), 0, L, -.5, 3.3, [(1.0, 2.2, .9, 2.0), (3.4, 4.3, 0, 2.1)], topo=3.3); T.janela(1.0, 2.2, .9, 2.0, caix=(120, 90, 64)); T.portao_chapa(3.4, 4.3, 2.1, (120, 92, 66), d=-.08)
    F.lado(0, 0, 1).parede("tijolo", lin((255, 255, 255)), .2, 13, -.5, 3.3, topo=3.3); T.cx("cimento", lin((150, 146, 136)), -.1, L + .1, -6, .25, 3.3, 3.45, "aflrtb"); T.cx("cimento", lin(CIM), 0, L, -6, 0, -.5, 3.3, "", col=True)
    for x in (.3, 4.8, 8.8): T.ferros(x, -.2, 3.45)
    F.lixeira(5.9, 1.4, (120, 118, 112)); F.postinho(.12, -.35, 6.3); r.calcada(635.8, 645.2, "N", "calcada", (156, 160, 152), rebaixo=[(2.5, 6.95)])
    # ---- N5: muro de cimento velho, portao de grade escura, casinha verde
    F = r.lote(645.2, 650.6, "N", topo=1.75); L = F.L
    muro(F, "cimento", (172, 162, 144), 0, 2.2, 1.75); muro(F, "cimento", (158, 152, 140), 4.9, L, 1.95); F.cx("chapa", lin((70, 88, 92)), .5, 1.6, .005, .03, .6, 1.72, "flrt")
    F.portao_grade(2.2, 4.9, 1.8, (74, 72, 70), d=-.06, esp=.1, b=.045, travessas=(.2, .8)); soleira(F, 2.2, 4.9); r.casa(F, .2, L - .1, 3.6, 11, 2.8, (104, 158, 128), (140, 138, 130), mat="grafiato")
    r.calcada(645.2, 650.6, "N", "terra", (150, 128, 100)); 
    # ---- N4: casa branca de empena alta, fachada azul com sacada
    casa_azul(r, k)
    # ---- N3: tapume, telhado de fibro e pilha de tijolo
    F = r.lote(661.6, 668.4, "N", topo=2.0); L = F.L
    F.cx("cimento", lin((196, 200, 198)), 0, 2.6, -.05, 0, -.4, 2.05, "aflrt", col=True); F.cx("tapume", lin((206, 150, 92)), 2.75, 4.7, -.04, 0, -.3, 2.1, "aflrt", col=True); F.cx("tapume", lin((196, 140, 84)), 4.72, L, -.05, -.01, -.3, 1.95, "aflrt", col=True)
    for x in (2.68, 4.7, L - .05): F.cx("madeira", lin((120, 88, 58)), x - .05, x + .05, -.1, .02, -.3, 2.35, "aflrt")
    F.agua("fibro", (176, 172, 162), -.1, 5.6, .5, 2.2, -2.6, 2.62); obra(r, F, 0, L, 5.0, 12.5, k)
    pilha_tijolo(F, .7, 1.35, 1.5, .8, .72, k); pilha_tijolo(F, 2.6, 1.5, .8, .6, .4, k); lona(F, .55, 1.3, 1.7, .95, .78, k)
    r.calcada(661.6, 668.4, "N", "terra", (164, 122, 88))
    # ---- N2b: mureta cinza e grade escura, obra de tijolo atras
    F = r.lote(668.4, 676.2, "N", topo=1.45); L = F.L
    F.portao_grade(.3, 4.1, 1.85, (66, 70, 78), d=-.05, esp=.13, b=.025, travessas=(.15, .5, .85), folhas=2, pontas=True); soleira(F, .3, 4.1); muro(F, "cimento", (150, 150, 146), 4.2, L, 1.45); pilares(F, "cimento", (156, 154, 148), (.15, 4.2), 2.0, .24)
    piso(F, 0, L, .1, 5, (136, 160, 172)); obra(r, F, 0, L, 5.0, 12.5, k); F.postinho(.15, .28, 6.6, (120, 110, 98)); F.medidor(.32, 1.25, .02); F.lixeira(3.2, 1.35, (110, 74, 56), inclina=.12)
    r.calcada(668.4, 676.2, "N", "calcada2", (148, 144, 128), rebaixo=[(.3, 4.1)])
    # ---- N2: muro mostarda liso
    F = r.lote(676.2, 683.5, "N", topo=2.25); L = F.L; muro(F, "pintura", (216, 180, 104), 0, L, 2.25, capa=(196, 164, 98)); F.cx("metal", lin((60, 110, 170)), 5.6, 5.75, 0, .01, 1.5, 1.62, "f")
    F.cx("cimento", lin((150, 140, 116)), 2.6, 2.95, 0, .02, .9, 1.02, "flrtb"); T = F.tras(0, -5.5); r.casa(F, .3, L - .3, 5.5, 14, 3.4, (232, 232, 230), (170, 170, 166), tipo="laje")
    r.calcada(676.2, 683.5, "N", "calcada2", (156, 152, 138))
    # ---- N1: sobrado grafite da esquina
    F = r.lote(683.5, 704.8, "N", topo=6.7); L = F.L; G = (58, 68, 80); D = 9.0; MB = (236, 236, 234)
    ja = [(1.6, 3.1, 3.95, 5.35), (5.0, 6.4, 3.95, 5.3), (8.6, 10.0, 3.95, 5.3), (11.6, 12.9, 3.95, 5.3), (14.6, 15.2, 4.35, 5.1), (17.0, 18.6, 3.95, 5.3)]
    pt = [(.9, 3.9, 0, 2.75, .25), (7.6, 8.55, 0, 2.15, .15), (12.6, 13.7, 1.75, 2.3), (15.6, 16.7, 1.75, 2.3)]
    F.parede("grafiato", lin(G), 0, L, -.6, 6.7, ja + pt, topo=6.7)
    for i, q in enumerate(ja): F.janela(*q, moldura=MB, folhas=1 if i == 4 else 2, cortina=[None, (170, 172, 178), (150, 150, 158), None, None, (178, 172, 160)][i], grade=(198, 200, 200) if i in (0, 5) else None, meio=i in (0, 5))
    F.portao_chapa(.9, 3.9, 2.72, (156, 160, 160), d=-.12); F.portao_chapa(7.6, 8.55, 2.12, (96, 62, 48), d=-.08); soleira(F, .9, 3.9)
    for q in pt[2:]: F.janela(*q, caix=(120, 122, 120), folhas=4, peitoril=False)
    F.cx("pintura", lin((206, 206, 204)), 0, L, 0, .012, 3.12, 3.17, "ftb"); F.descida(11.0, 0, 0, 6.5, (58, 60, 64), .05); F.descida(4.6, 0, 3.2, 6.6, (52, 54, 58), .03)
    l = F.lado(0, 0, -1); l.parede("cimento", lin((132, 136, 140)), 0, D, -.6, 6.7, [(4.4, 6.0, 4.4, 5.0), (7.0, 8.0, 4.3, 5.0)], topo=6.7); l.janela(4.4, 6.0, 4.4, 5.0, caix=(40, 42, 44), folhas=3); l.janela(7.0, 8.0, 4.3, 5.0, caix=(40, 42, 44))
    P = Face(M, F.o + F.a * L, -F.n, F.a, F.base, 6.7); fp = [(.8, 4.0, 0, 2.7, .25), (4.8, 8.2, 0, 2.7, .25), (1.6, 3.2, 3.95, 5.3), (5.4, 7.0, 3.95, 5.3)]
    P.parede("grafiato", lin(G), 0, D, -.6, 6.7, fp, topo=6.7); P.enrolar(.8, 4.0, 2.7, (196, 198, 196), d=-.2); P.enrolar(4.8, 8.2, 2.7, (196, 198, 196), d=-.2)
    for q in fp[2:]: P.janela(*q, moldura=MB, cortina=(170, 172, 178))
    placa(P, .6, 8.4, 2.85, 3.65, "DISTRIBUIDORA DE BEBIDAS", (28, 58, 120), (250, 214, 60))
    F.cx("cimento", lin((140, 138, 132)), 0, L, -D, 0, -.6, 6.55, "t", col=True); F.cx("grafiato", lin(G), 0, L, -.15, .02, 6.65, 6.95, "aflrt"); F.tras(0, -D + .15).cx("tijolo", lin((255, 255, 255)), 0, L, -.15, 0, 6.5, 7.2, "aflrt")
    for x in (.4, 7.0, 14.0, L - .4): F.ferros(x, -.3, 6.95)
    F.cx("metal", lin((226, 228, 226)), 14.2, 15.7, .02, .75, -.4, 1.55, "flrt", col=True); F.cil("metal", lin((120, 120, 118)), 9.4, .22, 4.6, 4.75, .12, 10); F.medidor(.35, 1.2)
    r.calcada(683.5, 704.8, "N", "calcada", (172, 168, 158), rebaixo=[(.9, 3.9)])


def casa_azul(r, k):
    F = r.lote(650.6, 661.6, "N", topo=2.3); L = F.L; B = (228, 226, 216); AZ = (30, 84, 122); M = F.M
    muro(F, "pintura", B, 0, L, 2.3, [(1.55, 5.75, .98, 2.08), (6.5, 9.7, 0, 2.22)]); F.grade(1.55, 3.6, 1.0, 2.06, BR, d=-.05, esp=.09, b=.035); F.grade(3.65, 5.75, 1.0, 2.06, BR, d=-.05, esp=.09, b=.035)
    F.portao_grade(6.5, 9.7, 2.2, BR, d=-.08, esp=.085, b=.05, travessas=(.5,), folhas=2); soleira(F, 6.5, 9.7); F.cx("cimento", lin((150, 132, 112)), .12, 1.25, 0, .015, .55, 1.95, "flrt"); F.medidor(.35, .75, .015, 2); F.lixeira(6.05, 1.25, (90, 84, 78))
    u0, u1, v0, v1 = .15, L - .15, 2.7, 12.8; T = F.tras(0, -v0); T.topo = 5.9; hf, hc = 5.9, 8.7
    T.parede("pintura", lin(B), u0, u1, -.5, 2.95, [(.9, 2.6, .9, 2.1), (6.6, 9.6, 0, 2.3, .4)], topo=2.95); T.janela(.9, 2.6, .9, 2.1); T.q("vidro", (.02, .02, .02, 0), 6.6, 9.6, 0, 2.3, -.35)
    ab = [(1.3, 2.5, 3.1, 5.2), (4.7, 7.0, 3.1, 5.2)]; T.parede("grafiato", lin(AZ), u0, u1, 2.95, hf, ab, topo=hf)
    for q in ab: T.janela(*q, moldura=(238, 238, 236), cortina=(196, 194, 188), prof=.12)
    F.cx("pintura", lin(B), u0, u1, -v0, -1.25, 2.78, 2.98, "aflrtb"); G = F.tras(0, -1.32); G.grade(u0, u1, 2.98, 3.95, (238, 240, 240), d=0, esp=.12, b=.022, travessas=(.5,))
    F.cx("pintura", lin((236, 236, 232)), -.1, L + .1, -v0 - .3, -1.05, hf - .1, hf + .28, "aflrtb")      # beiral branco
    # aguas: a da frente e bem em pe, com a janela comprida do sotao
    vm = 7.4; F.agua("telhado_cinza", (112, 114, 120), -.12, L + .12, -1.1, hf + .28, -2.5, hf + 1.75, forro=(222, 222, 218)); F.agua("telhado_cinza", (112, 114, 120), -.12, L + .12, -2.5, hf + 1.75, -vm, hc); F.agua("telhado_cinza", (112, 114, 120), -.12, L + .12, -v1 - .4, hf, -vm, hc)
    dn = F.tras(0, -1.62); dn.cx("vidro", (.02, .022, .025, 0), 2.6, 8.6, -.5, .12, hf + .55, hf + 1.15, "f"); dn.cx("metal", lin((236, 236, 234)), 2.5, 8.7, -.6, .1, hf + .48, hf + .55, "flrtb"); dn.cx("metal", lin((236, 236, 234)), 2.5, 8.7, -.9, .14, hf + 1.15, hf + 1.24, "flrtb")
    for x in (2.55, 4.6, 6.6, 8.6): dn.cx("metal", lin((236, 236, 234)), x, x + .06, -.4, .13, hf + .5, hf + 1.2, "flr")
    for s, v in ((u0, -1), (u1, 1)):      # empenas altas, com a asa que desce ate o muro
        l = F.lado(s, 0, v); c = lin((224, 222, 214)); poly = [(0, -.5), (v1, -.5), (v1, hf), (vm, hc), (2.5, hf + 1.7), (1.2, hf + .2), (2.5, hf - .1), (2.5, 4.9), (0, 2.3)]
        for a in ((0, 1, 2), (0, 2, 7), (7, 2, 6), (6, 2, 3), (6, 3, 4), (6, 4, 5), (0, 7, 8)):
            q = [poly[i] for i in a]
            for sg in (1, -1): M.tri("pintura", [l.pt(p[0], .06 * sg, p[1]) for p in q], [(p[0], -p[1]) for p in q], [(max(p[1], 0), max(hc - abs(p[0] - vm) * .5 - p[1], 0)) for p in q], c, l.dir(0, sg, 0))
        l.colide_cx(0, v1, -.06, .06, -.5, 5)
    F.cx("cimento", lin(CIM), u0, u1, -v1, -v0, -.5, hf, "", col=True); F.postinho(5.95, -.45, 6.6, (170, 166, 156)); piso(F, 0, L, .1, 3, (176, 170, 160)); F.caixa_dagua(8.6, -8.5, hf + 1.9, (120, 122, 126), .5, .6)
    r.calcada(650.6, 661.6, "N", "calcada", (186, 182, 170), rebaixo=[(6.5, 9.7)])


def balaustre(F, s0, s1, y, h, cor, d=0.0):
    c = lin(cor); F.cx("pintura", c, s0, s1, d - .09, d + .05, y, y + .09, "aflrt"); F.cx("pintura", c, s0, s1, d - .1, d + .06, y + h - .09, y + h, "aflrtb")
    n = max(2, int((s1 - s0) / .22))
    for k in range(n + 1):
        x = s0 + .06 + (s1 - s0 - .12) * k / n; m = y + h * .42
        F.cil("pintura", c, x, d - .02, y + .09, m, .032, 6, .06, tampa=False); F.cil("pintura", c, x, d - .02, m, y + h - .09, .06, 6, .03, tampa=False)


def casa_em_cima(F, s0, s1, v0, v1, y, h, cor, telha):
    T = F.tras(0, -v0); T.topo = y + h; q = [(s0 + .7, s0 + 1.9, y + .9, y + 2.0), (s0 + 2.7, s0 + 3.6, y, y + 2.1)]; T.parede("grafiato", lin(cor), s0, s1, y, y + h, q, topo=y + h); T.janela(*q[0], cortina=(180, 176, 160)); T.portao_chapa(q[1][0], q[1][1], q[1][3], (96, 72, 54), d=-.08, y0=y)
    for s, v in ((s0, -1), (s1, 1)): F.lado(s, -v0, v).parede("grafiato", lin(cor), 0, v1 - v0, y, y + h, topo=y + h)
    F.agua("telhado", telha, s0 - .4, s1 + .4, -v0 + .9, y + h - .1, -(v0 + v1) / 2, y + h + .9, forro=(80, 62, 50)); F.agua("telhado", telha, s0 - .4, s1 + .4, -v1 - .3, y + h - .1, -(v0 + v1) / 2, y + h + .9)


def sobrado(r, F, s0, s1, v0, v1, cor, telha, k, h=5.9, beiral=.7):
    """casa de dois andares recuada, telhado de duas aguas"""
    T = F.tras(0, -v0); T.topo = h; L = s1 - s0; c = lin(cor)
    q = [(s0 + .8, s0 + 2.5, 3.75, 5.0), (s0 + L * .42, s0 + L * .42 + 1.9, 3.75, 5.0), (s1 - 2.0, s1 - .8, 3.75, 5.0), (s0 + .9, s0 + 2.5, .9, 2.1), (s0 + L * .45, s0 + L * .45 + 1.0, 0, 2.1)]
    T.parede("pintura", c, s0, s1, -.5, h, q, topo=h)
    for i, a in enumerate(q[:4]): T.janela(*a, caix=(70, 60, 52) if i % 2 == 0 else (214, 214, 210), cortina=(182, 176, 160) if i else None, folhas=2)
    T.portao_chapa(q[4][0], q[4][1], 2.1, (110, 80, 56), d=-.08); T.cx("cimento", lin((176, 172, 162)), s0, s1, -.02, .9, 2.85, 3.0, "aflrtb")
    for s, v in ((s0, -1), (s1, 1)):
        l = F.lado(s, -v0, v); l.parede("cimento" if v > 0 else "pintura", c if v < 0 else lin((184, 180, 168)), 0, v1 - v0, -.5, h, topo=h); m = (v1 - v0) / 2
        F.M.tri("pintura", (l.pt(0, 0, h), l.pt(2 * m, 0, h), l.pt(m, 0, h + m * .42)), ((0, -h), (2 * m, -h), (m, -h - 1)), ((h, 1), (h, 1), (h + 1, 0)), c, l.dir(0, 1, 0))
    m = (v0 + v1) / 2; hc = h + (v1 - v0) / 2 * .42
    F.agua("telhado", telha, s0 - .5, s1 + .5, -v0 + beiral, h - beiral * .42, -m, hc, forro=(92, 70, 56), esp=.1); F.agua("telhado", telha, s0 - .5, s1 + .5, -v1 - .4, h - .17, -m, hc)
    F.cx("cimento", c, s0, s1, -v1, -v0, -.5, h, "", col=True)


def obra(r, F, s0, s1, v0, v1, k):
    """construcao parada: tijolo a vista, vao sem janela, laje e escora de madeira"""
    T = F.tras(0, -v0); T.topo = 2.95; L = s1 - s0
    q = [(s0 + .9, s0 + 2.1, .95, 2.1), (s0 + 2.9, s0 + 3.8, 0, 2.15), (s0 + L * .68, s0 + L * .68 + 1.4, .95, 2.1)]; T.parede("tijolo", (1, 1, 1, 1), s0, s1, -.4, 2.95, q, topo=2.95)
    for a in q: T.cx("pintura", (.012, .012, .012, 1), a[0], a[1], -2.0, -1.9, a[2], a[3], "f"); T.cx("cimento", lin((158, 154, 144)), a[0] - .15, a[1] + .15, -.13, .004, a[3], a[3] + .14, "fb")
    for x in (s0, s0 + L / 2 - .1, s1 - .2): T.cx("cimento", lin((160, 156, 146)), x, x + .2, -.14, .01, -.4, 2.95, "flr")
    for s, v in ((s0, -1), (s1, 1)): F.lado(s, -v0, v).parede("tijolo", (1, 1, 1, 1), 0, v1 - v0, -.4, 2.95, topo=2.95)
    T.cx("cimento", lin((166, 162, 152)), s0 - .1, s1 + .1, -(v1 - v0) - .1, .7, 2.95, 3.12, "aflrtb"); T.cx("cimento", lin(CIM), s0, s1, -(v1 - v0), 0, -.4, 2.95, "", col=True)
    for i in range(int(L / 1.15)): x = s0 + .4 + i * 1.15; T.cil("madeira", lin((170, 132, 92)), x + k.uniform(-.1, .1), .5, -.1, 2.95, .045, 6)
    T.cx("madeira", lin((176, 140, 98)), s0, s1, .42, .5, 2.75, 2.94, "aflrtb")
    for x in (s0 + .3, s0 + L / 2, s1 - .3): T.ferros(x, -.2, 3.12)


def pilha_tijolo(F, s, d, a, b, h, k):
    nf = int(h / .1)
    for f in range(nf):
        for i in range(int(a / .3)):
            for j in range(int(b / .21)):
                if f > nf * .55 and k.random() < .3: continue
                x, y = s + i * .3 + k.uniform(-.015, .015), d - b / 2 + j * .21 + k.uniform(-.015, .015); g = k.uniform(.75, 1.12)
                F.cx("barro", lin([min(255, v * g) for v in (198, 104, 64)]), x, x + .285, y, y + .19, f * .1 - .02, f * .1 + .072, "aflrt")
    F.colide_cx(s, s + a, d - b / 2, d + b / 2, 0, h)


def lona(F, s, d, a, b, h, k):
    """lona preta jogada por cima da pilha"""
    n, m = 12, 9; H = {}
    for i in range(n + 1):
        for j in range(m + 1):
            u, v = i / n, j / m; e = min(u, 1 - u, v, 1 - v); y = h * min(1, e / .3) ** .55 * (.78 + .3 * math.sin(u * 7 + v * 3) * math.sin(v * 5 + 1) + .1 * math.sin(u * 23 + v * 17)); H[i, j] = F.pt(s - .1 + (a + .2) * u + k.uniform(-.03, .03), d - b / 2 - .1 + (b + .2) * v + k.uniform(-.02, .02), max(.02, y * k.uniform(.9, 1.06)))
    for i in range(n):
        for j in range(m): F.M.quad("lona", [H[i, j], H[i + 1, j], H[i + 1, j + 1], H[i, j + 1]], [(i * .1, j * .1), (i * .1 + .1, j * .1), (i * .1 + .1, j * .1 + .1), (i * .1, j * .1 + .1)], [(2, 9)] * 4, lin((26, 26, 28)), (0, 1, 0))


PLACAS = []
def placa(F, s0, s1, y0, y1, texto, fundo, letra):
    """testeira de loja: a faixa vira uma linha do atlas de letreiros (nome inventado)"""
    i = len(PLACAS); PLACAS.append((texto, fundo, letra, (s1 - s0) / (y1 - y0))); F.cx("metal", lin((60, 60, 62)), s0, s1, 0, .14, y0, y1, "lrtb"); P = F.pt; d = .145
    p = [P(s0, d, y0), P(s1, d, y0), P(s1, d, y1), P(s0, d, y1)]; uv = [(0, (i + 1) / 8), (1, (i + 1) / 8), (1, i / 8), (0, i / 8)]
    # olhando de frente a direita da placa e -s quando a base (a, y, n) e canhota
    if (F.a[0] * F.n[1] - F.a[1] * F.n[0]) < 0: uv = [(1 - u, v) for u, v in uv]
    F.M.quad("letreiro", p, uv, [(9, 9)] * 4, (1, 1, 1, 1), F.dir(0, 1, 0))


# =============================================================== comercios da Cid Campelo que fecham a vista da rua
def fim(r, k):
    y = lambda x, z: __import__("rua_real").chao(x, z) if False else r_chao(r, x, z)
    a, n = (0.05, .99875), (-.99875, .05); M = r.M
    # amarelo, com varanda envidracada em cima
    o = (718.7, 559.6); F = Face(M, o, a, n, max(y(718.7, 560), y(718.7, 568)) + .09, 6.4); L = 8.8; Y = (228, 196, 116)
    q = [(.8, 2.6, 0, 2.6, .3), (3.6, 4.6, 0, 2.3, .2), (5.6, 8.0, 0, 2.6, .3)]; F.parede("pintura", lin(Y), 0, L, -.6, 3.7, q, topo=3.7); F.enrolar(.8, 2.6, 2.6, (226, 226, 222), d=-.2); F.portao_grade(3.6, 4.6, 2.3, (80, 82, 84), d=-.1); F.q("vidro", (.02, .02, .02, 0), 5.6, 8.0, 0, 2.6, -.28); F.grade(5.6, 8.0, 0, 2.6, (200, 200, 198), d=-.18, esp=.2)
    F.agua("fibro", (232, 230, 222), .5, 3.0, 1.1, 2.55, 0, 2.85); placa(F, .4, 5.0, 2.9, 3.55, "FARMÁCIA DO BAIRRO", (240, 240, 236), (22, 110, 70)); F.cx("cimento", lin((210, 204, 188)), -.1, L + .1, -.2, .45, 3.7, 3.9, "aflrtb")
    F.cx("pintura", lin(Y), 0, L, -.12, .3, 3.9, 4.75, "aflrt"); G = F.tras(0, .22)
    for i in range(9): G.cx("metal", lin((40, 42, 44)), i * L / 8 - .03, i * L / 8 + .03, 0, .06, 4.75, 6.2, "flr")
    G.q("vidro", (.02, .022, .025, 0), 0, L, 4.75, 6.2, .02); G.cx("metal", lin((40, 42, 44)), 0, L, 0, .06, 5.4, 5.45, "ftb"); F.agua("fibro", (196, 198, 196), -.3, L + .3, .9, 6.25, -9, 7.2)
    for s, v in ((0, -1), (L, 1)): F.lado(s, 0.2, v).parede("pintura", lin((206, 190, 150)), 0, 9, -.6, 6.3, topo=6.3)
    F.cx("cimento", lin(CIM), 0, L, -9, 0, -.6, 6.2, "", col=True)
    # rosa-antigo com marquise branca
    o = (719.2, 568.6); F = Face(M, o, a, n, max(y(719.2, 569), y(719.2, 576)) + .09, 6.6); L = 8.2; C = (184, 108, 108)
    q = [(.6, 3.0, 0, 2.6, .3), (4.0, 7.6, 0, 2.6, .3)]; F.parede("pedra", lin((190, 150, 130)), 0, L, -.6, 2.85, q, topo=2.85)
    for a0, b0 in ((.6, 3.0), (4.0, 7.6)): F.q("vidro", (.02, .02, .02, 0), a0, b0, 0, 2.6, -.28); F.grade(a0, b0, 0, 2.6, (60, 62, 66), d=-.22, esp=.6, b=.04)
    F.cx("pintura", lin((236, 236, 232)), -.1, L + .1, 0, 1.0, 2.85, 3.75, "flrtb"); placa(F.tras(0, .87), .3, 6.8, 2.92, 3.68, "PANIFICADORA E CONFEITARIA", (238, 238, 234), (150, 44, 40))
    q = [(1.0, 2.6, 4.35, 5.4), (4.2, 5.8, 4.35, 5.4)]; F.parede("grafiato", lin(C), 0, L, 3.75, 6.6, q, topo=6.6)
    for w in q: F.janela(*w, cortina=(190, 190, 184), grade=(230, 230, 226))
    for s, v in ((0, -1), (L, 1)): F.lado(s, 0, v).parede("grafiato", lin((170, 104, 102)), 0, 9, -.6, 6.6, topo=6.6)
    F.agua("fibro", (190, 190, 186), -.3, L + .3, .4, 6.62, -9, 7.6); F.cx("cimento", lin(CIM), 0, L, -9, 0, -.6, 6.6, "", col=True); F.caixa_dagua(6.6, -3, 6.9, (58, 96, 150))


def r_chao(r, x, z):
    import sys
    return sys.modules["__main__"].chao(x, z)


# =============================================================== asfalto, postes e fios
def chao_e_fios(r, k):
    # remendos do asfalto, tampas e manchas de cimento (como na foto)
    for (x, d, L, W, c, g) in ((610, 1.2, 5.2, 1.5, (112, 110, 106), .02), (627, -1.6, 3.2, 1.1, (120, 118, 113), -.03), (641, .3, 7.5, .7, (106, 104, 100), .0), (659, 1.9, 2.4, 1.2, (118, 116, 112), .05), (690, -.8, 4.6, 1.3, (110, 108, 104), -.02), (699, 1.4, 2.2, 1.8, (102, 100, 97), .03)): r.mancha(x, d, L, W, c, "asfalto", g)
    for (x, d, L, W, c) in ((669, -1.7, 4.6, 2.2, (150, 147, 139)), (655, 2.2, 1.6, 1.0, (142, 138, 130)), (683, 2.1, 1.8, .9, (146, 142, 134))): r.borrao(x, d, L, W, c)
    for x, d in ((618, .4), (647, -.5), (673, .5), (696, .2)): r.disco(x, d)
    for x, l in ((653, 1), (694, -1)):       # boca de lobo
        F = Face(r.M, r.eixo(x) + r.nn * l * (r.meia - .02), r.a, -r.nn * l, r_chao(r, *(r.eixo(x) + r.nn * l * 3.3))); F.cx("pintura", (.01, .01, .01, 1), 0, 1.0, .02, .42, .0, .012, "t")
        for q in range(12): F.cx("metal", lin((104, 88, 72)), q * .085, q * .085 + .035, .02, .42, .012, .026, "t")
    r.monte(646.6, -4.3, 1.5, .8, .42, (142, 140, 136))
    for x, d, e in ((674.6, -4.75, 1.5), (675.2, -5.0, 1.1), (633.0, -6.6, 1.5), (634.3, -6.9, 1.8), (635.1, -6.5, 1.2), (604.0, 6.4, 1.6), (605.6, 6.9, 1.9), (607.6, 6.6, 1.3), (646.0, -6.4, 1.2)):
        q = r.eixo(x) + r.nn * d; r.planta("moita", q[0], r_chao(r, *q) + .05, q[1], e)
    for x, d, e in ((606.4, 8.6, .8), (634.2, -8.4, .75), (669.6, -9.6, .6)): q = r.eixo(x) + r.nn * d; r.planta("arvore", q[0], r_chao(r, *q) - .05, q[1], e); r.obst.append([round(float(q[0]), 2), round(float(q[1]), 2), .16, round(r_chao(r, *q), 2)])
    for a in (("corsa", 690.5, "N", (176, 178, 180)), ("golg2", 699.8, "N", (58, 60, 62)), ("bora", 668.6, "S", (24, 24, 26)), ("fusca", 617.0, "S", (222, 220, 212)), ("golg5", 627.6, "N", (150, 30, 32), 2.3)): r.carro(*a)
    # postes do lado da Drops (na foto sao escuros, de madeira/concreto velho)
    P0 = r.poste(0, existe=(542.0, 569.3), h=9.0); P0["n"] = r.nn
    P = [r.poste(603.4), r.poste(632.6, trafo=True), r.poste(664.9), r.poste(684.9, luz=False), r.poste(707.6)]
    ant = P0
    for q in P: r.fiacao(ant, q); ant = q
    # do ultimo poste cruza a Cid Campelo ate o outro lado
    E = r.poste(0, existe=(717.6, 579.4), h=9.0); r.M_E = E; Fp = Face(r.M, E["p"], r.a, r.ns, E["y"]); Fp.cil("madeira", lin((96, 84, 72)), 0, 0, -.4, 9.0, .15, 10, .1); r.obst.append([717.6, 579.4, .2, round(E["y"], 2)]); r.fiacao(ant, E)
    # ramais pras casas
    for (x, l, d, h, i) in ((612, "S", -.3, 4.6, 0), (626, "S", -4.4, 5.6, 1), (665.0, "S", -.4, 6.2, 2), (689, "S", .4, 6.2, 3), (700, "S", 0, 6.0, 4), (606, "N", 0, 8.8, 0), (616, "N", -2.8, 4.6, 0), (628, "N", -4, 6.2, 1),
                          (636, "N", -.35, 6.1, 1), (648, "N", -3.4, 3.6, 2), (656.6, "N", -.45, 6.4, 2), (668.6, "N", .28, 6.4, 2), (680, "N", -5.4, 4.0, 3), (686, "N", 0, 6.3, 3), (702, "N", 0, 6.4, 4)):
        F = r.lote(x, x + 1, l); r.ligar(F, 0, d, h, P[i], n=2)
