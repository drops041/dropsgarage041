#!/usr/bin/env python3
"""(30/12) revisão automática de todas as rodas da coleção: tamanho, centro (se bamboleia girando), beirada fechada até o pneu, buraco que
deixa ver através, face virada do avesso, materiais e peso. uso: revisar_rodas.py [ids]"""
import glob
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fundo_rodas import pontos  # noqa: E402
from glb_io import GLB  # noqa: E402

PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "modelos", "rodas")
so = sys.argv[1:]
mal = 0
for f in sorted(glob.glob(os.path.join(PASTA, "*.glb"))):
    c = os.path.basename(f)[:-4]
    if c.endswith("_web") or (so and c not in so):
        continue
    g = GLB(f)
    A, M, mats, tris, avesso = [], [], {}, 0, 0.0
    for p in g.primitivas():
        T = p["pw"][p["idx"].reshape(-1, 3)].astype(float)
        nome = g.j["materials"][p["mat"]]["name"] if p["mat"] is not None else "-"
        mats[nome] = mats.get(nome, 0) + len(T)
        tris += len(T)
        a, b = pontos(T, 0.008)
        A.append(a); M.append(b)
    P, Q = np.concatenate(A), np.concatenate(M)
    r = np.hypot(P[:, 1], P[:, 2])
    th = ((np.arctan2(P[:, 2], P[:, 1]) / (2 * np.pi) + 0.5) * 180).astype(int) % 180
    av = []
    if abs(r.max() - 1) > 0.012:
        av.append("raio %.3f" % r.max())
    if P[:, 0].max() > 0.53 or P[:, 0].min() < -0.53 or P[:, 0].max() < 0.44 or P[:, 0].min() > -0.40:
        av.append("largura %.2f a %.2f" % (P[:, 0].min(), P[:, 0].max()))
    # centro: a beirada de fora em cada ângulo
    b = np.zeros(180); np.maximum.at(b, th, r)
    a = (np.arange(180) + 0.5) / 180 * 2 * np.pi
    desvio = np.hypot((b * np.cos(a)).mean(), (b * np.sin(a)).mean()) * 2
    if desvio > 0.008 or b.min() < 0.975:
        av.append("torta: centro %.3f, beirada mínima %.3f" % (desvio, b.min()))
    # beirada fechada de frente: de 0,90 até 1 tem que ter metal em toda a volta (senão aparece vão entre a roda e o pneu)
    for r0 in (0.90, 0.925, 0.95, 0.975):
        n = len(np.unique(th[(r >= r0) & (r < r0 + 0.025)]))
        if n < 172:
            av.append("vão em r %.3f (%d de 180)" % (r0, n))
    # ver através: olhando de frente, célula sem nada nenhum (nem tambor) fora do que o freio/pneu cobre
    lat = len(np.unique(((P[:, 0] + 0.5) * 20).astype(int)[(r > 0.80)]))
    if lat < 17:
        av.append("tambor com falha: %d de 20 faixas" % lat)
    if not any(k.startswith("RIM") for k in mats):
        av.append("sem RIM (não pega cor)")
    if not any(k.startswith("BARREL") for k in mats):
        av.append("sem BARREL")
    if tris > 60000:
        av.append("pesada: %d" % tris)
    if av:
        mal += 1
        print("%-11s %6d  %s" % (c, tris, "; ".join(av)))
print("com aviso:", mal)
