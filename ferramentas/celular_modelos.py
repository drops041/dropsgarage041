"""(28/12) Deixa os modelos 3D no tamanho de celular (SÓ na cópia do projeto; chamado pelo celular.py).
Tira triângulo que não aparece: junta os que mudam a forma menos que alguns milímetros e não mexem no brilho (normal).
Peças, nomes, materiais e portas continuam os mesmos. Carro que já é leve (a G5 tem 76 mil) não muda.
Precisa: pip install meshoptimizer numpy"""
import ctypes
import glob
import os
import sys

import numpy as np
import meshoptimizer as mo
import meshoptimizer._loader  # noqa: F401

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_io import COMP, GLB, NCOMP  # noqa: E402

# pasta: (teto de triângulos do modelo, tamanho de verdade em metros, erro máximo em metros)
TETO = {"carros": (150000, 4.4, 0.004), "rodas": (30000, 0.6, 0.0012), "cenario": (120000, 0.0, 0.01), "personagens": (45000, 1.8, 0.004)}


def _simplifica(idx, P, N, peso, erro):
    """meshopt_simplifyWithAttributes direto (o embrulho em Python dessa função vem quebrado)"""
    sai = np.zeros_like(idx)
    W = np.full(3, peso, np.float32)
    f = mo._loader.lib.meshopt_simplifyWithAttributes
    vp, st = ctypes.c_void_p, ctypes.c_size_t
    f.restype = st
    f.argtypes = [vp, vp, st, vp, st, st, vp, st, vp, st, vp, st, ctypes.c_float, ctypes.c_uint, vp]
    n = f(sai.ctypes.data, idx.ctypes.data, len(idx), P.ctypes.data, len(P), 12, N.ctypes.data, 12, W.ctypes.data, 3, None, 0, erro, mo.SIMPLIFY_ERROR_ABSOLUTE, None)
    return sai[:n].copy()


def cru(g, ai):
    """conteúdo do acessor do jeito que está no arquivo (sem converter)"""
    a = g.j["accessors"][ai]
    dt, nc = np.dtype(COMP[a["componentType"]]), NCOMP[a["type"]]
    v = g.j["bufferViews"][a["bufferView"]]
    raw, o, esz = g.view_bytes(a["bufferView"]), a.get("byteOffset", 0), dt.itemsize * nc
    st = v.get("byteStride", esz)
    b = np.frombuffer(raw, np.uint8)[o:]
    if st == esz:
        return b[:esz * a["count"]].reshape(a["count"], esz)
    return np.lib.stride_tricks.as_strided(b, (a["count"], esz), (st, 1)).copy()


def simplificar(arq, teto, metros, erro):
    g = GLB(arq)
    j = g.j
    prims, vistos = [], set()
    for p in g.primitivas():
        q = p["prim"]
        if id(q) in vistos:
            continue
        vistos.add(id(q))
        prims.append(p)
    total = sum(len(p["idx"]) // 3 for p in prims)
    if total <= teto:
        return total, total, 0.0
    todos = np.concatenate([p["pw"] for p in prims])
    lado = float((todos.max(0) - todos.min(0)).max())
    un = lado / metros if metros else 1.0                      # unidades do arquivo por metro

    def tenta(e):
        r = []
        for p in prims:
            idx = p["idx"].astype(np.uint32)
            q = p["prim"]
            if q.get("targets") or len(idx) < 300 or "NORMAL" not in q["attributes"]:
                r.append(idx)
                continue
            esc = max(float(np.linalg.norm(p["W"][:3, :3], axis=0).max()), 1e-9)      # escala do nó
            P = np.ascontiguousarray(p["pos"], np.float32)
            N = np.ascontiguousarray(g.accessor(q["attributes"]["NORMAL"]), np.float32)
            s = _simplifica(idx, P, N, 0.02 * un / esc, e * un / esc)
            r.append(s if len(s) >= 3 else idx[:3])
        return r
    e = erro / 16.0
    while True:                                                # o menor erro que já cabe no teto
        r = tenta(e)
        n = sum(len(i) for i in r) // 3
        if n <= teto or e >= erro:
            break
        e = min(e * 1.6, erro)
    for p, idx in zip(prims, r):
        q = p["prim"]
        if len(idx) == len(p["idx"]):
            continue
        usa, novo = np.unique(idx, return_inverse=True)
        novo = novo.ravel()
        for nome, ai in list(q["attributes"].items()):
            a = dict(j["accessors"][ai])
            d = cru(g, ai)[usa]
            a.update(bufferView=g.add_view(np.ascontiguousarray(d).tobytes(), 34962), count=len(usa))
            a.pop("byteOffset", None)
            if nome == "POSITION":
                P = d.copy().view(np.float32).reshape(-1, 3)
                a["min"], a["max"] = P.min(0).tolist(), P.max(0).tolist()
            j["accessors"].append(a)
            q["attributes"][nome] = len(j["accessors"]) - 1
        dt = np.uint16 if len(usa) < 65535 else np.uint32
        j["accessors"].append({"bufferView": g.add_view(novo.astype(dt).tobytes(), 34963), "componentType": 5123 if dt == np.uint16 else 5125,
                               "count": int(len(novo)), "type": "SCALAR"})
        q["indices"] = len(j["accessors"]) - 1
    g.salvar(arq)
    return total, n, e


def main(raiz, so=()):
    a0 = a1 = 0
    for pasta, (teto, metros, erro) in TETO.items():
        for arq in sorted(glob.glob(os.path.join(raiz, "modelos", pasta, "**", "*.glb"), recursive=True)):
            nome = os.path.basename(arq)[:-4]
            if (so and nome not in so) or "avaturn" in arq:
                continue
            try:
                t, n, e = simplificar(arq, teto, metros, erro)
            except Exception as ex:                            # modelo diferente: fica como está
                print("  pulou", nome, ex)
                continue
            a0 += t
            a1 += n
            if n != t:
                print("  %-22s %7d -> %6d triângulos (até %.1f mm)" % (nome, t, n, e * 1000))
    print("modelos: %.2f -> %.2f milhões de triângulos" % (a0 / 1e6, a1 / 1e6))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
