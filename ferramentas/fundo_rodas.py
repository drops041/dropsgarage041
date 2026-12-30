#!/usr/bin/env python3
"""(30/12) até onde os raios de cada roda entram (x, em larguras de roda: -0,5 = beirada de dentro, 0,5 = face), pro freio nunca encostar
neles. Grava "rodas" em modelos/carros/suspensao/medidas.json. Rodar quando entrar roda nova. As caixas de roda dos carros
("carros") vêm de ferramentas/medir_caixa_roda.gd."""
import glob
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_io import GLB  # noqa: E402

ARQ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "modelos", "carros", "suspensao", "medidas.json")
m = json.load(open(ARQ)) if os.path.exists(ARQ) else {}
r = {}
for f in sorted(glob.glob(os.path.join(os.path.dirname(ARQ), "..", "..", "rodas", "*.glb"))):
    if f.endswith("_web.glb"):
        continue
    g = GLB(f)
    xs = []
    for p in g.primitivas():
        nome = g.j["materials"][p["mat"]]["name"] if p["mat"] is not None else ""
        T = p["pw"][p["idx"].reshape(-1, 3)]
        q = np.hypot(T[..., 1], T[..., 2])
        ok = (q.min(1) < 0.80) & (q.max(1) > 0.12)
        if nome.startswith("BARREL"):
            ok &= q.max(1) < 0.80
        xs.append(T[ok][..., 0].ravel())
    xs = np.concatenate(xs)
    r[os.path.basename(f)[:-4]] = round(float(np.percentile(xs, 0.5)), 3) if len(xs) else 0.0
m["rodas"] = r
json.dump(m, open(ARQ, "w"), indent=0, sort_keys=True)
print(len(r), "rodas;", sorted((v, k) for k, v in r.items())[:12], sorted((v, k) for k, v in r.items())[-5:])
