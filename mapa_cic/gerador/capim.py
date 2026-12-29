"""(29/12) onde nasce capim: 1 ponto por metro no mapa inteiro. Sai do chao pintado (verde = cheio, terra = ralo), menos casa,
muro, rua, calcada e os lugares do jogo -> mapa_cic/capim.png (cinza). uso: python3 mapa_cic/gerador/capim.py"""
import os, sys, json, io, math
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rua_real as R
OX, OZ, E = -1181.610237661271, -1674.6432300000452, 2
d = json.load(open(R.RAIZ + "/mapa_cic/mapa_cic.json")); W, H = 2400 * E, 3600 * E; verde = np.zeros((H, W), np.float32); im = Image.new("L", (W, H)); dr = ImageDraw.Draw(im)
te = d["terreno"]; A = np.fromfile(R.RAIZ + "/mapa_cic/terreno.bin", np.float32).reshape(te["nz"], te["nx"])
for n, b in d["blocos"].items():
    j, bi = R.abre(open(f"{R.RAIZ}/mapa_cic/blocos/{n}.glb", "rb").read()); nd = next(q for q in j["nodes"] if q["name"].startswith("Chao")); m = j["materials"][j["meshes"][nd["mesh"]]["primitives"][0]["material"]]; I = j["images"][j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]
    if "uri" in I: T = Image.open(os.path.join(R.RAIZ, "mapa_cic/blocos", I["uri"]))
    else: v = j["bufferViews"][I["bufferView"]]; T = Image.open(io.BytesIO(bytes(bi[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])))
    s = np.asarray(T.convert("RGB").resize((300 * E, 300 * E), Image.BOX)).astype(np.float32) / 255; g = np.clip((s[..., 1] - np.maximum(s[..., 0], s[..., 2]) - .0) / .05, 0, 1); sat = s.max(-1) - s.min(-1); terra = np.clip((sat - .06) / .06, 0, 1) * (1 - g); c = g + terra * .3
    x, z = b["cx"] * 300 * E, b["cz"] * 300 * E; verde[z:z + 300 * E, x:x + 300 * E] = c
    for nd in j["nodes"]:
        if nd.get("name", "").startswith("Construcoes"):
            for p in j["meshes"][nd["mesh"]]["primitives"]:
                V = R.le(j, bi, p["attributes"]["POSITION"]); T3 = V[R.le(j, bi, p["indices"]).ravel()].reshape(-1, 3, 3); y = A[np.clip(((T3[:, 0, 2] - te["z0"]) / 2).round().astype(int), 0, te["nz"] - 1), np.clip(((T3[:, 0, 0] - te["x0"]) / 2).round().astype(int), 0, te["nx"] - 1)]
                for q in ((T3[:, :, [0, 2]] - [OX, OZ]) * E)[T3[:, :, 1].min(1) - y < 1.2]: dr.polygon([tuple(v) for v in q], fill=255, outline=255)
def ret(x0, z0, x1, z1): dr.rectangle([(x0 - OX) * E, (z0 - OZ) * E, (x1 - OX) * E, (z1 - OZ) * E], fill=255)
def local(k, x0, z0, x1, z1):
    o = d[k]; a = o["yaw"]; dr.polygon([((o["pos"][0] + math.cos(a) * x + math.sin(a) * z - OX) * E, (o["pos"][2] - math.sin(a) * x + math.cos(a) * z - OZ) * E) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))], fill=255)
for s in json.load(open(R.RAIZ + "/mapa_cic/ruas.json")): dr.line([((x - OX) * E, (z - OZ) * E) for x, z in s["pts"]], fill=255, width=int((s["largura"] + 1.0) * E), joint="curve")
local("concessionaria", -17.5, -17.5, 17.5, 9.5); local("drops_garage", -7.5, -3, 12.5, 34); local("barracao", -9.5, -32, 9.5, 3); local("posto", -30, -30, 30, 30); local("delegacia", -25, -25, 25, 25); local("hangar", -45, -45, 45, 45)
for q in json.load(open(R.RAIZ + "/mapa_cic/real.json")).values():
    for t in q.get("tapa", []): dr.polygon([((t[i] - OX) * E, (t[i + 1] - OZ) * E) for i in (0, 2, 4, 6)], fill=255)
    e = q["eixo"]; a = np.array(e[2:]); k = 0 if abs(a[0]) > abs(a[1]) else 1; ns = np.array([a[1], -a[0]])
    for c in q["calcadas"]:
        n = ns if c[2] == "S" else -ns; f = c[3] if len(c) > 3 else 5.8; p0, p1 = (np.array(e[:2]) + a * (u - e[k]) / a[k] for u in c[:2]); dr.polygon([tuple((v - [OX, OZ]) * E) for v in (p0, p1, p1 - n * f, p0 - n * f)], fill=255)
fora = ndimage.binary_dilation(np.asarray(im) > 0, iterations=1); verde[fora] = 0; r = verde.reshape(3600, E, 2400, E).mean((1, 3)); Image.fromarray((r * 255).astype("uint8")).save(R.RAIZ + "/mapa_cic/capim.png", optimize=True); print("capim em %.0f mil m2" % (r.sum() / 1000), os.path.getsize(R.RAIZ + "/mapa_cic/capim.png") // 1024, "KB")
