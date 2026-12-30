#!/usr/bin/env python3
"""RODA DO CARRO (29/12) — separa a roda original de um carro baixado (acha o pneu pelo formato) e grava só ela num .glb, mantendo
os materiais, com a face pra +X. Depois ela entra na receita de rodas_3012.py igual às outras.
uso: roda_do_carro.py carro.glb saida.glb [regex de material que vem emendado no resto]"""
import json
import os
import struct
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carros_novos_2912 import componentes  # noqa: E402
from glb_io import GLB  # noqa: E402


def main(arq, saida):
    g = GLB(arq)
    ms = g.j["materials"]
    pr = [p for p in g.primitivas() if len(p["idx"]) >= 3]
    P = np.concatenate([p["pw"] for p in pr])
    lo, hi = P.min(0), P.max(0)
    e = 0 if hi[0] - lo[0] > hi[2] - lo[2] else 2         # comprimento
    lat = 2 - e
    L = (hi - lo)[e]
    achou = []
    labs = []
    for p in pr:
        tri = p["idx"].reshape(-1, 3)
        lab = componentes(p["pw"] * 4.0 / L, tri)
        labs.append(lab)
        T = p["pw"][tri]
        n = lab.max() + 1
        a, b = np.full((n, 3), np.inf), np.full((n, 3), -np.inf)
        np.minimum.at(a, lab, T.min(1)); np.maximum.at(b, lab, T.max(1))
        d = b - a
        ok = (a[:, 1] - lo[1] < 0.014 * L) & (d[:, 1] > 0.12 * L) & (d[:, 1] < 0.2 * L) & (np.abs(d[:, 1] / np.maximum(d[:, e], 1e-9) - 1) < 0.06) & (d[:, lat] < 0.1 * L)
        achou += [(a[k], b[k]) for k in np.where(ok)[0]]
    meio = (lo + hi)[lat] / 2
    a, b = max((q for q in achou if (q[0] + q[1])[lat] / 2 > meio), key=lambda q: (q[0] + q[1])[e])      # dianteira do lado +
    c, R = (a + b) / 2, (b - a)[1] / 2
    itens = {}
    for p, lab in zip(pr, labs):
        tri = p["idx"].reshape(-1, 3)
        T = p["pw"][tri]
        r = np.hypot(T[..., 1] - c[1], T[..., e] - c[e]).max(1)
        x = T[..., lat]
        d = (r < R * 1.01) & (x.min(1) > a[lat] - 0.02 * L) & (x.max(1) < b[lat] + 0.02 * L)
        n = lab.max() + 1
        tot, den = np.bincount(lab, minlength=n), np.bincount(lab[d], minlength=n)
        s = (den == tot)[lab]                             # só peça que cabe inteira no cilindro da roda
        if len(sys.argv) > 3 and p["mat"] is not None and __import__("re").search(sys.argv[3], ms[p["mat"]]["name"]):
            s = d                                         # (material pedido: vale o que estiver dentro, mesmo emendado em outra coisa)
        elif d.sum() > 60 and not s[d].all():
            print("  de fora:", ms[p["mat"]]["name"], int(d.sum() - s[d].sum()), "triângulos r %.2f-%.2f" % (np.hypot(T[d][..., 1] - c[1], T[d][..., e] - c[e]).min() / R, r[d].max() / R))
        if s.any():
            N = g.accessor(p["prim"]["attributes"]["NORMAL"]) @ np.linalg.inv(p["W"][:3, :3])
            if np.linalg.det(p["W"][:3, :3]) < 0:
                tri = tri[:, ::-1]; T = T[:, ::-1]
            nm = ms[p["mat"]]["name"] if p["mat"] is not None else "-"
            itens.setdefault(nm, []).append((T[s], N[tri][s]))
    # eixos: X = pra fora, Y = cima, Z = o que sobrar (mão direita)
    M = np.zeros((3, 3)); M[0, lat] = 1; M[1, 1] = 1; M[2] = np.cross(M[0], M[1])
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "roda", "mesh": 0}], "meshes": [{"primitives": []}], "accessors": [], "bufferViews": [], "materials": []}
    buf = b""
    for nm, L_ in itens.items():
        v = np.concatenate([t for t, _ in L_]).reshape(-1, 3) - c
        n = np.concatenate([q for _, q in L_]).reshape(-1, 3)
        v, n = (v @ M.T / R).astype(np.float32), n @ M.T
        n = (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)).astype(np.float32)
        r = np.hypot(v[:, 1], v[:, 2])
        print("  %-34s %6d r %.2f-%.2f x %.2f-%.2f" % (nm[:34], len(v) // 3, r.min(), r.max(), v[:, 0].min(), v[:, 0].max()))
        ac = []
        for arr in (v, n):
            j["bufferViews"].append({"buffer": 0, "byteOffset": len(buf), "byteLength": arr.nbytes})
            j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": 5126, "count": len(arr), "type": "VEC3", "min": arr.min(0).tolist(), "max": arr.max(0).tolist()})
            ac.append(len(j["accessors"]) - 1); buf += arr.tobytes()
        ix = np.arange(len(v), dtype=np.uint32)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(buf), "byteLength": ix.nbytes})
        j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": 5125, "count": len(ix), "type": "SCALAR"}); buf += ix.tobytes()
        mt = {k: w for k, w in next((m for m in ms if m["name"] == nm), {"name": nm}).items() if k == "name"}
        cor = next((m for m in ms if m["name"] == nm), {}).get("pbrMetallicRoughness", {}).get("baseColorFactor", [0.7, 0.7, 0.7, 1])
        j["materials"].append({**mt, "pbrMetallicRoughness": {"baseColorFactor": cor, "metallicFactor": 0.6, "roughnessFactor": 0.4}})
        j["meshes"][0]["primitives"].append({"attributes": {"POSITION": ac[0], "NORMAL": ac[1]}, "indices": len(j["accessors"]) - 1, "material": len(j["materials"]) - 1})
    j["buffers"] = [{"byteLength": len(buf)}]
    js = json.dumps(j).encode(); js += b" " * (-len(js) % 4)
    open(saida, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(buf)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(buf), b"BIN\0") + buf)


if __name__ == "__main__":
    main(*sys.argv[1:3])
