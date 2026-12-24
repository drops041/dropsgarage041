"""(24/12) SOMBRA SIMPLES DOS CARROS. Cada lâmpada com sombra redesenhava o carro inteiro (145 pedidos na G5, até 875 mil
triângulos na Santa Cruz), umas 10 vezes por quadro. Aqui sai uma malha só por parte do carro, simplificada com erro de até
4 mm, usada SÓ pra sombra. O carro que aparece na tela não muda.

Uso: python3 ferramentas/sombra_carros.py CAMINHO_DO_GODOT [id ...]      (rodar de novo pro carro que mudar de modelo)
Precisa: pip install meshoptimizer numpy
"""
import glob
import os
import subprocess
import sys
import tempfile

import meshoptimizer as mo
import numpy as np

ERRO = 0.004     # m
RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def godot(g, passo, pasta, ids):
    r = subprocess.run([g, "--headless", "--path", RAIZ, "-s", "res://ferramentas/sombra_carros.gd", "--", passo, pasta, *ids], capture_output=True, text=True)
    for li in r.stdout.splitlines():
        if li.startswith("sombra") or "SCRIPT ERROR" in li:
            print(li)


def simplificar(T):
    v, i = np.unique(np.round(T.reshape(-1, 3) / 0.0005).astype(np.int64), axis=0, return_inverse=True)
    V = (v * 0.0005).astype(np.float32)
    F = i.reshape(-1, 3)
    F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
    # triângulo repetido (peça duplicada no mesmo lugar) entra uma vez
    _, u = np.unique(np.sort(F, axis=1), axis=0, return_index=True)
    F = F[np.sort(u)].astype(np.uint32)
    ent = F.ravel().copy()
    sai = np.zeros_like(ent)
    tam = float((V.max(0) - V.min(0)).max())
    n = mo.simplify(sai, ent, V, target_index_count=0, target_error=ERRO / max(tam, 0.01))
    F = sai[:n]
    usados, F = np.unique(F, return_inverse=True)
    return V[usados], F.astype(np.uint32).ravel()


def main():
    g, ids = sys.argv[1], sys.argv[2:]
    with tempfile.TemporaryDirectory() as p:
        godot(g, "tirar", p, ids)
        for a in sorted(glob.glob(p + "/*.tri")):
            T = np.fromfile(a, np.float32).reshape(-1, 3, 3)
            V, F = simplificar(T)
            if len(F) < 3:
                continue
            print("  %-26s %7d -> %6d" % (os.path.basename(a)[:-4], len(T), len(F) // 3))
            with open(a[:-4] + ".sim", "wb") as f:
                np.array([len(V), len(F)], np.uint32).tofile(f)
                V.astype(np.float32).tofile(f)
                F.tofile(f)
        godot(g, "montar", p, ids)


main()
