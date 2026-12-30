"""(30/12) SUSPENSÃO: peças que ficam atrás da roda, com nós separados pro jogo mexer (scripts/suspensao_carro.gd).
  ar.glb      BASE (amortecedor), BOLSA (só a borracha), TOPO (chapa e parafusos)      Raceland Air Ride, Alborz Darian (Sketchfab Standard)
  mola.glb    BASE, MOLA, TOPO                                                         MacPherson, VR DESIGNER (CC BY 4.0)
  freio.glb   DISCO (gira com a roda) e PINCA                                          Brake Disk and Caliper, Vladi (CC BY 4.0)
  braco.glb   BRACO (bandeja, da ponta do pivô pra dentro do carro)                    Wishbone, VR DESIGNER (CC BY 4.0)
Medidas em metros, y pra cima, y = 0 no centro da roda; no freio o +x aponta pra fora do carro.
uso: python3 ferramentas/suspensao_ar.py pasta_dos_glb        (com o módulo bpy)"""
import os
import sys

import bpy
from mathutils import Matrix, Vector

PASTA = sys.argv[-1]
SAI = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "modelos", "carros", "suspensao"))
os.makedirs(SAI, exist_ok=True)


def abrir(nome):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(PASTA, nome + ".glb"))
    obs = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in obs:
        o.data = o.data.copy()
        mw = o.matrix_world.copy()
        o.parent = None
        o.data.transform(mw)
        if mw.determinant() < 0:
            o.data.flip_normals()
        o.matrix_world = Matrix.Identity(4)
    for o in [o for o in bpy.data.objects if o.type != "MESH"]:
        bpy.data.objects.remove(o)
    return obs


def soltas(o):
    """separa em peças soltas"""
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-6 * max(o.dimensions))
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    return [q for q in bpy.context.selected_objects]


def caixa(o):
    v = [x.co for x in o.data.vertices]
    return Vector([min(c[i] for c in v) for i in range(3)]), Vector([max(c[i] for c in v) for i in range(3)])


def mat(nome, cor, metal, asp):
    m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*cor, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = asp
    return m


def pintar(o, m):
    o.data.materials.clear()
    o.data.materials.append(m)


def aliviar(o, alvo):
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n > alvo:
        d = o.modifiers.new("d", "DECIMATE")
        d.ratio = alvo / n
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="d")


def juntar(nome, obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = nome
    bpy.ops.object.shade_smooth_by_angle(angle=0.6)
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    return o


def gravar(nome, obs, jpg=False):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
        a, b = caixa(o)
        print("  %-6s %6d triângulos  y %.3f a %.3f" % (o.name, sum(len(p.vertices) - 2 for p in o.data.polygons), a.z, b.z))
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAI, nome + ".glb"), use_selection=True, export_apply=True, export_yup=True, export_animations=False,
                              **({"export_image_format": "JPEG", "export_jpeg_quality": 88} if jpg else {}))
    print(nome, os.path.getsize(os.path.join(SAI, nome + ".glb")) // 1024, "KB")


# ------------------------------------------------------------------ bolsa de ar
obs = [q for o in abrir("raceland_air_ride_system") for q in soltas(o)]
fica = []
for o in obs:                                        # do kit, só o conjunto da frente (x < -0,06)
    a, b = caixa(o)
    if (a.x + b.x) / 2 < -0.055:
        fica.append(o)
    else:
        bpy.data.objects.remove(o)
bor = [o for o in fica if "rubber" in o.data.materials[0].name]
a = Vector([min(caixa(o)[0][i] for o in bor) for i in range(3)])
b = Vector([max(caixa(o)[1][i] for o in bor) for i in range(3)])
eixo = (a + b) / 2
y_baixo, y_cima = a.z, b.z
print("borracha y", y_baixo, y_cima)
CUBO = 0.095                                         # altura do centro da roda no amortecedor (entre os dois furos da orelha)
for o in fica:
    o.data.transform(Matrix.Translation(Vector((-eixo.x, -eixo.y, -CUBO))))
grupos = {"BASE": [], "BOLSA": [], "TOPO": []}
for o in fica:
    a, b = caixa(o)
    meio = (a.z + b.z) / 2 + CUBO
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    g = "BOLSA" if o in bor else ("TOPO" if meio > (y_baixo + y_cima) / 2 else "BASE")
    aliviar(o, {"BOLSA": 2600, "TOPO": 420, "BASE": 700}[g] if n > 300 else n)
    grupos[g].append(o)
mats = {"air_rubber": mat("borracha", (0.016, 0.0165, 0.018), 0.0, 0.62), "raceland_gold": mat("dourado", (0.75, 0.33, 0.03), 0.9, 0.3), "bc_black": mat("preto", (0.012, 0.012, 0.013), 0.5, 0.36),
        "black_satin": mat("chapa", (0.02, 0.02, 0.022), 0.6, 0.42), "aluminum": mat("aluminio", (0.65, 0.66, 0.68), 0.95, 0.28), "zinc": mat("zinco", (0.6, 0.62, 0.65), 0.95, 0.35),
        "stainless": mat("inox", (0.58, 0.56, 0.53), 0.95, 0.25)}
for o in fica:
    k = next((k for k in mats if k in o.data.materials[0].name), "zinc")
    pintar(o, mats[k])
gravar("ar", [juntar(k, v) for k, v in grupos.items()])

# ------------------------------------------------------------------ mola comum
obs = [q for o in abrir("machperson_suspension_strud") for q in soltas(o)]
a = Vector([min(caixa(o)[0][i] for o in obs) for i in range(3)])
b = Vector([max(caixa(o)[1][i] for o in obs) for i in range(3)])
E_ = 0.44 / (b.z - a.z)
for o in obs:
    o.data.transform(Matrix.Scale(E_, 4) @ Matrix.Translation(Vector((0, 0, -a.z))))
CUBO = 0.085
grupos = {"BASE": [], "MOLA": [], "TOPO": []}
for o in sorted(obs, key=lambda o: -len(o.data.polygons)):
    p, q = caixa(o)
    n = sum(len(f.vertices) - 2 for f in o.data.polygons)
    if n < 200:
        bpy.data.objects.remove(o)
        continue
    g = "BASE" if q.z < 0.21 else ("MOLA" if q.z - p.z > 0.19 and p.z < 0.18 and p.z > 0.15 else "TOPO")
    aliviar(o, {"BASE": 1100, "MOLA": 3600, "TOPO": 1200}[g])
    o.data.transform(Matrix.Translation(Vector((0, 0, -CUBO))))
    pintar(o, {"BASE": mat("preto", (0.012, 0.012, 0.013), 0.5, 0.36), "MOLA": mat("mola", (0.10, 0.105, 0.115), 0.35, 0.4), "TOPO": mat("chapa", (0.02, 0.02, 0.022), 0.6, 0.42)}[g])
    grupos[g].append(o)
gravar("mola", [juntar(k, v) for k, v in grupos.items()])

# ------------------------------------------------------------------ disco e pinça
obs = abrir("brake_disk_and_caliper")
R = max(caixa(o)[1].y for o in obs if "Disk_Mat1" in o.data.materials[0].name)
for im in bpy.data.images:
    if im.size[0] > 1024:
        im.scale(1024, 1024)
disco, pinca = [], []
for o in obs:
    a, b = caixa(o)
    (disco if abs(a.y + b.y) < 0.02 * R and abs(a.z + b.z) < 0.02 * R else pinca).append(o)
for o in obs:                                        # raio do disco = 1 (o jogo escolhe o tamanho pelo aro)
    o.data.transform(Matrix.Scale(1.0 / R, 4))
    for m in o.data.materials:
        m.name = {"BrakeDisk_Mat1": "disco_face", "BrakeDisk_Mat": "disco", "BrakeDisk_Mat2": "pinca"}.get(m.name.split(".")[0], m.name)
# a pinça vem amarela: vira cinza claro (o desenho e os parafusos ficam) e o jogo multiplica pela cor escolhida
import colorsys  # noqa: E402,F401
import numpy as np  # noqa: E402
feitas = {}
for o in pinca:
    for i, m in enumerate(o.data.materials):
        if m.name not in feitas:
            n = m.copy()
            n.name = "pinca_%d" % len(feitas)
            tex = next(l.from_node for l in n.node_tree.links if l.to_socket.name == "Base Color")
            while tex.type != "TEX_IMAGE":
                tex = next(l.from_node for l in n.node_tree.links if l.to_node == tex and l.from_node.type in ("TEX_IMAGE", "MIX", "SEPARATE_COLOR"))
            im = tex.image.copy()
            px = np.empty(im.size[0] * im.size[1] * 4, np.float32)
            im.pixels.foreach_get(px)
            px = px.reshape(-1, 4)
            mx, mn = px[:, :3].max(1), px[:, :3].min(1)
            am = (px[:, 0] > px[:, 2] * 1.35) & (mx > 0.18)
            v = px[:, 0] * 0.6 + px[:, 1] * 0.4
            med = np.median(v[am])
            px[:, :3] = np.where(am[:, None], np.clip(v / med * 0.82, 0, 1)[:, None], (mx * 0.5 + mn * 0.5)[:, None])
            im.pixels.foreach_set(px.ravel())
            im.update()
            im.pack()
            tex.image = im
            for l in list(n.node_tree.links):          # sem metal na parte pintada
                if l.to_socket.name == "Metallic":
                    n.node_tree.links.remove(l)
            n.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0.15
            print("   ", n.name, im.size[:], "amarelo %.0f%%" % (am.mean() * 100))
            feitas[m.name] = n
        o.data.materials[i] = feitas[m.name]
# miolo: cubo, tampinha de graxa e cinco prisioneiros (o modelo é vazado no meio)
import math  # noqa: E402
def cil(raio, x0, x1, ang=0.0, longe=0.0, lados=32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=lados, radius=raio, depth=x1 - x0)
    q = bpy.context.active_object
    q.data.transform(Matrix.Rotation(ang, 4, "X") @ Matrix.Translation(Vector(((x0 + x1) / 2, longe, 0))) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    return q
ferro, prata = mat("fundido", (0.05, 0.05, 0.053), 0.55, 0.5), mat("zinco", (0.6, 0.62, 0.65), 0.95, 0.35)
for q, mt in [(cil(0.30, -0.45, -0.04), ferro), (cil(0.19, -0.04, 0.05), ferro)] + [(cil(0.032, -0.10, 0.20, k * math.tau / 5 + 0.3, 0.375, 10), prata) for k in range(5)]:
    pintar(q, mt)
    disco.append(q)
gravar("freio", [juntar("DISCO", disco), juntar("PINCA", pinca)], True)

# ------------------------------------------------------------------ braço (bandeja)
o = abrir("whishbone")[0]
o = juntar("BRACO", soltas(o))
a, b = caixa(o)
E_ = 0.30 / (b.x - a.x)
o.data.transform(Matrix.Scale(E_, 4) @ Matrix.Translation(Vector((-a.x - 7.0, 0, -(a.z + b.z) / 2))))
aliviar(o, 1800)
pintar(o, mat("fundido", (0.05, 0.05, 0.053), 0.55, 0.5))
gravar("braco", [juntar("BRACO", [o])])
