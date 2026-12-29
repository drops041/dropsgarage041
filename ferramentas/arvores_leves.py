"""(29/12) ARVORES LEVES a partir das escaneadas do Poly Haven (CC0): o tronco e reduzido e a copa (milhoes de triangulos) vira
uns 50 tufos; cada tufo sao 3 cartoes com a FOTO do galho de verdade. ~600 triangulos por arvore, sem troca de modelo de longe.
uso: python3 ferramentas/arvores_leves.py <pasta com os gltf 1k> <especie> [K tufos] [altura em metros]   (precisa do bpy)
grava modelos/cenario/plantas/arvores/<especie>.npz (malha) e folha_<especie>.png / casca_<especie>.jpg; junta tudo com 'juntar'"""
import sys, os, math, json
import numpy as np
RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")); SAI = RAIZ + "/modelos/cenario/plantas/arvores/"; TMP = "/tmp/arvores/"; os.makedirs(TMP, exist_ok=True)
T = 512


def assa(pasta, n, K, alt, flor=None, nome=None, tri_tronco=380):
    import bpy, mathutils
    nome = nome or n; rng = np.random.default_rng(4)
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f"{pasta}/{n}/{n}.gltf"); ob = next(o for o in bpy.data.objects if o.type == "MESH"); me = ob.data
    nv, nl, npo = len(me.vertices), len(me.loops), len(me.polygons)
    V = np.empty(nv * 3, np.float32); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3); W = np.array(ob.matrix_world); V = V @ W[:3, :3].T + W[:3, 3]
    LV = np.empty(nl, np.int32); me.loops.foreach_get("vertex_index", LV); UV = np.empty(nl * 2, np.float32); me.uv_layers[0].data.foreach_get("uv", UV); UV = UV.reshape(-1, 2); MI = np.empty(npo, np.int32); me.polygons.foreach_get("material_index", MI)
    F = LV.reshape(-1, 3); UV = UV.reshape(-1, 3, 2); mats = list(me.materials); nm = [m.name for m in mats]; fol = nm.index(next(q for q in nm if "leaves" in q)); C = V[F].mean(1)
    folha = MI == fol; L = C[folha]; print(n, "folhas", folha.sum(), "de", len(F))
    # tufos: k-medias nas folhas
    S = L[rng.choice(len(L), min(40000, len(L)), replace=False)]; cen = S[rng.choice(len(S), K, replace=False)]
    for _ in range(25):
        a = np.argmin(((S[:, None] - cen[None]) ** 2).sum(-1), 1); cen = np.array([S[a == k].mean(0) if (a == k).any() else cen[k] for k in range(K)])
    def perto(P): return np.concatenate([np.argmin(((P[i:i + 200000, None] - cen[None]) ** 2).sum(-1), 1) for i in range(0, len(P), 200000)])
    A = np.full(len(F), -1); A[folha] = perto(L); R = np.array([np.percentile(np.abs(C[A == k] - cen[k]).max(1), 99) if (A == k).any() else 0 for k in range(K)]); cont = np.bincount(A[folha], minlength=K)
    copa = np.average(cen, axis=0, weights=cont); base = V[:, 2].min(); H = V[:, 2].max() - base; esc = alt / H
    fino = (~folha); miolo = [i for i in range(len(nm)) if "branches" in nm[i] or "branch" in nm[i]]
    from scipy.spatial import cKDTree
    # ---- fotos dos tufos mais cheios (do galho so entra o que esta coberto de folha)
    Tn = 8; esc_t = np.argsort(-cont / np.maximum(R, 1e-3) ** 2)[:Tn * 2]; esc_t = rng.permutation(esc_t)[:Tn]
    bpy.data.objects.remove(ob); Sc = bpy.context.scene; Sc.render.engine = "CYCLES"; Sc.cycles.samples = 48; Sc.cycles.device = "CPU"; Sc.cycles.use_denoising = False; Sc.render.film_transparent = True; Sc.view_settings.view_transform = "Standard"; Sc.render.resolution_x = Sc.render.resolution_y = T
    w = bpy.data.worlds.new("w"); Sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.25
    for m in mats:
        b = next((q for q in m.node_tree.nodes if q.type == "BSDF_PRINCIPLED"), None)
        if b: b.inputs["Roughness"].default_value = 1.0; [m.node_tree.links.remove(l) for l in list(b.inputs["Roughness"].links)]; b.inputs["Specular IOR Level"].default_value = 0.0; b.inputs["Metallic"].default_value = 0.0; [m.node_tree.links.remove(l) for l in list(b.inputs["Metallic"].links)]
        if b and flor and m.name == nm[fol]:      # parte das folhas vira flor
            t = m.node_tree; g = t.nodes.new("ShaderNodeNewGeometry"); r = t.nodes.new("ShaderNodeMath"); r.operation = "GREATER_THAN"; r.inputs[1].default_value = 1 - flor[1]; t.links.new(g.outputs["Random Per Island"], r.inputs[0]); mx = t.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; l = b.inputs["Base Color"].links[0]; t.links.new(l.from_socket, mx.inputs[6]); mx.inputs[7].default_value = tuple(flor[0]) + (1,); t.links.new(r.outputs[0], mx.inputs[0]); t.links.new(mx.outputs[2], b.inputs["Base Color"])
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; co = bpy.data.objects.new("c", cam); Sc.collection.objects.link(co); Sc.camera = co; cam.clip_end = 100; tiles = []
    for i, k in enumerate(esc_t):
        s = A == k; g = np.nonzero(np.isin(MI, miolo) & (np.abs(C - cen[k]).max(1) < R[k] * .8))[0]
        if len(g): s = s.copy(); dd = cKDTree(C[s]).query(C[g], k=6)[0].max(1); s[g[dd < R[k] * .085]] = True
        f = F[s]; u, inv = np.unique(f, return_inverse=True); q = bpy.data.meshes.new("t"); q.from_pydata(V[u].tolist(), [], inv.reshape(-1, 3).tolist()); lay = q.uv_layers.new(); lay.data.foreach_set("uv", UV[s].astype(np.float32).ravel()); q.polygons.foreach_set("material_index", MI[s].astype(np.int32)); [q.materials.append(m) for m in mats]; q.update()
        o = bpy.data.objects.new("t", q); Sc.collection.objects.link(o); d = cen[k] - copa; d[2] = 0; d = d / max(np.linalg.norm(d), 1e-3); cam.ortho_scale = R[k] * 2.06; co.location = mathutils.Vector(cen[k] + d * 20); co.rotation_euler = (math.pi / 2, 0, math.atan2(d[0], -d[1])); Sc.render.filepath = TMP + f"{nome}_{i}.png"; bpy.ops.render.render(write_still=True); bpy.data.objects.remove(o); bpy.data.meshes.remove(q); tiles.append(int(k))
    # ---- tronco e galho grosso reduzidos
    tr = [i for i in range(len(nm)) if i != fol and i not in miolo] or miolo; s = np.isin(MI, tr); f = F[s]; u, inv = np.unique(f, return_inverse=True)
    if s.sum() > 1.2e6: pass
    q = bpy.data.meshes.new("tr"); q.from_pydata(V[u].tolist(), [], inv.reshape(-1, 3).tolist()); lay = q.uv_layers.new(); lay.data.foreach_set("uv", UV[s].astype(np.float32).ravel()); o = bpy.data.objects.new("tr", q); Sc.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    wd = o.modifiers.new("w", "WELD"); wd.merge_threshold = 0.002 * H; dc = o.modifiers.new("d", "DECIMATE"); dc.ratio = min(1, tri_tronco / max(1, s.sum())); dc.use_collapse_triangulate = True; dg = bpy.context.evaluated_depsgraph_get(); e = o.evaluated_get(dg).to_mesh(); e.calc_loop_triangles()
    tv = np.array([v.co[:] for v in e.vertices]); tn = np.array([v.normal[:] for v in e.vertices]); tf = np.array([t.vertices[:] for t in e.loop_triangles]); tl = np.array([t.loops[:] for t in e.loop_triangles]); tu = np.array([l.uv[:] for l in e.uv_layers[0].data]); print("tronco", s.sum(), "->", len(tf))
    tex = next(q for q in mats[tr[0]].node_tree.nodes if q.type == "TEX_IMAGE" and "diff" in q.image.name).image; np.savez(TMP + nome + ".npz", tv=tv, tn=tn, tf=tf, tu=tu[tl], cen=cen, R=R, cont=cont, copa=copa, base=base, esc=esc, tiles=np.array(tiles)); json.dump(dict(casca=bpy.path.abspath(tex.filepath) or tex.name, pasta=pasta, n=n), open(TMP + nome + ".json", "w"))


def pinheiro():
    """araucaria: tronco reto, galho que sobe na ponta e a 'grimpa' (bola de folha em agulha) desenhada aqui"""
    from PIL import Image, ImageDraw
    r = np.random.default_rng(7); ts = []
    for i in range(4):
        im = Image.new("RGBA", (T * 2, T * 2), (30, 46, 26, 0)); d = ImageDraw.Draw(im); q = []
        for _ in range(26): a = r.uniform(-1.45, 1.45); L = r.uniform(.5, .97) * T * .98; q.append((a, L))
        for a, L in sorted(q, key=lambda v: abs(v[0]), reverse=True):
            x, y = T + r.uniform(-.1, .1) * T, T * 1.86; n = 46; cu = r.uniform(-.25, .25) - a * .55; p = [(x, y)]; b = a
            for s in range(n): b += cu / n; x += math.sin(b) * L * 1.75 / n; y -= math.cos(b) * L * 1.75 / n * (1 if abs(a) < 1 else .8); p.append((x, y))
            d.line(p, fill=(70, 54, 36, 255), width=7)
            for s in range(4, n + 1):
                x, y = p[s]
                for _ in range(9):
                    e = b + r.uniform(-1.5, 1.5); l = r.uniform(26, 52) * (1.15 - .35 * s / n); g = r.uniform(.55, 1.15) * (.62 + .5 * s / n); c = tuple(int(min(255, v * g)) for v in (58, 88, 44)) + (255,); d.polygon([(x - 3.2 * math.cos(e), y - 3.2 * math.sin(e)), (x + math.sin(e) * l, y - math.cos(e) * l), (x + 3.2 * math.cos(e), y + 3.2 * math.sin(e))], fill=c)
        im.resize((T, T), Image.LANCZOS).save(TMP + f"araucaria_{i}.png")


# =============================================================== junta tudo num glb com 1 atlas de folha por especie
def malha(nome, rng, cartoes=3):
    z = np.load(TMP + nome + ".npz"); e = float(z["esc"]); b = float(z["base"]); P0 = lambda p: np.stack([p[..., 0] * e, (p[..., 2] - b) * e, -p[..., 1] * e], -1); N0 = lambda p: np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1)
    tv, tn = P0(z["tv"]), N0(z["tn"]); f = z["tf"]; tr = (tv[f].reshape(-1, 3), tn[f].reshape(-1, 3), z["tu"].reshape(-1, 2) * [1, -1] + [0, 1]); base = np.median(tr[0][tr[0][:, 1] < .25], 0) if (tr[0][:, 1] < .25).any() else np.zeros(3); tr[0][:, [0, 2]] -= base[[0, 2]]
    cen, R, cont, tiles = P0(z["cen"]) - [base[0], 0, base[2]], z["R"] * e, z["cont"], z["tiles"]; ok = cont > np.median(cont) * .22; cen, R, idx = cen[ok], R[ok], np.nonzero(ok)[0]
    return tr, cen, R, [int(np.nonzero(tiles == k)[0][0]) if (tiles == k).any() else int(rng.integers(8)) for k in idx]


def cartao(c, u, v, h, w, n0, n1, copa, ry, cor, til, nt, vira, out):
    """um quadrado de folha; a normal aponta pra fora da copa (a luz fica redonda, sem folha preta)"""
    p = [c - u * w - v * h, c + u * w - v * h, c + u * w + v * h, c - u * w + v * h]; a, b = (til % nt[0]) / nt[0], (til // nt[0]) / nt[1]; da, db = 1 / nt[0], 1 / nt[1]; e = .004; t = [(a + e, b + db - e), (a + da - e, b + db - e), (a + da - e, b + e), (a + e, b + e)]
    if vira: t = [t[1], t[0], t[3], t[2]]
    for i in (0, 1, 2, 0, 2, 3):
        q = p[i]; n = (q - copa) / ry; n = n / max(np.linalg.norm(n), 1e-3) + np.array([0, .35, 0]); n /= np.linalg.norm(n); fora = min(1.0, np.linalg.norm((q - copa) / ry)); s = cor * (.5 + .5 * fora ** 1.5) * (.82 + .18 * min(1, max(0, (q[1] - (copa[1] - ry[1])) / (2 * ry[1]))))
        out[0].append(q); out[1].append(n); out[2].append(t[i]); out[3].append((0, 0)); out[4].append((s, s, s, min(1.0, .15 + .85 * max(0, np.dot(q - c, v) / max(h, .01) * .5 + .5) * fora)))


def juntar():
    sys.path.insert(0, RAIZ + "/mapa_cic/gerador"); from pecas_reais import grava; from PIL import Image
    nos = []; rng = np.random.default_rng(12)
    esp = {"ficus": ("island_tree_02", 1.0, 1.0), "sibipiruna": ("tree_small_02", 1.0, 1.0), "extremosa": ("extremosa", 1.0, 1.0)}
    for no, (src, g, _) in esp.items():
        tr, cen, R, til = malha(src, rng); out = tuple([] for _ in range(5)); copa = cen.mean(0) - [0, .12 * np.ptp(cen[:, 1]), 0]; ry = np.maximum(np.abs(cen - copa).max(0) + R.mean() * .7, .4)
        for c, r, t in zip(cen, R, til):
            d = (c - copa) * [1, 0, 1]; d = d / max(np.linalg.norm(d), 1e-3) if np.linalg.norm(d) > 1e-3 else np.array([1.0, 0, 0]); up = np.array([0, 1.0, 0]); lado = np.cross(up, d); r = r * 1.06; a0 = rng.uniform(-.35, .35); k = rng.uniform(.9, 1.1)
            u1 = lado * math.cos(a0) + d * math.sin(a0); u2 = np.cross(up, u1); cartao(c, u1, up, r, r, 0, 0, copa, ry, k, t, (4, 2), False, out); cartao(c, u2, up, r, r, 0, 0, copa, ry, k * .97, int(rng.integers(8)), (4, 2), rng.random() < .5, out)
            o = d * .85 + up * -.35; o /= np.linalg.norm(o); cartao(c + up * r * .12, lado, o, r * .92, r * .92, 0, 0, copa, ry, k * 1.02, int(rng.integers(8)), (4, 2), rng.random() < .5, out)
        n = len(tr[0]); h = tr[0][:, 1]; tc = [(1, 1, 1, 0)] * n; nos.append((no, {"casca_" + no: (list(tr[0]), list(tr[1]), list(tr[2]), [(0, 0)] * n, tc), "folha_" + no: out}))
        A = Image.new("RGBA", (T * 4, T * 2))
        for i in range(8): A.paste(Image.open(TMP + f"{src}_{i}.png").convert("RGBA"), (i % 4 * T, i // 4 * T))
        atlas(A, no); j = json.load(open(TMP + src + ".json")); q = f"{j['pasta']}/{j['n']}/textures/" + os.path.basename(j["casca"]); q = q if os.path.exists(q) else next(f"{j['pasta']}/{j['n']}/textures/{x}" for x in os.listdir(f"{j['pasta']}/{j['n']}/textures") if x.endswith("diff_1k.jpg") and "lea" not in x and "branch" not in x); Image.open(q).convert("RGB").resize((512, 512), 1).save(SAI + f"casca_{no}.jpg", quality=88)
        print(no, "tronco", n // 3, "copa", len(out[0]) // 3, "altura %.1f" % max(p[1] for p in out[0]), "largura %.1f" % (2 * ry[0]))
    # ---- araucaria
    out = tuple([] for _ in range(5)); tr = tuple([] for _ in range(5)); H = 15.0
    def tubo(a, b, r0, r1, m, vv):
        a, b = np.array(a, float), np.array(b, float); t = b - a; L = np.linalg.norm(t); t /= L; u = np.cross(t, (0, 1, 0) if abs(t[1]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(t, u)
        for k in range(m):
            x, y = 2 * math.pi * k / m, 2 * math.pi * (k + 1) / m; n0, n1 = u * math.cos(x) + w * math.sin(x), u * math.cos(y) + w * math.sin(y); p = [a + n0 * r0, a + n1 * r0, b + n1 * r1, b + n0 * r1]; uv = [(k / m * 2, vv), ((k + 1) / m * 2, vv), ((k + 1) / m * 2, vv - L / 1.2), (k / m * 2, vv - L / 1.2)]; nn = [n0, n1, n1, n0]
            for i in (0, 1, 2, 0, 2, 3): tr[0].append(p[i]); tr[1].append(nn[i]); tr[2].append(uv[i]); tr[3].append((0, 0)); tr[4].append((1, 1, 1, 0))
    y = 0; ys = np.linspace(0, H * .97, 6)
    for a, b in zip(ys[:-1], ys[1:]): tubo((0, a, 0), (0, b, 0), .30 * (1 - a / H * .62), .30 * (1 - b / H * .62), 7, a)
    copa = np.array([0, H * .90, 0]); ry = np.array([4.6, 2.6, 4.6]); up = np.array([0, 1.0, 0])
    for j, (yy, L, q) in enumerate(((.74, 3.9, 8), (.82, 3.5, 8), (.89, 2.7, 7), (.95, 1.6, 6))):
        for i in range(q):
            a = 2 * math.pi * (i + j * .37) / q + rng.uniform(-.15, .15); d = np.array([math.cos(a), 0, math.sin(a)]); l = L * rng.uniform(.85, 1.1); p0 = up * H * yy; p1 = p0 + d * l * .62 - up * .12 * l; p2 = p0 + d * l + up * .16 * l; tubo(p0, p1, .07, .05, 4, 0); tubo(p1, p2, .05, .035, 4, 0); lado = np.cross(up, d)
            for c, r in ((p2 + up * .35, .95), (p1 + (p2 - p1) * .35 + up * .3, .72)):
                b = rng.uniform(0, 3.14)
                for m in range(2): u = d * math.cos(b + m * 1.57) + lado * math.sin(b + m * 1.57); cartao(c, u, up, r, r * 1.05, 0, 0, copa, ry, rng.uniform(.85, 1.1), int(rng.integers(4)), (2, 2), rng.random() < .5, out)
                cartao(c + up * .1, lado, d, r * .8, r * .8, 0, 0, copa, ry, 1, int(rng.integers(4)), (2, 2), False, out)
    for m in range(3): cartao(up * H, np.array([math.cos(m * 1.05), 0, math.sin(m * 1.05)]), up, 1.0, 1.1, 0, 0, copa, ry, 1.05, m, (2, 2), False, out)
    nos.append(("araucaria", {"casca_araucaria": tr, "folha_araucaria": out})); A = Image.new("RGBA", (T * 2, T * 2))
    for i in range(4): A.paste(Image.open(TMP + f"araucaria_{i}.png"), (i % 2 * T, i // 2 * T))
    atlas(A, "araucaria"); Image.open(SAI + "casca_ficus.jpg").save(SAI + "casca_araucaria.jpg", quality=88); print("araucaria tronco", len(tr[0]) // 3, "copa", len(out[0]) // 3)
    grava(SAI + "arvores.glb", nos)


def atlas(A, no):
    """cor de folha tambem no transparente (senao aparece borda escura de longe)"""
    from PIL import Image
    from scipy import ndimage
    a = np.asarray(A).astype(float); al = a[..., 3] / 255; ref = a[..., :3][al > .6].mean(0); m = al > .5; i = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True); c = a[..., :3][i[0], i[1]]; d = ndimage.distance_transform_edt(~m); k = np.clip(d / 24, 0, 1)[..., None]; c = c * (1 - k) + ref * k; print(no, "cor media", ref.round())
    Image.fromarray(np.concatenate([c, np.clip((al[..., None] - .12) * 1.3, 0, 1) * 255], 2).clip(0, 255).astype("uint8")).save(SAI + f"folha_{no}.png")


if __name__ == "__main__" and sys.argv[1] == "juntar":
    pinheiro(); juntar()
elif __name__ == "__main__":
    a = sys.argv; flor = json.loads(a[5]) if len(a) > 5 else None
    assa(a[1], a[2], int(a[3]), float(a[4]), flor, a[6] if len(a) > 6 else None)
