"""(29/12) onde fica cada arvore do mapa: parte das posicoes antigas, tira as que estavam enfiadas em casa/muro/rua, escolhe a
especie pelo espaco que tem e o tamanho que cabe (copa nao entra na parede) -> mapa_cic/arvores.json
uso: python3 mapa_cic/gerador/arvores.py   (depois do rua_real.py)"""
import os, sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.cluster.hierarchy import fcluster, linkage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rua_real as R
OX, OZ, E = -1181.610237661271, -1674.6432300000452, 2          # 2 pontos por metro
ESP = ["ficus", "sibipiruna", "extremosa", "araucaria"]; COPA = [2.5, 2.4, 1.7, .6]          # raio da copa na altura das casas (escala 1)


def main():
    d = json.load(open(R.RAIZ + "/mapa_cic/mapa_cic.json")); W, H = int(2400 * E), int(3600 * E); tudo, alto = Image.new("L", (W, H)), Image.new("L", (W, H)); dt, da = ImageDraw.Draw(tudo), ImageDraw.Draw(alto); pin = {}; te = d["terreno"]; A = np.fromfile(R.RAIZ + "/mapa_cic/terreno.bin", np.float32).reshape(te["nz"], te["nx"])
    for n in d["blocos"]:
        j, b = R.abre(open(f"{R.RAIZ}/mapa_cic/blocos/{n}.glb", "rb").read()); pin[n] = []
        for nd in j["nodes"]:
            nome = nd.get("name", "")
            if nome == "Arvores" or nome.startswith("Construcoes"):
                for p in j["meshes"][nd["mesh"]]["primitives"]:
                    V = R.le(j, b, p["attributes"]["POSITION"])
                    if nome == "Arvores":
                        if j["materials"][p["material"]]["name"] == "cor" and len(V) > 3:
                            l = fcluster(linkage(V[:, [0, 2]], "single"), 1.0, "distance")
                            for k in set(l): q = V[l == k]; pin[n].append((float(q[:, 0].mean()), float(q[:, 1].min()), float(q[:, 2].mean()), float(np.ptp(q[:, 1]))))
                        continue
                    T = V[R.le(j, b, p["indices"]).ravel()].reshape(-1, 3, 3); xz = (T[:, :, [0, 2]] - [OX, OZ]) * E; top = T[:, :, 1].max(1)
                    g = A[np.clip(((T[:, 0, 2] - te["z0"]) / te["res"]).round().astype(int), 0, te["nz"] - 1), np.clip(((T[:, 0, 0] - te["x0"]) / te["res"]).round().astype(int), 0, te["nx"] - 1)]; h = top - g
                    for q, hh in zip(xz, h):
                        if hh < .25: continue
                        q = [tuple(v) for v in q]; dt.polygon(q, fill=255, outline=255)
                        if hh > 2.6: da.polygon(q, fill=255, outline=255)
    # predios das ruas refeitas
    real = json.load(open(R.RAIZ + "/mapa_cic/real.json"))
    for q in real.values():
        for t in q.get("tapa", []): p = [((t[i] - OX) * E, (t[i + 1] - OZ) * E) for i in (0, 2, 4, 6)]; dt.polygon(p, fill=255, outline=255); da.polygon(p, fill=255, outline=255)
    rua = Image.new("L", (W, H)); dr = ImageDraw.Draw(rua)
    for s in json.load(open(R.RAIZ + "/mapa_cic/ruas.json")):
        p = [((x - OX) * E, (z - OZ) * E) for x, z in s["pts"]]; w = float(s["largura"]) * E; dr.line(p, fill=255, width=int(round(w)), joint="curve"); [dr.ellipse([x - w / 2, z - w / 2, x + w / 2, z + w / 2], fill=255) for x, z in p]
    D = [ndimage.distance_transform_edt(np.asarray(i) == 0) / E for i in (tudo, alto, rua)]
    ve = lambda k, x, z: float(D[k][min(H - 1, max(0, int((z - OZ) * E))), min(W - 1, max(0, int((x - OX) * E)))])
    zonas = [t for q in real.values() for t in q.get("tira", [])]; out, r, fica, ant = {}, random.Random(8), [], 0; cont = [0] * 4
    ce = d["concessionaria"]; dro = d["drops_garage"]["pos"]
    for n, bl in d["blocos"].items():
        L = []
        for (x, y, z, s) in [(a[0], a[1], a[2], None) for a in bl["arvores"]] + pin[n]:
            ant += 1; e0, e1, e2 = ve(0, x, z), ve(1, x, z), ve(2, x, z)
            if any(t[0] < x < t[2] and t[1] < z < t[3] for t in zonas) or e0 < .5 or e2 < .55 or math.hypot(x - ce["pos"][0], z - ce["pos"][2]) < 22 or (abs(x - dro[0]) < 14 and -6 < z - dro[2] < 36): continue
            if s: t, e = 3, max(.72, min(1.15, s / 15.0)); ok = e1 > 1.2
            else:
                if e2 < 3.4: t = 2 if r.random() < .34 else 0; e = r.uniform(.72, 1.0)
                else: t = r.choices([0, 1, 2], [40, 48, 12])[0]; e = r.uniform(.8, 1.2)
                if t == 1 and e1 < 2.4: t = r.choice([0, 2])
                e = min(e, (e1 + .25) / COPA[t]); ok = e >= .55
            if not ok or any(abs(q[0] - x) + abs(q[1] - z) < 6 and math.hypot(q[0] - x, q[1] - z) < 1.1 * (q[2] + COPA[t] * e) for q in fica[-400:]): continue
            fica.append((x, z, COPA[t] * e)); cont[t] += 1; L.append([round(x, 2), round(y - .05, 2), round(z, 2), round(e, 2), round(r.uniform(0, 6.28), 2), t])
        out[n] = L
    json.dump(dict(especies=ESP, blocos=out), open(R.RAIZ + "/mapa_cic/arvores.json", "w"), separators=(",", ":")); print("antes", ant, "agora", len(fica), dict(zip(ESP, cont)))


main()
