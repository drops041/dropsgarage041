"""(29/12) mato e moita mais leves: cada folha vinha com 30 a 350 triângulos (planta escaneada, Poly Haven) pra aparecer com
10 cm na tela. Simplifica mantendo a silhueta. Uso: python3 ferramentas/plantas_leves.py entrada.glb saida.glb"""
import sys, bpy, bmesh
RAZAO = {"capim_a": .30, "capim_b": .32, "capim_c": .5, "capim_d": .30, "capim_e": .5, "lingua_c": .12, "lingua_d": .12, "lingua_e": .12, "moita": .10}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[1])
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    a = len(o.data.polygons)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(o.data); bm.free()
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = RAZAO.get(o.name, 1.0); m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="d")
    print("PL", o.name, a, "->", len(o.data.polygons))
bpy.ops.export_scene.gltf(filepath=sys.argv[2], export_format="GLB", export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_apply=True)
