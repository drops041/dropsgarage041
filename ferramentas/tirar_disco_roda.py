"""(24/12) TIRAR DISCO DA RODA — alguns modelos de roda vieram com disco e pinça de freio dentro. No jogo a roda gira
inteira, então o disco e a pinça giravam junto e brigavam com os raios. Fica só a roda (pedido do dono).

Uso: python3 ferramentas/tirar_disco_roda.py [--salvar] id1 id2 ...
     sem --salvar lista os pedaços soltos de cada roda (r = distância do centro, x = profundidade, + é pra fora)
Tira os pedaços soltos que ficam ATRÁS dos raios, longe da borda. As regras de cada roda estão em TIRA.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
# roda: função(m = material, t = triângulos, c = pedaço solto de cada triângulo) -> True = tira
# t e c têm r0/r1 (distância do centro, menor e maior) e x0/x1 (profundidade, + é pra fora)
TIRA = {
    "f1": lambda m, t, c: (m == "RIM") & (t.r1 < 0.80) & (t.x1 < 0.17),
    "raptor": lambda m, t, c: (m == "RIM") & (t.r1 < 0.80) & (t.x1 < 0.20),
    "sv67": lambda m, t, c: (m == "RIM") & (c.r1 < 0.70) & (c.x1 < 0.06),
    "sdc3": lambda m, t, c: (m == "BOLT") & ((t.x0 < 0.235) | (t.r1 > 0.30)),      # ficam os 5 parafusos e a tampinha
    "sdc4": lambda m, t, c: m == "BOLT",
    "sdc5": lambda m, t, c: m == "BOLT",
}


class Medidas:
    def __init__(self, r0, r1, x0, x1):
        self.r0, self.r1, self.x0, self.x1 = r0, r1, x0, x1


def pedacos(P, idx):
    """liga os triângulos que dividem ponto (mesmo lugar) e devolve o número do pedaço de cada um"""
    _, q = np.unique(np.round(P, 4), axis=0, return_inverse=True)
    q = q.ravel()
    pai = np.arange(q.max() + 1)

    def raiz(a):
        while pai[a] != a:
            pai[a] = pai[pai[a]]
            a = pai[a]
        return a
    for a, b, c in q[idx]:
        ra, rb, rc = raiz(a), raiz(b), raiz(c)
        pai[rb] = ra
        pai[raiz(rc)] = ra
    return np.array([raiz(a) for a in q[idx[:, 0]]])


def main():
    salvar = "--salvar" in sys.argv
    for rid in [a for a in sys.argv[1:] if not a.startswith("--")]:
        arq = os.path.join(RAIZ, "modelos", "rodas", rid + ".glb")
        g = GLB(arq)
        j = g.j
        saiu = 0
        feitos = set()
        print("==", rid)
        for p in g.primitivas():
            prim = p["prim"]
            if id(prim) in feitos or "indices" not in prim:
                continue
            feitos.add(id(prim))
            mat = j["materials"][prim["material"]]["name"] if "material" in prim else "-"
            P, idx = p["pw"], p["idx"].reshape(-1, 3)
            R = np.hypot(P[:, 1], P[:, 2])
            comp = pedacos(P, idx)
            X, RT = P[idx][:, :, 0], R[idx]
            t = Medidas(RT.min(1), RT.max(1), X.min(1), X.max(1))
            c = Medidas(*[np.zeros(len(idx)) for _ in range(4)])
            quais = np.unique(comp)
            for k in quais:
                q = comp == k
                c.r0[q], c.r1[q], c.x0[q], c.x1[q] = t.r0[q].min(), t.r1[q].max(), t.x0[q].min(), t.x1[q].max()
            fora = np.zeros(len(idx), bool)
            if rid in TIRA:
                fora |= TIRA[rid](mat, t, c)
            lista = []
            for k in quais:
                q = comp == k
                i = np.flatnonzero(q)[0]
                lista.append((int(q.sum()), (c.r0[i], c.r1[i], c.x0[i], c.x1[i]), int(fora[q].sum())))
            lista.sort(key=lambda e: -e[0])
            if not salvar:
                for n, d, sai in lista[:int(os.environ.get("N", 12))]:
                    print("  %-6s %6d tri  r %.2f-%.2f  x %+.2f..%+.2f %s" % (mat, n, *d, "<-- sai %d" % sai if sai else ""))
            saiu += int(fora.sum())
            if salvar and fora.any():
                novo = idx[~fora].astype(np.uint32).ravel()
                if len(novo) == 0:
                    novo = np.zeros(3, np.uint32)
                vi = g.add_view(novo.tobytes(), 34963)
                j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(len(novo)), "type": "SCALAR"})
                prim["indices"] = len(j["accessors"]) - 1
        if salvar and saiu:
            g.salvar(arq)
        print("  total que sai:", saiu, "(salvo)" if salvar else "")


if __name__ == "__main__":
    main()
