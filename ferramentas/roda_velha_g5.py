"""G5 CROSS — tira os restos da RODA ORIGINAL do modelo e deixa preto o fundo da caixa de roda.

O modelo veio com pneu/freio/disco grudados em materiais do carro (cinza claro). As rodas do jogo são menores e o
carro anda socado, então os pedaços apareciam brancos em volta do pneu.
- triângulo inteiro dentro do cilindro da roda original (raio < R_RODA, |x| > X_RODA): apaga
- o resto claro dentro da caixa de roda (raio < R_CAIXA): vira preto fosco (material INTERIOR__caixa_roda)
Não mexe em: lataria (PAINT), alargadores (Color_008), vidro, faróis, portas.
- (24/12) o assoalho claro que passa no vão da roda (Diego, material, preto__spec_1: uns estão no mesmo lugar de uma peça
  escura e ficavam piscando branco atrás da roda): vira preto fosco também, até o meio do carro
Uso: python3 ferramentas/roda_velha_g5.py [--salvar] [saida.glb]
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ARQ = os.path.join(RAIZ, "modelos/carros/saveirog5.glb")
WY, EIXOS = 0.349, (1.413, -1.413)
R_RODA, X_RODA, R_CAIXA, X_CAIXA = 0.365, 0.50, 0.60, 0.42
EMBAIXO = ("Diego", "material", "preto__spec_1", "White", "Color_001")
NAO = ("INTERIOR__caixa_forro", "PAINT", "Color_008", "GLASS", "LENTE", "MASCARA", "REFLETOR", "PISCA", "TAIL", "LUZ", "RE__")


def forro(g, preto):
    """caixa de roda nova: meia-cana preta + parede de dentro em cada roda (sem ela dava pra ver o outro lado do carro)"""
    V, F, Nn = [], [], []
    for e in EIXOS:
        R = 0.405 if e > 0 else 0.425      # não pode furar o para-lama (que fecha em cima) nem o piso da caçamba (y 0,788)
        for lado in (-1.0, 1.0):
            x0, x1 = 0.44 * lado, (0.63 if e > 0 else 0.72) * lado
            ang = np.linspace(np.radians(-24), np.radians(204), 29)
            b = len(V)
            for a in ang:                 # cana (normal pra dentro, pra roda)
                y, z = WY + R * np.sin(a), e + R * np.cos(a)
                for x in (x0, x1):
                    V.append((x, y, z)); Nn.append((0, -np.sin(a), -np.cos(a)))
            for i in range(len(ang) - 1):
                p = b + i * 2
                F += [(p, p + 1, p + 2), (p + 1, p + 3, p + 2)]
            c = len(V)                    # parede de dentro
            V.append((x0, WY - 0.05, e)); Nn.append((lado, 0, 0))
            for a in ang:
                V.append((x0, WY + R * np.sin(a), e + R * np.cos(a))); Nn.append((lado, 0, 0))
            for i in range(len(ang) - 1):
                F.append((c, c + 1 + i, c + 2 + i))
    j = g.j
    # material próprio, dos dois lados. (o INTERIOR__caixa_roda tem que continuar de um lado só: ele é o verso da
    # lataria do para-lama e, dos dois lados, aparecia em manchas pretas por cima da pintura)
    j["materials"].append(dict(j["materials"][preto], name="INTERIOR__caixa_forro", doubleSided=True))
    preto = len(j["materials"]) - 1
    ap = g.add_accessor_vec3(np.array(V)); an = g.add_accessor_vec3(np.array(Nn, float))
    idx = np.array(F, np.uint32).ravel(); vi = g.add_view(idx.tobytes(), 34963)
    j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": len(idx), "type": "SCALAR"})
    j["meshes"].append({"name": "caixa_roda", "primitives": [{"attributes": {"POSITION": ap, "NORMAL": an}, "indices": len(j["accessors"]) - 1, "material": preto}]})
    j["nodes"].append({"name": "caixa_roda", "mesh": len(j["meshes"]) - 1})
    j["scenes"][j.get("scene", 0)]["nodes"].append(len(j["nodes"]) - 1)
    print("forro novo:", len(F), "triângulos")


def main():
    salvar = "--salvar" in sys.argv
    saida = next((a for a in sys.argv[1:] if a.endswith(".glb")), ARQ)
    g = GLB(ARQ)
    j = g.j
    mats = j["materials"]
    preto = next((i for i, m in enumerate(mats) if m["name"] == "INTERIOR__caixa_roda"), -1)
    if preto < 0:
        mats.append({"name": "INTERIOR__caixa_roda", "pbrMetallicRoughness": {
            "baseColorFactor": [0.012, 0.012, 0.014, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.95}})
        preto = len(mats) - 1
    apagou = escureceu = 0
    for p in g.primitivas():
        prim = p["prim"]
        nome = mats[prim["material"]]["name"]
        if nome.startswith(NAO) or "door" in p["nome"] or "/PF" in p["nome"] or "indices" not in prim or prim["material"] == preto:
            continue
        idx = p["idx"].reshape(-1, 3)
        T = p["pw"][idx]
        ax = np.abs(T[:, :, 0])
        roda = np.zeros(len(T), bool)
        caixa = np.zeros(len(T), bool)
        for e in EIXOS:
            r = np.hypot(T[:, :, 1] - WY, T[:, :, 2] - e)
            roda |= ((r < R_RODA) & (ax > X_RODA)).all(1)
            caixa |= ((r < R_CAIXA) & (ax > X_CAIXA) & (T[:, :, 1] < 0.86)).all(1)
            if nome in EMBAIXO:
                caixa |= ((r < R_CAIXA) & (ax < 0.80) & (T[:, :, 1] < 0.62)).all(1)
                pro_meio = (e - T[:, :, 2]) * np.sign(e)      # pro lado do meio do carro (não mexe embaixo do para-choque)
                caixa |= ((pro_meio > -0.45) & (pro_meio < 1.5) & (ax < 0.80) & (T[:, :, 1] < 0.32)).all(1)
        caixa &= ~roda
        if not roda.any() and not caixa.any():
            continue
        apagou += int(roda.sum())
        escureceu += int(caixa.sum())
        print("%-28s apaga %5d  escurece %5d" % (nome, roda.sum(), caixa.sum()))
        fica = idx[~(roda | caixa)].astype(np.uint32).ravel()
        if len(fica) == 0:
            fica = np.zeros(3, np.uint32)
        vi = g.add_view(fica.tobytes(), 34963)
        j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": len(fica), "type": "SCALAR"})
        prim["indices"] = len(j["accessors"]) - 1
        if caixa.any():
            vai = idx[caixa].astype(np.uint32).ravel()
            vi = g.add_view(vai.tobytes(), 34963)
            j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": len(vai), "type": "SCALAR"})
            j["meshes"][p["malha"]]["primitives"].append({"attributes": dict(prim["attributes"]),
                "indices": len(j["accessors"]) - 1, "material": preto})
    print("apagou", apagou, "escureceu", escureceu)
    if not any(n.get("name") == "caixa_roda" for n in j["nodes"]):
        forro(g, preto)
    if salvar:
        g.salvar(saida)


main()
