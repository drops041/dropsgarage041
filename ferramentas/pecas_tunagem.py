"""(24/12) PEÇAS DA TUNAGEM (segundo andar): modelos próprios, feitos aqui no Blender por código (sem marca, sem licença
de terceiros): turbina, escapamento, comando + engrenagens, filtro, intercooler, nitro, motor 4 cilindros no cavalete,
notebook do remap, prateleira de aço e bancada.
uso: python (com o módulo bpy) ferramentas/pecas_tunagem.py saida.glb
"""
import math
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector

SAIDA = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
MATS = {}


def mat(nome, cor, metal=0.0, asp=0.5, brilho=0.0):
    if nome not in MATS:
        m = bpy.data.materials.new(nome)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (*cor, 1)
        b.inputs["Metallic"].default_value = metal
        b.inputs["Roughness"].default_value = asp
        if brilho:
            b.inputs["Emission Color"].default_value = (*cor, 1)
            b.inputs["Emission Strength"].default_value = brilho
        MATS[nome] = m
    return MATS[nome]


ALU = lambda: mat("aluminio", (0.62, 0.63, 0.65), 0.95, 0.34)
POLIDO = lambda: mat("inox", (0.78, 0.78, 0.80), 1.0, 0.14)
FERRO = lambda: mat("ferro_fundido", (0.17, 0.12, 0.10), 0.55, 0.72)
ACO = lambda: mat("aco_escuro", (0.07, 0.07, 0.08), 0.6, 0.45)
PRETO = lambda: mat("plastico_preto", (0.015, 0.015, 0.017), 0.0, 0.5)
BORR = lambda: mat("borracha", (0.01, 0.01, 0.01), 0.0, 0.85)
AMAR = lambda: mat("amarelo_drops", (1.0, 0.55, 0.0), 0.0, 0.4)
VERM = lambda: mat("vermelho", (0.55, 0.01, 0.01), 0.1, 0.35)
AZUL = lambda: mat("azul_nitro", (0.01, 0.07, 0.42), 0.35, 0.25)
TITA = lambda: mat("titanio_queimado", (0.16, 0.13, 0.42), 1.0, 0.2)
LATAO = lambda: mat("latao", (0.75, 0.48, 0.16), 1.0, 0.3)
MAD = lambda: mat("madeira_bancada", (0.28, 0.16, 0.08), 0.0, 0.6)
CINZA = lambda: mat("cinza_prateleira", (0.12, 0.125, 0.135), 0.35, 0.5)
VERM_CAM = lambda: mat("tampa_valvulas", (0.62, 0.03, 0.015), 0.2, 0.42)


class Peca:
    """junta vários pedaços num objeto só, com a origem no pé da peça"""
    def __init__(self, nome):
        self.nome, self.objs = nome, []

    def _novo(self, bm, m, liso=35.0, chanfro=0.0, seg=2):
        me = bpy.data.meshes.new(self.nome)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new(self.nome, me)
        bpy.context.collection.objects.link(o)
        me.materials.append(m)
        if chanfro:
            md = o.modifiers.new("ch", "BEVEL"); md.width = chanfro; md.segments = seg; md.limit_method = "ANGLE"; md.angle_limit = math.radians(40)
        with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o], selected_editable_objects=[o]):
            if chanfro:
                bpy.ops.object.modifier_apply(modifier="ch")
            bpy.ops.object.shade_smooth_by_angle(angle=math.radians(liso))
        self.objs.append(o)
        return o

    def caixa(self, tam, pos, m, chanfro=0.004, rot=(0, 0, 0)):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
        M = Matrix.Translation(pos) @ rotm(rot) @ Matrix.Diagonal((*tam, 1))
        bm.transform(M)
        return self._novo(bm, m, chanfro=chanfro)

    def cil(self, r, comp, pos, eixo="z", m=None, r2=None, seg=28, chanfro=0.0, rot=None):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=comp)
        R = {"z": Matrix(), "x": Matrix.Rotation(math.pi / 2, 4, "Y"), "y": Matrix.Rotation(-math.pi / 2, 4, "X")}[eixo]
        bm.transform(Matrix.Translation(pos) @ (rotm(rot) if rot else Matrix()) @ R)
        return self._novo(bm, m, chanfro=chanfro)

    def torno(self, perfil, pos, eixo="z", m=None, seg=36, rot=None):
        """perfil = [(raio, altura)...] girado no eixo"""
        bm = bmesh.new(); voltas = []
        for r, z in perfil:
            voltas.append([bm.verts.new((r * math.cos(a), r * math.sin(a), z)) for a in [2 * math.pi * k / seg for k in range(seg)]] if r > 1e-5 else [bm.verts.new((0, 0, z))])
        for A, B in zip(voltas, voltas[1:]):
            for k in range(seg):
                a, b = A[k % len(A)], A[(k + 1) % len(A)]
                c, d = B[(k + 1) % len(B)], B[k % len(B)]
                vs = []
                for v in (a, b, c, d):
                    if v not in vs: vs.append(v)
                if len(vs) >= 3: bm.faces.new(vs)
        R = {"z": Matrix(), "x": Matrix.Rotation(math.pi / 2, 4, "Y"), "y": Matrix.Rotation(-math.pi / 2, 4, "X")}[eixo]
        bm.transform(Matrix.Translation(pos) @ (rotm(rot) if rot else Matrix()) @ R)
        return self._novo(bm, m)

    def tubo(self, pts, raio, m, seg=16, fecha=True, raios=None, passo=0.02):
        """tubo que passa pelos pontos (curva suave)"""
        P = suave([Vector(p) for p in pts], passo)
        n = len(P); bm = bmesh.new(); aneis = []
        t0 = (P[1] - P[0]).normalized()
        u = t0.orthogonal().normalized()
        for i, p in enumerate(P):
            t = ((P[min(i + 1, n - 1)] - P[max(i - 1, 0)])).normalized()
            u = (u - t * u.dot(t)).normalized(); v = t.cross(u)
            r = raio if raios is None else raios[0] + (raios[1] - raios[0]) * i / (n - 1)
            aneis.append([bm.verts.new(p + (u * math.cos(a) + v * math.sin(a)) * r) for a in [2 * math.pi * k / seg for k in range(seg)]])
        for A, B in zip(aneis, aneis[1:]):
            for k in range(seg):
                bm.faces.new([A[k], A[(k + 1) % seg], B[(k + 1) % seg], B[k]])
        if fecha:
            bm.faces.new(aneis[0][::-1]); bm.faces.new(aneis[-1])
        return self._novo(bm, m, liso=50)

    def caracol(self, centro, eixo_r, r0, r1, larg, m, sai=0.10, seg=20):
        """voluta de turbina: tubo que engorda em volta do eixo x e sai reto por cima"""
        bm = bmesh.new(); aneis = []; N = 44
        for i in range(N + 7):
            f = min(i / N, 1.0)
            r = r0 + (r1 - r0) * f
            a = math.radians(-60 + 330 * f)
            R = eixo_r + r * 0.85
            c = Vector((0, R * math.cos(a), R * math.sin(a)))
            t = Vector((0, -math.sin(a), math.cos(a)))
            if i > N:
                c = c + t * sai * (i - N) / 6
            rad = Vector((0, math.cos(a), math.sin(a)))
            aneis.append([bm.verts.new(Vector(centro) + c + rad * r * math.cos(q) + Vector((1, 0, 0)) * r * larg * math.sin(q)) for q in [2 * math.pi * k / seg for k in range(seg)]])
        for A, B in zip(aneis, aneis[1:]):
            for k in range(seg):
                bm.faces.new([A[k], A[(k + 1) % seg], B[(k + 1) % seg], B[k]])
        bm.faces.new(aneis[0][::-1])
        fim = [v.co.copy() for v in aneis[-1]]
        self._novo(bm, m, liso=50)
        c = sum(fim, Vector()) / len(fim)
        a = math.radians(270)
        return c, Vector((0, -math.sin(a), math.cos(a))), r1

    def parafusos(self, centro, raio, n, eixo, m, r=0.006, alt=0.008, ini=0.0):
        for k in range(n):
            a = ini + 2 * math.pi * k / n
            d = {"x": (0, math.cos(a), math.sin(a)), "y": (math.cos(a), 0, math.sin(a)), "z": (math.cos(a), math.sin(a), 0)}[eixo]
            self.cil(r, alt, Vector(centro) + Vector(d) * raio, eixo, m, seg=6)

    def fim(self, pai=None, pos=None):
        o = self.objs[0]
        with bpy.context.temp_override(object=o, active_object=o, selected_objects=self.objs, selected_editable_objects=self.objs):
            bpy.ops.object.join()
        o.name = o.data.name = self.nome
        return o


def rotm(r):
    return Matrix.Rotation(r[2], 4, "Z") @ Matrix.Rotation(r[1], 4, "Y") @ Matrix.Rotation(r[0], 4, "X")


def suave(P, passo):
    """Catmull-Rom passando pelos pontos"""
    if len(P) == 2:
        return P
    Q = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]
        n = max(2, int((c - b).length / passo))
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(P[-1])
    return out


# ================================================================== TURBINA (30 cm)
def turbina(nome="turbina"):
    p = Peca(nome); z = 0.150
    # caixa fria (alumínio) à esquerda e quente (ferro) à direita
    c, d, r = p.caracol((-0.075, 0, z), 0.052, 0.016, 0.036, 1.0, ALU(), sai=0.07)
    p.torno([(r + 0.002, -0.012), (r + 0.007, -0.012), (r + 0.007, 0.004), (r + 0.001, 0.004), (r - 0.004, 0.004), (r - 0.006, -0.05)], c, m=ALU(), rot=(math.pi / 2, 0, 0) if abs(d.y) > 0.5 else (0, 0, 0))
    p.torno([(0.030, 0.0), (0.044, 0.0), (0.044, 0.030), (0.056, 0.050), (0.056, 0.056), (0.050, 0.056), (0.040, 0.030), (0.034, 0.012), (0.034, -0.01)], (-0.170 + 0.056, 0, z), "x", ALU(), rot=(0, 0, math.pi))
    p.torno([(0.0, 0.0), (0.078, 0.0), (0.082, 0.006), (0.082, 0.016), (0.0, 0.016)], (-0.052, 0, z), "x", ALU())
    # rotor visível na boca
    p.torno([(0.0, 0.052), (0.009, 0.050), (0.010, 0.03), (0.034, 0.0)], (-0.112, 0, z), "x", ALU(), seg=20, rot=(0, 0, math.pi))
    for k in range(9):
        a = 2 * math.pi * k / 9
        p.caixa((0.028, 0.026, 0.0016), (-0.122, math.cos(a) * 0.021, z + math.sin(a) * 0.021), ALU(), 0, rot=(a, 0.0, 0.5))
    p.torno([(0.0, 0.0), (0.036, 0.0), (0.030, 0.012), (0.026, 0.03), (0.030, 0.048), (0.038, 0.062), (0.0, 0.062)], (-0.036, 0, z), "x", FERRO())       # miolo
    p.cil(0.013, 0.05, (-0.006, 0, z + 0.04), "z", LATAO(), seg=6)
    p.cil(0.013, 0.05, (-0.006, 0, z - 0.04), "z", FERRO())
    c2, d2, r2 = p.caracol((0.062, 0, z), 0.044, 0.018, 0.034, 1.0, FERRO(), sai=0.05)
    p.caixa((0.105, 0.016, 0.085), c2 + Vector((0, d2.y * 0.004, 0)), FERRO(), 0.004)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.cil(0.008, 0.024, c2 + Vector((sx * 0.041, 0, sz * 0.031)), "y", ACO(), seg=6)
    p.torno([(0.0, 0.0), (0.070, 0.0), (0.074, 0.006), (0.074, 0.014), (0.048, 0.018), (0.044, 0.05), (0.054, 0.052), (0.054, 0.060), (0.038, 0.060), (0.036, 0.02), (0.0, 0.02)], (0.076, 0, z), "x", FERRO())
    p.parafusos((0.088, 0, z), 0.066, 8, "x", ACO(), 0.006, 0.012)
    p.parafusos((-0.036, 0, z), 0.074, 8, "x", ACO(), 0.005, 0.012)
    # válvula de alívio: lata, haste e suporte
    p.torno([(0.0, 0.0), (0.026, 0.0), (0.031, 0.006), (0.031, 0.030), (0.024, 0.044), (0.0, 0.046)], (-0.05, 0.085, z + 0.075), "x", mat("ouro", (0.8, 0.45, 0.08), 1.0, 0.25))
    p.cil(0.004, 0.13, (0.045, 0.085, z + 0.075), "x", POLIDO(), seg=10)
    p.caixa((0.004, 0.05, 0.06), (-0.052, 0.075, z + 0.055), ACO(), 0.001)
    p.tubo([(-0.030, 0.085, z + 0.105), (-0.06, 0.07, z + 0.14), (-0.10, 0.03, z + 0.12), (-0.105, 0.0, z + 0.078)], 0.005, BORR(), 10)
    # base (pra ficar de pé na prateleira)
    p.caixa((0.20, 0.16, 0.012), (0.0, 0, 0.006), ACO(), 0.003)
    p.caixa((0.020, 0.10, 0.075), (-0.005, 0, 0.045), ACO(), 0.003)
    return p.fim()


# ================================================================== ESCAPAMENTO (abafador + saída dupla), 1,25 m no x
def escape():
    p = Peca("escape"); z = 0.10
    bm = bmesh.new(); ane = []; seg = 40
    perf = [(-0.235, 0.82), (-0.225, 0.97), (-0.21, 1.0), (0.21, 1.0), (0.225, 0.97), (0.235, 0.82)]
    for x, k in perf:
        ane.append([bm.verts.new((x + 0.18, 0.125 * k * math.copysign(abs(math.cos(a)) ** 0.75, math.cos(a)), z + 0.075 * k * math.copysign(abs(math.sin(a)) ** 0.75, math.sin(a)))) for a in [2 * math.pi * q / seg for q in range(seg)]])
    for A, B in zip(ane, ane[1:]):
        for q in range(seg): bm.faces.new([A[q], A[(q + 1) % seg], B[(q + 1) % seg], B[q]])
    bm.faces.new(ane[0][::-1]); bm.faces.new(ane[-1])
    p._novo(bm, POLIDO(), liso=30)
    p.caixa((0.11, 0.004, 0.035), (0.18, -0.1245, z), AMAR(), 0.001)
    p.tubo([(-0.055, 0, z), (-0.16, 0, z), (-0.28, 0.03, z + 0.05), (-0.42, 0.05, z + 0.06), (-0.60, 0.05, z + 0.0)], 0.030, POLIDO(), 24)
    p.torno([(0.030, -0.01), (0.055, -0.01), (0.055, 0.002), (0.024, 0.002), (0.024, -0.03)], (-0.60, 0.05, z), "x", ACO(), rot=(0, 0, math.pi))
    p.parafusos((-0.60, 0.05, z), 0.043, 3, "x", LATAO(), 0.007, 0.02)
    for s in (-1, 1):
        p.tubo([(0.40, s * 0.02, z), (0.47, s * 0.05, z), (0.53, s * 0.062, z), (0.57, s * 0.062, z)], 0.028, POLIDO(), 20)
        p.torno([(0.034, 0.0), (0.041, 0.004), (0.041, 0.115), (0.044, 0.122), (0.041, 0.128), (0.036, 0.122), (0.035, 0.02)], (0.545, s * 0.062, z), "x", TITA())
        p.cil(0.0345, 0.002, (0.60, s * 0.062, z), "x", PRETO())
    for x in (0.05, 0.31):                 # cintas e pés
        p.caixa((0.022, 0.255, 0.004), (x, 0, z + 0.077), ACO(), 0.001)
        p.caixa((0.03, 0.20, 0.028), (x, 0, 0.014), ACO(), 0.004)
    p.caixa((0.03, 0.06, 0.13), (-0.42, 0.05, 0.065), ACO(), 0.004)
    return p.fim()


# ================================================================== COMANDO (dois eixos com ressaltos e polias) num berço
def comando():
    p = Peca("comando")
    for i, y in enumerate((-0.055, 0.055)):
        z = 0.085
        p.cil(0.013, 0.50, (0, y, z), "x", POLIDO())
        for k in range(5):
            p.cil(0.0185, 0.022, (-0.20 + k * 0.10, y, z), "x", POLIDO())
        for k in range(8):
            x = -0.175 + k * 0.05
            a = math.radians([0, 25, 180, 205, 270, 295, 90, 115][k] + i * 110)
            bm = bmesh.new(); vs = []
            N = 28
            for s in (-0.0085, 0.0085):
                v = []
                for q in range(N):
                    b = 2 * math.pi * q / N
                    r = 0.0175 + 0.0125 * max(0.0, math.cos(b)) ** 3
                    v.append(bm.verts.new((x + s, y + r * math.cos(b + a), z + r * math.sin(b + a))))
                vs.append(v)
            for q in range(N): bm.faces.new([vs[0][q], vs[0][(q + 1) % N], vs[1][(q + 1) % N], vs[1][q]])
            bm.faces.new(vs[0][::-1]); bm.faces.new(vs[1])
            p._novo(bm, POLIDO(), liso=40)
        # polia dentada roxa/vermelha regulável
        R = 0.052; bm = bmesh.new(); vs = []; D = 36
        for s in (0.262, 0.284):
            vs.append([bm.verts.new((s, y + (R + (0.0035 if q % 4 < 2 else 0)) * math.cos(2 * math.pi * q / (D * 4)), z + (R + (0.0035 if q % 4 < 2 else 0)) * math.sin(2 * math.pi * q / (D * 4)))) for q in range(D * 4)])
        for q in range(D * 4): bm.faces.new([vs[0][q], vs[0][(q + 1) % (D * 4)], vs[1][(q + 1) % (D * 4)], vs[1][q]])
        bm.faces.new(vs[0][::-1]); bm.faces.new(vs[1])
        p._novo(bm, VERM(), liso=25)
        p.torno([(0.0, 0), (0.030, 0), (0.030, 0.006), (0.0, 0.008)], (0.284, y, z), "x", ALU())
        p.parafusos((0.288, y, z), 0.021, 5, "x", ACO(), 0.004, 0.008)
    for x in (-0.20, 0.0, 0.20):
        p.caixa((0.03, 0.20, 0.050), (x, 0, 0.037), MAD(), 0.003)
    p.caixa((0.52, 0.22, 0.016), (0, 0, 0.008), MAD(), 0.004)
    return p.fim()


# ================================================================== FILTRO CÔNICO com tubo
def filtro():
    p = Peca("filtro"); z = 0.095
    N = 48; bm = bmesh.new(); A = []
    for x, r in ((-0.09, 0.082), (0.075, 0.058)):
        A.append([bm.verts.new((x, (r - (0.008 if q % 2 else 0)) * math.cos(2 * math.pi * q / (2 * N)), z + (r - (0.008 if q % 2 else 0)) * math.sin(2 * math.pi * q / (2 * N)))) for q in range(2 * N)])
    for q in range(2 * N): bm.faces.new([A[0][q], A[0][(q + 1) % (2 * N)], A[1][(q + 1) % (2 * N)], A[1][q]])
    p._novo(bm, VERM(), liso=10)
    p.torno([(0.0, -0.004), (0.080, -0.004), (0.090, 0.004), (0.090, 0.018), (0.078, 0.022)], (-0.108, 0, z), "x", BORR())
    p.torno([(0.056, 0.0), (0.066, 0.0), (0.066, 0.02), (0.045, 0.034), (0.045, 0.06), (0.0, 0.06)], (0.07, 0, z), "x", BORR())
    p.torno([(0.0461, 0), (0.049, 0), (0.049, 0.012), (0.0461, 0.012)], (0.112, 0, z), "x", POLIDO())
    p.tubo([(0.12, 0, z), (0.20, 0, z), (0.28, 0.02, z + 0.03), (0.32, 0.03, z + 0.12)], 0.037, POLIDO(), 24)
    p.caixa((0.22, 0.12, 0.014), (0, 0, 0.007), PRETO(), 0.003)
    return p.fim()


# ================================================================== INTERCOOLER (70 x 30 cm)
def intercooler():
    p = Peca("intercooler"); z = 0.18
    p.caixa((0.50, 0.050, 0.26), (0, 0, z), mat("colmeia", (0.18, 0.185, 0.19), 0.8, 0.6), 0.002)
    for k in range(12):
        p.caixa((0.50, 0.062, 0.0075), (0, 0, z - 0.125 + k * 0.0228), ALU(), 0.001)
    for s in (-1, 1):
        p.caixa((0.075, 0.066, 0.272), (s * 0.285, 0, z), ALU(), 0.022)
        p.cil(0.031, 0.10, (s * 0.35, 0, z + (0.07 if s < 0 else -0.07)), "x", ALU())
        p.torno([(0.031, 0), (0.035, 0), (0.035, 0.008), (0.031, 0.008)], (s * 0.388, 0, z + (0.07 if s < 0 else -0.07)), "x", ALU())
        p.caixa((0.03, 0.13, 0.05), (s * 0.20, 0, 0.025), ACO(), 0.004)
    return p.fim()


# ================================================================== NITRO (garrafa azul inclinada no suporte)
def nitro():
    p = Peca("nitro")
    I = (0, math.radians(-14), 0)
    M = Matrix.Translation((0, 0, 0.15)) @ rotm(I)
    def e(x, y=0, z=0): return M @ Vector((x, y, z))
    p.torno([(0.0, 0.0), (0.055, 0.004), (0.078, 0.022), (0.084, 0.05), (0.084, 0.40), (0.078, 0.44), (0.055, 0.475), (0.032, 0.49), (0.030, 0.505), (0.0, 0.505)], e(-0.27), "x", AZUL(), seg=44, rot=I)
    p.torno([(0.0845, 0.0), (0.0855, 0.002), (0.0855, 0.128), (0.0845, 0.13)], e(-0.10), "x", AMAR(), seg=44, rot=I)
    p.torno([(0.0, 0), (0.024, 0), (0.024, 0.03), (0.018, 0.036), (0.018, 0.06), (0.0, 0.06)], e(0.235), "x", LATAO(), seg=8, rot=I)
    p.torno([(0.0, 0), (0.030, 0), (0.033, 0.006), (0.030, 0.014), (0.0, 0.014)], e(0.262, 0, 0.055), "z", PRETO(), seg=14, rot=I)
    p.cil(0.008, 0.05, e(0.262, 0, 0.03), "z", LATAO(), seg=12)
    p.tubo([e(0.262, 0.018, 0), e(0.27, 0.06, 0), e(0.24, 0.10, -0.03), e(0.10, 0.115, -0.07), e(-0.05, 0.105, -0.09)], 0.008, mat("malha_aco", (0.5, 0.5, 0.52), 0.9, 0.45), 12)
    for x in (-0.15, 0.10):
        p.torno([(0.0848, 0), (0.0885, 0), (0.0885, 0.026), (0.0848, 0.026)], e(x), "x", POLIDO(), seg=44, rot=I)
        c = e(x + 0.013)
        p.caixa((0.026, 0.11, c.z - 0.07), (c.x, 0, (c.z - 0.07) / 2), ACO(), 0.003)
    p.caixa((0.42, 0.15, 0.010), (-0.02, 0, 0.005), ACO(), 0.002)
    return p.fim()


# ================================================================== MOTOR 4 cilindros no cavalete de rodinha
def motor():
    p = Peca("motor"); z0 = 0.80                         # centro do bloco
    G = mat("bloco_ferro", (0.115, 0.12, 0.13), 0.6, 0.55)
    p.caixa((0.46, 0.24, 0.26), (0, 0, z0), G, 0.012)
    for k in range(4):
        x = -0.165 + k * 0.11
        p.cil(0.030, 0.012, (x, -0.123, z0 - 0.03), "y", ALU(), chanfro=0.002)
        p.caixa((0.012, 0.012, 0.22), (x + 0.055, -0.124, z0), G, 0.003)
    p.caixa((0.44, 0.23, 0.10), (0, 0, z0 - 0.18), ACO(), 0.03)                          # cárter
    p.caixa((0.48, 0.26, 0.012), (0, 0, z0 - 0.133), ALU(), 0.002)
    p.caixa((0.48, 0.25, 0.115), (0, 0, z0 + 0.19), ALU(), 0.010)                         # cabeçote
    p.caixa((0.47, 0.23, 0.006), (0, 0, z0 + 0.1315), LATAO(), 0)
    p.caixa((0.45, 0.20, 0.070), (0, 0, z0 + 0.28), VERM_CAM(), 0.018)                    # tampa de válvulas
    for k in range(5):
        p.caixa((0.42, 0.006, 0.006), (0, -0.06 + k * 0.03, z0 + 0.317), VERM_CAM(), 0.002)
    for k in range(4):
        p.caixa((0.034, 0.050, 0.024), (-0.15 + k * 0.10, 0, z0 + 0.327), PRETO(), 0.004)
        p.tubo([(-0.15 + k * 0.10, 0.02, z0 + 0.335), (-0.15 + k * 0.10, 0.08, z0 + 0.345), (-0.10 + k * 0.08, 0.125, z0 + 0.30)], 0.005, BORR(), 8)
    p.torno([(0.0, 0), (0.024, 0), (0.024, 0.012), (0.0, 0.016)], (0.19, -0.05, z0 + 0.315), m=PRETO())
    # admissão (frente, -y): quatro dutos de alumínio e o corpo
    for k in range(4):
        x = -0.165 + k * 0.11
        p.tubo([(x, -0.12, z0 + 0.19), (x, -0.19, z0 + 0.20), (x, -0.245, z0 + 0.255), (x, -0.25, z0 + 0.32)], 0.021, ALU(), 16)
        p.cil(0.006, 0.05, (x, -0.165, z0 + 0.245), "z", LATAO(), seg=10)
    p.caixa((0.44, 0.09, 0.085), (0.0, -0.25, z0 + 0.35), ALU(), 0.026)
    p.cil(0.036, 0.06, (0.245, -0.25, z0 + 0.35), "x", ALU())
    p.torno([(0.036, 0), (0.044, 0), (0.044, 0.01), (0.034, 0.01), (0.030, -0.02), (0.0, -0.02)], (0.275, -0.25, z0 + 0.35), "x", ALU())
    p.cil(0.011, 0.42, (0, -0.165, z0 + 0.275), "x", AMAR(), seg=16)                       # flauta de bicos
    # escape (atrás, +y): coletor tubular 4 em 1
    for k in range(4):
        x = -0.165 + k * 0.11
        p.tubo([(x, 0.12, z0 + 0.18), (x, 0.18, z0 + 0.17), (x * 0.6 + 0.03, 0.235, z0 + 0.07), (0.05 + (k - 1.5) * 0.022, 0.235, z0 - 0.06)], 0.018, TITA() if k % 2 else POLIDO(), 14)
    p.torno([(0.050, 0), (0.044, -0.05), (0.030, -0.10), (0.030, -0.16), (0.0, -0.16)], (0.05, 0.235, z0 - 0.05), m=POLIDO())
    # frente do motor: polias e correia (lado +x)
    for (y, z, r) in ((0.0, z0 - 0.09, 0.062), (0.095, z0 + 0.03, 0.036), (-0.09, z0 + 0.05, 0.040)):
        p.torno([(0.0, 0.0), (r * 0.55, 0.0), (r * 0.6, 0.006), (r, 0.006), (r - 0.006, 0.013), (r, 0.020), (r, 0.024), (r * 0.6, 0.024), (r * 0.5, 0.012), (0.0, 0.014)], (0.232, y, z), "x", ALU())
        p.cil(0.012, 0.02, (0.255, y, z), "x", ACO(), seg=6)
    p.tubo([(0.247, -0.062, z0 - 0.09), (0.247, 0.0, z0 - 0.153), (0.247, 0.062, z0 - 0.088), (0.247, 0.131, z0 + 0.03), (0.247, 0.095, z0 + 0.067), (0.247, 0.0, z0 + 0.075), (0.247, -0.09, z0 + 0.091), (0.247, -0.131, z0 + 0.05), (0.247, -0.062, z0 - 0.09)], 0.006, BORR(), 8)
    p.cil(0.055, 0.12, (0.13, 0.17, z0 - 0.02), "x", ALU(), chanfro=0.006)                 # alternador
    p.cil(0.038, 0.09, (-0.12, -0.165, z0 - 0.10), "y", mat("filtro_oleo", (0.9, 0.5, 0.02), 0.1, 0.4), chanfro=0.006)
    p.caixa((0.03, 0.30, 0.34), (-0.245, 0, z0 + 0.0), ALU(), 0.01)                         # flange do câmbio
    p.torno([(0.0, 0.0), (0.135, 0.0), (0.135, 0.02), (0.0, 0.02)], (-0.262, 0, z0 - 0.03), "x", ACO(), rot=(0, 0, math.pi))
    # cavalete
    V = VERM()
    p.cil(0.040, 0.16, (-0.35, 0, z0 - 0.02), "x", V)
    p.caixa((0.02, 0.24, 0.24), (-0.285, 0, z0 - 0.02), ACO(), 0.004)
    p.caixa((0.075, 0.075, 0.80), (-0.43, 0, 0.50), V, 0.006)
    p.caixa((0.075, 0.075, 0.60), (-0.36, 0, 0.26), V, 0.006, rot=(0, math.radians(38), 0)) if False else None
    p.caixa((0.95, 0.075, 0.06), (0.02, 0, 0.12), V, 0.006)
    p.caixa((0.075, 0.70, 0.06), (-0.43, 0, 0.12), V, 0.006)
    p.caixa((0.075, 0.46, 0.06), (0.47, 0, 0.12), V, 0.006)
    p.caixa((0.52, 0.05, 0.05), (-0.27, 0, 0.29), V, 0.005, rot=(0, math.radians(45), 0))
    for x, y in ((-0.43, -0.31), (-0.43, 0.31), (0.47, -0.19), (0.47, 0.19)):
        p.cil(0.043, 0.03, (x, y, 0.046), "y", BORR(), chanfro=0.005)
        p.cil(0.018, 0.034, (x, y, 0.046), "y", ALU())
    p.caixa((0.60, 0.42, 0.02), (0.02, 0, 0.165), ACO(), 0.006)                             # bandeja de óleo
    return p.fim()


# ================================================================== NOTEBOOK do remap (a tela é um material à parte)
def notebook():
    p = Peca("notebook")
    p.caixa((0.36, 0.25, 0.016), (0, 0, 0.010), ACO(), 0.005)
    for i in range(5):
        for k in range(14):
            p.caixa((0.0185, 0.0165, 0.004), (-0.149 + k * 0.023, 0.082 - i * 0.021, 0.019), PRETO(), 0)
    p.caixa((0.10, 0.062, 0.002), (0, -0.075, 0.0185), PRETO(), 0)
    I = (math.radians(-16), 0, 0)
    M = Matrix.Translation((0, 0.125, 0.016)) @ rotm(I)
    p.caixa((0.36, 0.010, 0.235), M @ Vector((0, 0, 0.12)), ACO(), 0.004, rot=I)
    p.caixa((0.335, 0.002, 0.205), M @ Vector((0, -0.0055, 0.122)), mat("tela_remap", (0.05, 0.05, 0.06), 0, 0.3, 1.0), 0, rot=I)
    p.tubo([(0.18, 0.06, 0.012), (0.27, 0.08, 0.006), (0.34, 0.0, 0.006), (0.45, 0.05, 0.006)], 0.004, PRETO(), 8)
    p.caixa((0.075, 0.045, 0.026), (0.47, 0.055, 0.013), AMAR(), 0.004)                     # interface OBD
    return p.fim()


# ================================================================== INVERSOR (carro elétrico): caixa de alumínio com cabos laranja
def inversor():
    p = Peca("inversor"); LAR = mat("cabo_laranja", (0.95, 0.22, 0.0), 0.0, 0.45)
    p.caixa((0.40, 0.28, 0.12), (0, 0, 0.085), ALU(), 0.012)
    for k in range(11):
        p.caixa((0.006, 0.26, 0.022), (-0.15 + k * 0.03, 0, 0.155), ALU(), 0.001)
    p.caixa((0.14, 0.004, 0.05), (-0.08, -0.141, 0.085), AMAR(), 0.001)
    for k in range(3):
        x = 0.05 + k * 0.055
        p.cil(0.019, 0.03, (x, -0.15, 0.085), "y", PRETO())
        p.tubo([(x, -0.16, 0.085), (x, -0.22, 0.08), (x + 0.02, -0.25, 0.03), (x + 0.09, -0.24, 0.014)], 0.013, LAR, 12)
    for s in (-1, 1):
        p.caixa((0.05, 0.30, 0.025), (s * 0.15, 0, 0.0125), ACO(), 0.004)
    return p.fim()


# ================================================================== PRATELEIRA de aço (1,9 x 0,5 x 2,05) e BANCADA (2,0 x 0,7 x 0,92)
def prateleira():
    p = Peca("prateleira"); C = CINZA(); L, F, H = 1.9, 0.5, 2.05
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caixa((0.045, 0.045, H), (sx * (L / 2 - 0.022), sy * (F / 2 - 0.022), H / 2), C, 0.003)
    for z in (0.16, 0.72, 1.28, 1.84):
        p.caixa((L - 0.02, F - 0.02, 0.022), (0, 0, z - 0.011), C, 0.002)
        for sy in (-1, 1):
            p.caixa((L - 0.05, 0.022, 0.055), (0, sy * (F / 2 - 0.014), z - 0.033), AMAR() if sy < 0 else C, 0.003)
    for sx in (-1, 1):
        a = math.atan2(1.6, F)
        p.caixa((0.012, math.hypot(1.6, F - 0.05), 0.022), (sx * (L / 2 - 0.02), 0, 1.0), C, 0, rot=(a, 0, 0))
    return p.fim()


def bancada():
    p = Peca("bancada_tun"); L, F, H = 2.0, 0.7, 0.92
    p.caixa((L, F, 0.055), (0, 0, H - 0.0275), MAD(), 0.006)
    p.caixa((L + 0.012, F + 0.012, 0.016), (0, 0, H - 0.058), ACO(), 0.002)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caixa((0.06, 0.06, H - 0.06), (sx * (L / 2 - 0.06), sy * (F / 2 - 0.06), (H - 0.06) / 2), ACO(), 0.004)
    p.caixa((L - 0.12, F - 0.12, 0.022), (0, 0, 0.22), ACO(), 0.003)
    for k in range(3):                                      # gaveteiro embaixo, do lado direito
        z = 0.80 - k * 0.165 - 0.08
        p.caixa((0.56, 0.60, 0.155), (0.62, 0.0, z), VERM(), 0.006)
        p.caixa((0.40, 0.022, 0.020), (0.62, -0.316, z + 0.045), POLIDO(), 0.004)
    # morsa
    p.caixa((0.13, 0.16, 0.05), (-0.78, -0.18, H + 0.025), mat("azul_morsa", (0.02, 0.10, 0.30), 0.3, 0.45), 0.01)
    p.caixa((0.11, 0.07, 0.09), (-0.78, -0.14, H + 0.09), mat("azul_morsa", (0, 0, 0)), 0.01)
    p.caixa((0.11, 0.05, 0.09), (-0.78, -0.27, H + 0.09), mat("azul_morsa", (0, 0, 0)), 0.01)
    p.caixa((0.12, 0.012, 0.03), (-0.78, -0.178, H + 0.125), POLIDO(), 0.001)
    p.caixa((0.12, 0.012, 0.03), (-0.78, -0.24, H + 0.125), POLIDO(), 0.001)
    p.cil(0.012, 0.16, (-0.78, -0.36, H + 0.075), "y", POLIDO())
    p.cil(0.006, 0.20, (-0.78, -0.43, H + 0.075), "x", POLIDO())
    return p.fim()


objs = [f() for f in (turbina, escape, comando, filtro, intercooler, nitro, motor, notebook, inversor, prateleira, bancada)]
tot = 0
for o in objs:
    o.data.calc_loop_triangles()
    n = len(o.data.loop_triangles); tot += n
    lo = [min(v.co[i] for v in o.data.vertices) for i in range(3)]; hi = [max(v.co[i] for v in o.data.vertices) for i in range(3)]
    print("%-12s %6d tris  %s" % (o.name, n, " x ".join("%.2f" % (hi[i] - lo[i]) for i in range(3))))
print("total", tot)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_apply=True, export_yup=True, export_materials="EXPORT", export_animations=False)
