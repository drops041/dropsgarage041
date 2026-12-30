"""(29/12) CARRINHO DE POLIMENTO: modelo próprio, feito aqui por código (sem marca, sem licença de terceiros), no estilo da foto
que o dono mandou: 3 bandejas, gaveta, frascos, boinas, panos, pincéis e o suporte das politrizes do lado. E a POLITRIZ nova
(a mesma que vai na mão e em primeira pessoa): nós "corpo" e "boina".
uso: python3 ferramentas/carrinho_polimento.py pasta_de_saida      (com o módulo bpy e Pillow)
"""
import math
import os
import sys

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PASTA = os.path.abspath(sys.argv[-1])
kit = open(os.path.join(RAIZ, "ferramentas", "pecas_tunagem.py"), encoding="utf8").read().split("# ================================================================== TURBINA")[0]
exec(kit)                                                     # noqa: S102  (Peca, mat, cores: o mesmo kit das peças de tunagem)
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

GRAF = lambda: mat("grafite", (0.055, 0.057, 0.062), 0.45, 0.42)
FUNDO = lambda: mat("bandeja", (0.028, 0.029, 0.031), 0.35, 0.55)
PERFIL = lambda: mat("perfil_preto", (0.012, 0.012, 0.013), 0.5, 0.35)
FRASCO = lambda: mat("frasco", (0.78, 0.78, 0.77), 0.0, 0.32)
LARANJA = lambda: mat("laranja", (0.85, 0.16, 0.02), 0.0, 0.45)
ESP_LAR = lambda: mat("espuma_laranja", (0.80, 0.20, 0.03), 0.0, 0.95)
ESP_AMA = lambda: mat("espuma_amarela", (0.85, 0.52, 0.05), 0.0, 0.95)
ESP_BRA = lambda: mat("espuma_branca", (0.80, 0.79, 0.74), 0.0, 0.95)
ESP_PRE = lambda: mat("espuma_preta", (0.02, 0.02, 0.021), 0.0, 0.95)
PANO = lambda: mat("pano_cinza", (0.16, 0.165, 0.175), 0.0, 1.0)
PANO_C = lambda: mat("pano_claro", (0.34, 0.345, 0.355), 0.0, 1.0)
PNEU = lambda: mat("rodizio", (0.035, 0.035, 0.037), 0.0, 0.7)
CERDA = lambda: mat("cerda", (0.42, 0.30, 0.15), 0.0, 0.9)
FREIO = lambda: mat("freio_rodizio", (0.55, 0.02, 0.02), 0.0, 0.4)

# ---------------------------------------------------------------- rótulos (um desenho só, 4 x 2)
ROT = [("SHAMPOO", "NEUTRO", "#1f6fd1"), ("DESENGRAXA", "LIMPEZA PESADA", "#d1351f"), ("LIMPA VIDRO", "SEM MANCHA", "#1fa0c4"), ("CERA", "BRILHO MOLHADO", "#e08a00"),
       ("MASSA", "CORTE", "#b5121b"), ("REFINO", "LUSTRO", "#2f8f3a"), ("REVELADOR", "DE HOLOGRAMA", "#6b3fa0"), ("PRETINHO", "PNEU", "#222222")]


def atlas(arq):
    im = Image.new("RGB", (1024, 512), "#e9e9e6")
    d = ImageDraw.Draw(im)
    f = lambda t: ImageFont.truetype(os.path.join(RAIZ, "fontes", "Rajdhani-Bold.ttf"), t)
    for k, (a, b, cor) in enumerate(ROT):
        x, y = k % 4 * 256, k // 4 * 256
        d.rectangle((x, y + 206, x + 255, y + 255), fill=cor)
        d.rectangle((x, y, x + 255, y + 10), fill="#16171a")
        for t, tam, yy, c in (("DROPS", 74, 20, "#16171a"), ("GARAGE", 30, 86, "#16171a"), (a, 44, 128, cor), (b, 26, 172, "#333333")):
            fo = f(tam)
            while d.textlength(t, font=fo) > 232:
                tam -= 2
                fo = f(tam)
            d.text((x + 128 - d.textlength(t, font=fo) / 2, y + yy), t, font=fo, fill=c)
    im.save(arq)


def mat_rotulo():
    if "rotulos" not in MATS:
        arq = os.path.join(PASTA, "rotulos.png")
        atlas(arq)
        m = mat("rotulos", (1, 1, 1), 0.0, 0.5)
        n = m.node_tree.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(arq)
        m.node_tree.links.new(n.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    return MATS["rotulos"]


def rotulo(p, c, r, z0, z1, giro, qual, meia=math.radians(62), n=14):
    """papel em volta do frasco, virado pra 'giro' (0 = frente, -y)"""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    u0, v0 = qual % 4 / 4, 1 - (qual // 4 + 1) / 2
    L = []
    for i in range(n + 1):
        a = -math.pi / 2 + giro + meia * (2 * i / n - 1)
        L.append([bm.verts.new((c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] + z)) for z in (z0, z1)])
    for i in range(n):
        f = bm.faces.new((L[i][0], L[i + 1][0], L[i + 1][1], L[i][1]))
        f.smooth = True
        for lp, (s, t) in zip(f.loops, ((i / n, 0), ((i + 1) / n, 0), ((i + 1) / n, 1), (i / n, 1))):
            lp[uv].uv = (u0 + s / 4, v0 + t / 2)
    me = bpy.data.meshes.new("rot")
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("rot", me)
    bpy.context.collection.objects.link(o)
    me.materials.append(mat_rotulo())
    p.objs.append(o)


def letras(p, t, tam, pos, rot, m, alto=0.0008, enrola=None):
    """texto em relevo; enrola = (raio, altura do eixo): cola o texto na curva de um cilindro deitado no eixo y"""
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size, cu.extrude, cu.align_x, cu.align_y, cu.resolution_u = t, tam, alto, "CENTER", "CENTER", 3
    cu.font = bpy.data.fonts.load(os.path.join(RAIZ, "fontes", "Rajdhani-Bold.ttf"), check_existing=True)
    o = bpy.data.objects.new("t", cu)
    bpy.context.collection.objects.link(o)
    o.matrix_world = Matrix.Translation(pos) @ rotm(rot)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    me.transform(o.matrix_world)
    if enrola:
        R, z0 = enrola
        for v in me.vertices:
            a = (v.co.z - z0) / R
            q = R + 0.0002 + max(0.0, abs(v.co.x) - abs(pos[0]) + alto)
            v.co = (math.copysign(q * math.cos(a), pos[0]), v.co.y, z0 + q * math.sin(a))
    me.materials.clear(); me.materials.append(m)
    n = bpy.data.objects.new("t", me)
    bpy.context.collection.objects.link(n)
    bpy.data.objects.remove(o)
    p.objs.append(n)


# ---------------------------------------------------------------- miudezas
def frasco(p, c, r=0.033, alt=0.185, giro=0.0, qual=0, gatilho=None):
    """frasco de 500 ml; gatilho = material do borrifador (sem ele: tampa bico de pato)"""
    x, y, z = c
    p.torno([(0.0, 0.0), (r - 0.004, 0.0), (r, 0.004), (r, alt * 0.70), (r * 0.97, alt * 0.76), (r * 0.82, alt * 0.84), (r * 0.52, alt * 0.90), (r * 0.42, alt * 0.93), (r * 0.42, alt)], c, "z", FRASCO(), 28)
    rotulo(p, c, r + 0.0006, alt * 0.13, alt * 0.66, giro, qual)
    t = z + alt
    if gatilho is None:
        p.torno([(r * 0.50, -0.012), (r * 0.50, 0.012), (r * 0.44, 0.016), (r * 0.30, 0.022), (r * 0.22, 0.040), (r * 0.13, 0.043), (0.0, 0.043)], (x, y, t), "z", PRETO(), 20)
        return
    d = Matrix.Rotation(giro, 4, "Z")
    e = lambda a, b, h: Vector((x, y, t + h)) + d @ Vector((a, b, 0))
    p.torno([(r * 0.50, -0.012), (r * 0.52, 0.010), (r * 0.36, 0.014), (0.010, 0.020), (0.010, 0.032)], (x, y, t), "z", PRETO(), 20)
    p.caixa((0.022, 0.070, 0.022), e(0, -0.012, 0.043), gatilho, 0.006, (0, 0, giro))         # cabeça
    p.caixa((0.018, 0.022, 0.016), e(0, 0.028, 0.040), PRETO(), 0.005, (0, 0, giro))
    p.caixa((0.016, 0.014, 0.016), e(0, -0.052, 0.045), PRETO(), 0.003, (0, 0, giro))         # bico
    p.caixa((0.012, 0.008, 0.050), e(0, -0.030, 0.012), gatilho, 0.003, (-0.30, 0, giro))     # gatilho


def boina(p, c, m, r=0.066, h=0.024, rot=(0, 0, 0)):
    """boina de espuma com o velcro atrás"""
    p.torno([(0.0, 0.0), (r * 0.90, 0.0), (r * 0.92, 0.004), (r * 0.985, 0.006), (r, h * 0.45), (r * 0.985, h * 0.8), (r * 0.93, h * 0.97), (r * 0.35, h), (r * 0.14, h * 0.86), (0.0, h * 0.84)], c, "z", m, 36, rot)
    p.torno([(0.0, -0.0045), (r * 0.88, -0.0045), (r * 0.90, 0.001), (0.0, 0.001)], c, "z", PRETO(), 28, rot)


def panos(p, c, tam, cores, giro=0.0):
    import random
    rd = random.Random(int((c[0] + 5) * 1000))
    z = c[2]
    for m in cores:
        h = 0.013 + rd.random() * 0.004
        a = giro + (rd.random() - 0.5) * 0.10
        p.caixa((tam[0] * (0.97 + rd.random() * 0.05), tam[1] * (0.97 + rd.random() * 0.05), h - 0.0008), (c[0] + (rd.random() - 0.5) * 0.008, c[1] + (rd.random() - 0.5) * 0.008, z + h / 2), m, 0.0055, (0, 0, a))
        z += h


def bandeja(p, z, lip, larg, fundo):
    e = 0.006
    p.caixa((larg, fundo, e), (0, 0, z), FUNDO(), 0.0015)
    for s in (-1, 1):
        p.caixa((larg, e, lip), (0, s * (fundo - e) / 2, z + lip / 2), GRAF(), 0.0022)
        p.caixa((e, fundo - 2 * e, lip), (s * (larg - e) / 2, 0, z + lip / 2), GRAF(), 0.0022)


def rodizio(p, x, y, giro, freio):
    d = Matrix.Rotation(giro, 4, "Z")
    e = lambda a, b, h: Vector((x, y, h)) + d @ Vector((a, b, 0))
    q = Vector((0, 0, giro))
    p.caixa((0.062, 0.062, 0.005), (x, y, 0.142), POLIDO(), 0.001, q)
    p.cil(0.019, 0.016, (x, y, 0.132), "z", POLIDO())
    p.caixa((0.040, 0.052, 0.005), e(0, 0.010, 0.123), POLIDO(), 0.001, q)
    for s in (-1, 1):
        p.caixa((0.004, 0.034, 0.075), e(s * 0.019, 0.017, 0.088), POLIDO(), 0.0015, (math.radians(-14), 0, giro))
    c = e(0, 0.026, 0.052)
    r9 = (0, 0, giro)
    p.torno([(0.030, -0.0145), (0.046, -0.0145), (0.051, -0.010), (0.052, 0.0), (0.051, 0.010), (0.046, 0.0145), (0.030, 0.0145)], c, "x", PNEU(), 36, r9)
    p.torno([(0.0, -0.013), (0.012, -0.0135), (0.030, -0.0115), (0.033, -0.0135), (0.033, 0.0135), (0.030, 0.0115), (0.012, 0.0135), (0.0, 0.013)], c, "x", GRAF(), 28, r9)
    p.cil(0.006, 0.050, c, "x", POLIDO(), rot=r9)
    if freio:
        p.caixa((0.034, 0.040, 0.007), e(0, 0.066, 0.110), FREIO(), 0.002, (math.radians(24), 0, giro))


# ---------------------------------------------------------------- o carrinho (frente = -y, politrizes no lado -x)
def carrinho():
    p = Peca("carrinho")
    L, F = 0.80, 0.46
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (L / 2 - 0.016), sy * (F / 2 - 0.016)
            p.caixa((0.032, 0.032, 0.755), (x, y, 0.5225), PERFIL(), 0.004)
            for f in (-1, 1):                               # canal do perfil de alumínio
                p.caixa((0.0065, 0.002, 0.73), (x + f * 0.0072, y - math.copysign(0.0155, -sy), 0.5225), GRAF(), 0.0)
            for z in (0.19, 0.24, 0.515, 0.565, 0.86):
                p.cil(0.0048, 0.004, (x, y + sy * 0.0165, z), "y", POLIDO(), seg=10)
    bandeja(p, 0.905, 0.045, L + 0.03, F + 0.03)
    bandeja(p, 0.505, 0.070, L - 0.066, F - 0.004)
    bandeja(p, 0.170, 0.080, L - 0.066, F - 0.004)
    # gaveta
    p.caixa((L - 0.070, F - 0.040, 0.125), (0, 0.010, 0.832), PERFIL(), 0.002)
    p.caixa((L - 0.074, 0.016, 0.118), (0, -F / 2 + 0.004, 0.832), GRAF(), 0.004)
    p.caixa((L - 0.074, 0.030, 0.014), (0, -F / 2 - 0.012, 0.883), ALU(), 0.005)
    letras(p, "POLIMENTO", 0.050, (0.0, -F / 2 - 0.0042, 0.826), (math.pi / 2, 0, 0), AMAR())
    # puxador do lado direito
    p.tubo([(L / 2 + 0.010, -0.150, 0.845), (L / 2 + 0.052, -0.146, 0.852), (L / 2 + 0.062, -0.115, 0.855), (L / 2 + 0.062, 0.115, 0.855), (L / 2 + 0.052, 0.146, 0.852), (L / 2 + 0.010, 0.150, 0.845)], 0.0095, POLIDO(), 14)
    for sx, sy, g, fr in ((-1, -1, 0.5, True), (1, -1, -0.35, True), (-1, 1, 0.2, False), (1, 1, 0.9, False)):
        rodizio(p, sx * (L / 2 - 0.045), sy * (F / 2 - 0.045), g, fr)
    # caixa do lado esquerdo com os suportes das politrizes
    X = -L / 2 - 0.022
    p.caixa((0.040, F - 0.030, 0.300), (X, 0, 0.735), GRAF(), 0.006)
    for z in (0.605, 0.865):
        for y in (-0.19, 0.19):
            p.cil(0.0055, 0.004, (X - 0.021, y, z), "x", POLIDO(), seg=10)
    for y, z in POLIT:                                        # garfo de borracha: a politriz encaixa pelo cabeçote
        p.caixa((0.012, 0.105, 0.060), (X - 0.024, y, z - 0.050), PRETO(), 0.004)
        for s in (-1, 1):
            p.caixa((0.075, 0.012, 0.024), (X - 0.060, y + s * 0.0475, z - 0.050), PRETO(), 0.005)
            p.caixa((0.012, 0.012, 0.036), (X - 0.094, y + s * 0.0475, z - 0.042), LARANJA(), 0.004)
    # ---- em cima
    T = 0.9085
    for k, (x, y, g) in enumerate(((-0.335, 0.03, 0.35), (-0.255, 0.075, 0.25))):
        frasco(p, (x, y, T), giro=g, qual=(4, 5)[k])
    for k, (x, y, g) in enumerate(((-0.170, 0.095, 0.15), (-0.085, 0.130, 0.05))):
        frasco(p, (x, y, T), giro=g, qual=(6, 2)[k], gatilho=LARANJA())
    p.caixa((0.135, 0.085, 0.034), (-0.165, -0.105, T + 0.017), ESP_AMA(), 0.012, (0, 0, 0.16))
    for k, m in enumerate((ESP_BRA, ESP_LAR, ESP_PRE, ESP_PRE)):
        boina(p, (0.020 + (k % 2) * 0.006, 0.010 - k * 0.003, T + 0.005 + k * 0.0265), m())
    boina(p, (0.012, -0.135, T + 0.005), ESP_LAR(), 0.054, 0.020)
    p.torno([(0.0, 0.0), (0.036, 0.0), (0.038, 0.003), (0.038, 0.095), (0.0365, 0.096), (0.0355, 0.095), (0.0355, 0.006), (0.0, 0.006)], (0.150, 0.015, T), "z", ALU(), 32)
    for (dx, dy, tx, ty, h) in ((-0.012, 0.0, -0.16, 0.05, 0.0), (0.012, 0.008, 0.20, -0.06, 0.012)):
        r = (tx, ty, 0.0)
        b = Vector((0.150 + dx, 0.015 + dy, T + 0.02 + h))
        ax = rotm(r) @ Vector((0, 0, 1))
        p.cil(0.0075, 0.115, b + ax * 0.055, "z", MAD() if h == 0 else PRETO(), seg=16, chanfro=0.002, rot=r)
        p.cil(0.0125, 0.026, b + ax * 0.122, "z", ALU(), seg=20, rot=r)
        p.cil(0.0115, 0.040, b + ax * 0.153, "z", CERDA() if h == 0 else ESP_PRE(), r2=0.0150, seg=20, rot=r)
    panos(p, (0.300, 0.085, T), (0.175, 0.215), (PANO_C(), PANO(), PANO_C(), PANO_C(), PANO()), 0.03)
    for k in range(3):
        boina(p, (0.265 + k * 0.004, -0.120, T + 0.005 + k * 0.0205), ESP_PRE(), 0.048, 0.018)
    # ---- no meio
    M = 0.5085
    for k, (x, y, g, q) in enumerate(((-0.300, -0.035, 0.30, 0), (-0.215, -0.075, 0.15, 1), (-0.135, -0.040, 0.05, 2), (-0.050, -0.080, -0.10, 3), (-0.255, 0.085, 0.2, 7), (-0.090, 0.075, 0.0, 0))):
        frasco(p, (x, y, M), giro=g, qual=q, gatilho=PRETO() if k % 4 != 3 else LARANJA())
    panos(p, (0.185, -0.010, M), (0.285, 0.230), (PANO(), LARANJA_P(), PANO(), LARANJA_P(), PANO(), PANO(), PANO(), PANO_C()), -0.04)
    # ---- embaixo: caixa preta com boinas em pé, dois frascos e a esponja
    B = 0.1735
    cx, cw, cf, ch = -0.165, 0.370, 0.330, 0.155
    p.caixa((cw, cf, 0.006), (cx, -0.020, B + 0.004), PRETO(), 0.002)
    for s in (-1, 1):
        p.caixa((cw, 0.006, ch), (cx, -0.020 + s * (cf - 0.006) / 2, B + ch / 2), PRETO(), 0.002)
        p.caixa((0.006, cf - 0.012, ch), (cx + s * (cw - 0.006) / 2, -0.020, B + ch / 2), PRETO(), 0.002)
    for k, m in enumerate((ESP_AMA, ESP_LAR, ESP_BRA, ESP_PRE, ESP_AMA, ESP_LAR, ESP_BRA)):
        boina(p, (cx - 0.140 + k * 0.040, -0.030 + (k % 2) * 0.030, B + 0.105 + (k % 3) * 0.008), m(), 0.075, 0.024, (0.0, math.radians(72 - (k % 2) * 8), 0.05 * (k % 3 - 1)))
    frasco(p, (0.075, 0.110, B), 0.040, 0.235, 0.1, 4)
    frasco(p, (0.165, 0.125, B), 0.040, 0.235, -0.1, 5)
    p.caixa((0.215, 0.120, 0.070), (0.190, -0.075, B + 0.036), ESP_LAR(), 0.018, (0, 0, 0.10))
    return p.fim()


LARANJA_P = lambda: mat("pano_laranja", (0.62, 0.15, 0.04), 0.0, 1.0)
POLIT = ((-0.105, 0.835), (0.115, 0.905))                     # (y, z) do eixo de cada politriz pendurada


# ---------------------------------------------------------------- politriz: boina pra +z, motor pra +y, punho lateral em -x
def politriz():
    c = Peca("corpo")
    am = AMAR()
    # cabeçote da redução
    c.torno([(0.0, -0.034), (0.020, -0.034), (0.031, -0.030), (0.0375, -0.018), (0.0385, 0.030), (0.0385, 0.052), (0.034, 0.060), (0.024, 0.066), (0.021, 0.078), (0.0, 0.078)], (0, 0, 0), "z", ALU(), 40)
    c.torno([(0.0390, -0.012), (0.0415, -0.008), (0.0415, 0.026), (0.0390, 0.030)], (0, 0, 0), "z", PRETO(), 40)
    c.cil(0.0085, 0.030, (0, 0, 0.090), "z", POLIDO(), seg=20)
    c.parafusos((0, 0, -0.0335), 0.0225, 4, "z", POLIDO(), 0.0036, 0.004, math.pi / 4)
    # corpo: colar, carcaça do motor, empunhadura de borracha, traseira com grade
    c.torno([(0.024, 0.020), (0.0335, 0.036), (0.0365, 0.044), (0.0375, 0.060), (0.0375, 0.128), (0.0355, 0.140), (0.0300, 0.152)], (0, 0, 0.022), "y", am, 40)
    c.torno([(0.0296, 0.146), (0.0302, 0.154), (0.0290, 0.180), (0.0282, 0.225), (0.0292, 0.262), (0.0318, 0.280)], (0, 0, 0.022), "y", PRETO(), 36)
    for k in range(9):                                         # frisos da borracha
        c.torno([(0.0282, 0.0), (0.0306, 0.0022), (0.0306, 0.0050), (0.0282, 0.0072)], (0, 0.168 + k * 0.0115, 0.022), "y", BORR(), 30)
    c.torno([(0.0310, 0.276), (0.0352, 0.284), (0.0358, 0.300), (0.0358, 0.335), (0.0335, 0.350), (0.0240, 0.358), (0.0, 0.359)], (0, 0, 0.022), "y", am, 40)
    for s in (-1, 1):
        for k in range(5):                                     # respiros
            c.caixa((0.003, 0.0042, 0.026), (s * 0.0351, 0.300 + k * 0.0078, 0.022), PRETO(), 0.0008)
            c.caixa((0.0035, 0.0045, 0.018), (s * 0.0368, 0.070 + k * 0.0085, 0.012), PRETO(), 0.0008)
        letras(c, "DROPS", 0.028, (s * 0.0378, 0.094, 0.034), (math.pi / 2, 0, math.pi / 2 * s), PRETO(), 0.0004, (0.0375, 0.022))
    c.caixa((0.013, 0.072, 0.012), (0, 0.205, -0.0135), PRETO(), 0.004, (0.05, 0, 0))           # gatilho
    c.cil(0.0085, 0.006, (0, 0.330, -0.0145), "z", LARANJA(), seg=20)                           # regulagem de giro
    # alça em D presa nos dois lados do cabeçote
    c.tubo([(-0.041, 0.0, 0.010), (-0.066, -0.006, 0.004), (-0.074, -0.030, -0.018), (-0.060, -0.066, -0.044), (0.0, -0.080, -0.054), (0.060, -0.066, -0.044), (0.074, -0.030, -0.018), (0.066, -0.006, 0.004), (0.041, 0.0, 0.010)], 0.0105, BORR(), 16)
    for s in (-1, 1):
        c.cil(0.0135, 0.014, (s * 0.044, 0.0, 0.010), "x", PRETO(), seg=20, chanfro=0.002)
        c.cil(0.0070, 0.006, (s * 0.053, 0.0, 0.010), "x", POLIDO(), seg=6)
    c.torno([(0.0100, 0.0), (0.0085, 0.014), (0.0062, 0.040)], (0, 0.357, 0.022), "y", BORR(), 18)   # saída do cabo
    c.cil(0.0044, 0.100, (0, 0.445, 0.022), "y", PRETO(), seg=12)
    corpo = c.fim()
    b = Peca("boina")                                          # (0, 0, 0.125) no espaço da politriz
    b.torno([(0.0, -0.030), (0.040, -0.030), (0.080, -0.024), (0.084, -0.016), (0.084, -0.012), (0.0, -0.012)], (0, 0, 0), "z", PRETO(), 44)
    b.torno([(0.0, -0.0125), (0.088, -0.0125), (0.0945, -0.008), (0.0960, 0.0), (0.0950, 0.008), (0.0900, 0.0145), (0.0840, 0.0165), (0.030, 0.0165), (0.012, 0.0135), (0.0, 0.0130)], (0, 0, 0), "z", ESP_BRA(), 56)
    for k in range(12):                                        # gomos: dá pra ver girando
        a = k * math.pi / 6
        b.caixa((0.040, 0.0022, 0.0012), (0.058 * math.cos(a), 0.058 * math.sin(a), 0.0168), mat("gomo", (0.55, 0.53, 0.46), 0.0, 1.0), 0.0, (0, 0, a))
    bo = b.fim()
    bo.location = (0, 0, 0.125)
    return corpo, bo


def salvar(objs, nome):
    tot = 0
    for o in bpy.data.objects:
        o.select_set(o in objs)
    for o in objs:
        o.data.calc_loop_triangles()
        tot += len(o.data.loop_triangles)
    bpy.ops.export_scene.gltf(filepath=os.path.join(PASTA, nome), export_format="GLB", export_apply=True, export_yup=True, use_selection=True, export_materials="EXPORT", export_animations=False)
    print("%s: %d triângulos, %d materiais, %.0f KB" % (nome, tot, len({m.name for o in objs for m in o.data.materials}), os.path.getsize(os.path.join(PASTA, nome)) / 1024))


salvar([carrinho()], "carrinho.glb")
salvar(list(politriz()), "politriz.glb")
os.remove(os.path.join(PASTA, "rotulos.png"))
