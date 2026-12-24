#!/usr/bin/env python3
"""(23/12) Forma do tampão de som de cada picape, a partir da medição da caçamba (testes/medir_cacamba.tscn).
uso: forma_tampao.py PASTA_DAS_MEDIDAS [--gravar]   -> grava "tampao_forma": [[z, meia largura, altura], ...] no carros.json
Caçamba aberta: o tampão entra na boca da caçamba, rente à borda. Caçamba com capota do modelo: vai em cima dela."""
import glob, json, sys, os
import numpy as np
from scipy import ndimage as nd

FOLGA = 0.012
res = {}
for f in sorted(glob.glob(sys.argv[1] + '/*.txt')):
    L = open(f).read().split('\n'); cid = os.path.basename(f)[:-4]
    x0, z0, p, nx, nz, y, a, b = [float(t) for t in L[0].split()]; nx, nz = int(nx), int(nz)
    H = np.full((nz, nx), -1.0)
    for i in range(nz):
        for j, t in enumerate(L[1 + i].split()):
            if t != '.': H[i, j] = float(t[1:])
    X = x0 + np.arange(nx) * p; Z = z0 + np.arange(nz) * p
    cx = int(round(-x0 / p)); meio = int(((a + b) / 2 - z0) / p)
    y = {"f150": 1.44}.get(cid, y)                 # o "y" dela foi medido no santantônio
    centro = np.median(H[meio - 10:meio + 10, cx - 15:cx + 15])
    coberta = centro > y - 0.15
    if coberta:
        zs = Z[meio - 30:meio + 30]; hs = np.median(H[meio - 30:meio + 30, cx - 20:cx + 20], axis=1)
        k = np.polyfit(zs, hs, 1); plano = np.polyval(k, Z)[:, None]
        M = np.abs(H - plano) < 0.014
    else:
        borda = y - 0.10
        M = (H < borda) & (Z[:, None] > a - 0.1) & (Z[:, None] < b + 0.3)
    M = nd.binary_opening(M, iterations=2)
    lab, n = nd.label(M); M = lab == lab[meio, cx]
    linhas = []
    for i in range(nz):
        if not M[i, cx]: continue
        e = cx
        while e > 0 and M[i, e - 1]: e -= 1
        d = cx
        while d < nx - 1 and M[i, d + 1]: d += 1
        meia = min(-X[e], X[d])
        if meia < 0.35: continue
        if coberta: alt = float(np.polyval(k, Z[i]))
        else:
            viz = np.concatenate([H[i, max(0, e - 7):max(0, e - 2)], H[i, d + 3:d + 8]]); alt = float(np.median(viz))
        linhas.append([Z[i], meia, alt])
    A = np.array(linhas)
    # só o pedaço contínuo que passa pelo meio
    qb = np.where(np.diff(A[:, 0]) > p * 2.5)[0]; ini = 0; fim = len(A)
    for q in qb:
        if A[q, 0] < (a + b) / 2: ini = q + 1
        else: fim = min(fim, q + 1)
    A = A[ini:fim]
    if not coberta:                                # borda: reta média, sem degrau de santantônio
        ks = np.polyfit(A[:, 0], np.minimum(A[:, 2], np.percentile(A[:, 2], 60)), 1); r = A[:, 2] - np.polyval(ks, A[:, 0])
        bom = np.abs(r) < 0.03
        if bom.sum() > 20: ks = np.polyfit(A[bom, 0], A[bom, 2], 1)
        A[:, 2] = np.polyval(ks, A[:, 0])
    A[:, 1] = nd.minimum_filter1d(A[:, 1], 5) - FOLGA - (0.02 if coberta else 0.0)
    A = A[(2 if not coberta else 4):-(2 if not coberta else 4)]
    ii = np.unique(np.linspace(0, len(A) - 1, 25).astype(int))
    pts = [[round(float(v), 3) for v in A[i]] for i in ii]
    res[cid] = {"em_cima": bool(coberta), "linhas": pts}
    print(cid, 'em cima da capota' if coberta else 'dentro da caçamba', 'z %.2f..%.2f' % (pts[0][0], pts[-1][0]), 'meia %.2f/%.2f/%.2f' % (pts[1][1], pts[len(pts)//2][1], pts[-2][1]), 'alt %.3f/%.3f' % (pts[0][2], pts[-1][2]), 'y antigo', y)
if '--gravar' in sys.argv:
    s = open('carros.json', encoding='utf-8').read(); j = json.loads(s)
    for c in (j if isinstance(j, list) else j['carros']):
        if c['id'] in res: c['tampao_forma'] = res[c['id']]
    json.dump(j, open('carros.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('gravado')
