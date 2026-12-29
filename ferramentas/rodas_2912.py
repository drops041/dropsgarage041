#!/usr/bin/env python3
"""RODAS BAIXADAS (29/12) — põe no formato do jogo as rodas grátis do Sketchfab (CC BY 4.0, créditos no LICENCAS.txt).
Acha o eixo da roda sozinho (mesmo com o modelo torto), centra, vira a face pra +X, tira pneu, freio e logotipo de marca.
uso: rodas_2912.py pasta_dos_glb [ids]"""
import json
import os
import re
import struct
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import roda_gota as RG  # noqa: E402
from carros_novos_2912 import componentes  # noqa: E402
from glb_io import GLB  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
# id: (arquivo, regex que fica fora, {regex do material/nó: classe}, inverte a face?)
RODAS = {
    "tranca16": ("bbs_rs16_tuner_car_wheel", r"Material\.001|Tire|D2Logo|Textures", {}, False),
    "samurai": ("mugen_m7_tuner_car_wheel", r"Stand|Tire", {"Nuts": "BOLT"}, False),
    "trancalm": ("bbs_lm", r"Material\.007|Object_11|Object_9", {}, False),
    "concava": ("borbet_a_car_rim", r"Mid Cap\.001", {"Screw": "BOLT"}, False),
    "rei": ("oz_king_rims", r"Cylinder\.001", {r"Circle_Material\.001": "RIM"}, False),
    "vulcao": ("rim_te37", r"Brake|Tire|Tyre|Volk\.001|sasasa|Caliper", {"Rim Nut": "BOLT", "Rim Cap": "BOLT"}, True),
    # (o letreiro da fábrica no miolo sai e entra a tampa da Drops)
    "pingo": ("roda_vw_pingo_d_agua", r"Object_6|Object_3", {}, False),
    "turbina": ("ronal_turbo_rims", r"Text|Circle\.002_Material_0|Material\.003", {}, False),
    "campo": ("ssr_longchamp_xr4", r"yellow", {"lugs": "BOLT", "bolts": "BOLT", "chrome": "LIP", "xr4_black": "RIM", "spokes": "RIM"}, True),
    "mestre": ("work_meister_s1_3p_wheel", r"$^", {}, False),
}


# peças soltas que saem: (raio máximo da peça, x mínimo, x máximo) — disco de freio e letreiro
TIRA = {"mestre": [(0.57, 0.05, 0.24)], "pingo": [(0.42, 0.3, 0.6)]}
# tampa do miolo: (raio, x da borda, quanto abaula, tamanho do emblema)
TAMPA = {"pingo": (0.418, 0.472, 0.022, 1.35), "concava": (0.150, 0.462, 0.018, 0.46), "turbina": (0.180, 0.448, 0.022, 0.56), "rei": (0.375, -0.040, 0.045, 1.2), "campo": (0.108, 0.062, 0.010, 0.38)}
# aba que faltava no modelo (só tinha o lado de fora)
ABA = {"tranca16": [(1.0, 0.46), (1.0, 0.488), (0.990, 0.5), (0.972, 0.5), (0.956, 0.482), (0.948, 0.42), (0.940, 0.30), (0.930, 0.215), (0.905, 0.172), (0.860, 0.158), (0.790, 0.150)]}
# placa em arco com letreiro nosso: (ângulo de, até, raio de dentro, de fora, x, texto)
ARCO = {"turbina": [(-120.5, -31.5, 0.462, 0.633, 0.4165, "DROPS"), (59.0, 147.8, 0.462, 0.633, 0.4165, "TURBO")]}


def pecas_novas(cid):
    """tampa e plaquinhas feitas aqui -> lista de (classe, V, N)"""
    from shapely.geometry import Polygon
    for m in RG.MALHAS.values():
        m[0].clear(); m[1].clear()
    if cid in TAMPA:
        R, xb, ab, k = TAMPA[cid]
        cup = lambda r: xb + 0.006 + ab * (1 - (np.asarray(r) / R) ** 2)
        RG.torno("LIP", [(R, xb - 0.05), (R, xb), (R * 0.985, xb + 0.006), (R * 0.955, xb + 0.006)], 96, 25)
        RG.torno("RIM", [(R * 0.955, xb + 0.006), (R * 0.945, float(cup(R * 0.945)))] + [(q, float(cup(q))) for q in np.linspace(R * 0.93, 0.0, 14)], 96, 25)
        RG.emblema(cup, k)
    if cid in ABA:
        RG.torno("LIP", ABA[cid], 128, 34)
    for a0, a1, r0, r1, x, txt in ARCO.get(cid, []):
        a0, a1 = np.radians([a0, a1])
        rm, dr = (r0 + r1) / 2, (r1 - r0) / 2
        larg = (a1 - a0) * rm
        q = Polygon([(-larg / 2 + dr, 0), (larg / 2 - dr, 0), (larg / 2 - dr, 0.001), (-larg / 2 + dr, 0.001)]).buffer(dr, 24).segmentize(0.03)
        dd = (a0 + a1) / 2

        def mapa(P, h, x=x):
            a = dd - P[:, 0] / rm
            return np.stack([np.full(len(P), x) + h, (rm + P[:, 1]) * np.cos(a), (rm + P[:, 1]) * np.sin(a)], 1)
        RG.relevo(q, 0.0, "RIM", None, mapa)
        t = RG.texto(txt, 0.46, 0.0).segmentize(0.02)
        RG.relevo(t, 0.010, "LIP", None, mapa)
    return [(k, np.concatenate(m[0]).reshape(-1, 3, 3), np.concatenate(m[1]).reshape(-1, 3, 3)) for k, m in RG.MALHAS.items() if m[0]]


def carregar(arq, fora):
    g = GLB(arq)
    ms = g.j["materials"]
    itens = []
    for p in g.primitivas():
        nome = p["nome"].split("/")[-1] + "|" + (ms[p["mat"]].get("name", "") if p["mat"] is not None else "")
        cam = "/".join(p["nome"].split("/")[-2:]) + "|" + nome.split("|")[1]
        if re.search(fora, cam):
            continue
        W = p["W"][:3, :3]
        N = g.accessor(p["prim"]["attributes"]["NORMAL"]) @ np.linalg.inv(W)
        T = p["idx"].reshape(-1, 3)
        if np.linalg.det(W) < 0:
            T = T[:, ::-1]
        itens.append((cam, p["pw"][T].astype(np.float64), N[T].astype(np.float64)))
    return itens


def alinhar(itens):
    A = np.concatenate([v for _, v, _ in itens])
    a = np.linalg.norm(np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]), axis=1)
    c = A.mean(1)
    m = np.average(c, axis=0, weights=a)
    w, E = np.linalg.eigh(np.cov((c - m).T, aweights=a))
    k = 0 if w[1] - w[0] > w[2] - w[1] else 2        # o eixo é o que tem espalhamento diferente dos outros dois
    ax = E[:, k]
    for _ in range(12):       # refina: a borda da roda é um círculo perfeito no plano certo
        u = np.cross(ax, [0, 1, 0] if abs(ax[1]) < 0.9 else [1, 0, 0]); u /= np.linalg.norm(u)
        v = np.cross(ax, u)
        P = A.reshape(-1, 3) - m
        x, y, h = P @ u, P @ v, P @ ax
        lim = np.hypot(x, y).max()
        b = np.hypot(x, y) > 0.985 * lim
        M = np.c_[2 * x[b], 2 * y[b], np.ones(b.sum())]
        s = np.linalg.lstsq(M, x[b] ** 2 + y[b] ** 2, rcond=None)[0]
        m = m + u * s[0] + v * s[1]
        # inclinação da borda: cada lado (dentro/fora) é um plano
        t = np.zeros(2)
        for lado in (h[b] > np.median(h[b]), h[b] <= np.median(h[b])):
            if lado.sum() > 20 and np.ptp(h[b][lado]) < 0.2 * lim:
                t += np.linalg.lstsq(np.c_[x[b][lado], y[b][lado], np.ones(lado.sum())], h[b][lado], rcond=None)[0][:2] / 2
        n = ax - u * t[0] - v * t[1]
        ax = n / np.linalg.norm(n)
    u = np.cross(ax, [0, 1, 0] if abs(ax[1]) < 0.9 else [0, 0, 1]); u /= np.linalg.norm(u)
    v = np.cross(ax, u)
    return m, np.stack([ax, u, v])        # linhas = eixos novos


def gravar(cid, V, N, cls):
    bufs, j = b"", {"asset": {"version": "2.0", "generator": "rodas_2912.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": cid, "mesh": 0}],
                    "meshes": [{"name": cid, "primitives": []}], "accessors": [], "bufferViews": [], "materials": []}
    tot = {}
    for mat in ("RIM", "LIP", "BARREL", "BOLT"):
        s = cls == mat
        if not s.any():
            continue
        v, n = V[s].reshape(-1, 3), N[s].reshape(-1, 3)
        _, pri, inv = np.unique(np.round(np.concatenate([v, n * 0.02], 1), 5), axis=0, return_index=True, return_inverse=True)
        v, n, i = v[pri].astype(np.float32), n[pri].astype(np.float32), inv.ravel().astype(np.uint32)
        ac = []
        for arr, tp in ((v, "VEC3"), (n, "VEC3"), (i, "SCALAR")):
            j["bufferViews"].append({"buffer": 0, "byteOffset": len(bufs), "byteLength": arr.nbytes, "target": 34963 if tp == "SCALAR" else 34962})
            x = {"bufferView": len(j["bufferViews"]) - 1, "componentType": 5125 if tp == "SCALAR" else 5126, "count": len(arr), "type": tp}
            if arr is v:
                x["min"], x["max"] = v.min(0).tolist(), v.max(0).tolist()
            j["accessors"].append(x)
            ac.append(len(j["accessors"]) - 1)
            bufs += arr.tobytes()
        j["materials"].append({"name": mat, "pbrMetallicRoughness": {"baseColorFactor": [0.8, 0.8, 0.82, 1], "metallicFactor": 1.0, "roughnessFactor": 0.3}})
        j["meshes"][0]["primitives"].append({"attributes": {"POSITION": ac[0], "NORMAL": ac[1]}, "indices": ac[2], "material": len(j["materials"]) - 1})
        tot[mat] = int(s.sum())
    j["buffers"] = [{"byteLength": len(bufs)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(os.path.join(RAIZ, "modelos", "rodas", cid + ".glb"), "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(bufs)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(bufs), b"BIN\0") + bufs)
    print("%-9s %6d triângulos %s" % (cid, sum(tot.values()), tot))


def main():
    for cid in sys.argv[2:] or RODAS:
        arq, fora, classes, inverte = RODAS[cid]
        itens = carregar(os.path.join(sys.argv[1], arq + ".glb"), fora)
        m, B = alinhar(itens)
        V = [(v - m) @ B.T for _, v, _ in itens]
        N = [n @ B.T for _, _, n in itens]
        A = np.concatenate(V)
        r = np.hypot(A[..., 1], A[..., 2])
        R = r.max()
        lo, hi = A[..., 0].min(), A[..., 0].max()
        meio = (lo + hi) / 2
        s = 1.0 if A[..., 0][r < 0.55 * R].mean() > meio else -1.0        # os raios ficam pro lado de fora
        s = -s if inverte else s
        cls = []
        out, on = [], []
        for (cam, _, _), v, n in zip(itens, V, N):
            v = np.stack([(v[..., 0] - meio) * s / (hi - lo), v[..., 1] * s / R, v[..., 2] / R], -1)      # gira (não espelha)
            n = np.stack([n[..., 0] * s * (hi - lo), n[..., 1] * s * R, n[..., 2] * R], -1)
            n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-12)
            c = v.mean(1)
            q = np.hypot(c[:, 1], c[:, 2])
            k = np.full(len(v), "RIM", object)
            k[(q > 0.84) & (c[:, 0] <= 0.12)] = "BARREL"
            k[(q > 0.84) & (c[:, 0] > 0.12)] = "LIP"
            for rx, nome in classes.items():
                if re.search(rx, cam):
                    k[:] = nome
                    break
            out.append(v); on.append(n); cls.append(k)
        V, N, cls = np.concatenate(out), np.concatenate(on), np.concatenate(cls)
        fn = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])
        ruim = (fn * N.mean(1)).sum(1) < 0
        if ruim.mean() > 0.5:
            V[:], N[:] = V[:, ::-1], N[:, ::-1]
        for rmax, x0, x1 in TIRA.get(cid, []):
            lab = componentes(V.reshape(-1, 3) * 0.5, np.arange(V.shape[0] * 3).reshape(-1, 3))
            q = np.hypot(V[..., 1], V[..., 2]).max(1)
            n = lab.max() + 1
            rm, xa, xb = np.zeros(n), np.full(n, 9.0), np.full(n, -9.0)
            np.maximum.at(rm, lab, q); np.minimum.at(xa, lab, V[..., 0].min(1)); np.maximum.at(xb, lab, V[..., 0].max(1))
            sai = ((rm < rmax) & (xa > x0) & (xb < x1))[lab]
            print("  sai:", int(sai.sum()))
            V, N, cls = V[~sai], N[~sai], cls[~sai]
        for k, v, n in pecas_novas(cid):
            V, N, cls = np.concatenate([V, v]), np.concatenate([N, n]), np.concatenate([cls, np.full(len(v), k, object)])
        gravar(cid, V, N, cls)


if __name__ == "__main__":
    main()
