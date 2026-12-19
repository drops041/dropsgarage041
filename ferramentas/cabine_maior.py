"""(19/12) CABINE DE PINTURA MAIS ALTA E COM A ENTRADA MAIOR — mexe no drops_garage.glb que está no jogo.
  - teto da cabine (forro) e as paredes de azulejo: 2,8 -> 3,6 m (o carro sobe 85 cm no elevador e uma picape
    passava raspando no teto)
  - vão de entrada (parede do lado da oficina): era z 15..21 (6 m) com 2,55 m de altura -> z 14,4..22,6 (8,2 m)
    com 3,0 m: o carro agora entra e fica DE FRENTE (comprido no sentido da rua pro fundo), não atravessado
  - luminária velha do teto da cabine sobe junto com o teto
A planta não cresce: na frente é a parede da casa, atrás a sala gamer, à direita o muro, e à esquerda (lado da
oficina) a luminária em X que ficaria dentro da parede.
Uso: python3 ferramentas/cabine_maior.py mapa_cic/blocos/drops_garage.glb
"""
import sys
import numpy as np
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from glb_io import GLB

TETO0, TETO1 = 2.8, 3.6
VAO0, VAO1 = 2.55, 3.0
Z_VAO = {15.0: 14.4, 21.0: 22.6}


def main(arq):
    g = GLB(arq)
    j = g.j
    no = next(n for n in j["nodes"] if n.get("name") == "Casa-col")
    malha = j["meshes"][no["mesh"]]
    mudou = {}
    for prim in malha["primitives"]:
        nm = j["materials"][prim["material"]]["name"]
        ai = prim["attributes"]["POSITION"]
        P = g.accessor(ai).astype(np.float64)
        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        na_cab = (x > -5.25) & (x < -0.15) & (z > 13.45) & (z < 23.56)
        n0 = P.copy()
        if nm in ("azulejo", "forro"):
            P[na_cab & (np.abs(y - TETO0) < 0.01), 1] = TETO1
        if nm == "cor":
            # parede do fundo (lado de fora do azulejo, de 2,8 pra cima) começa no teto novo
            fundo = na_cab & (np.abs(z - 23.53) < 0.01) & (np.abs(y - TETO0) < 0.01)
            P[fundo, 1] = TETO1
            # verga em cima do vão
            verga = (np.abs(x + 0.2) < 0.02) & (np.abs(y - VAO0) < 0.01)
            P[verga, 1] = VAO1
        if nm in ("azulejo", "cor"):
            parede = (np.abs(x + 0.2) < 0.02) | (np.abs(x + 0.21) < 0.02)
            for a, b in Z_VAO.items():
                P[parede & (np.abs(z - a) < 0.01), 2] = b
        if nm == "luz":
            lamp = (x > -3.65) & (x < -3.15) & (z > 17.45) & (z < 17.95) & (y > 2.7) & (y < 2.85)
            P[lamp, 1] += TETO1 - TETO0
        if np.any(P != n0):
            mudou[nm] = int((P != n0).any(1).sum())
            a = j["accessors"][ai]
            P32 = P.astype(np.float32)
            g.extra_views[a["bufferView"]] = np.ascontiguousarray(P32).tobytes()
            a["byteOffset"] = 0
            a["min"] = P32.min(0).tolist()
            a["max"] = P32.max(0).tolist()
            j["bufferViews"][a["bufferView"]].pop("byteStride", None)
    _azulejo_verga(g, malha)
    g.salvar(arq)
    print("vértices mexidos:", mudou)


def _acc(g, arr, tipo, comp=5126, normalizado=False):
    arr = np.ascontiguousarray(arr)
    vi = g.add_view(arr.tobytes(), 34962)
    a = {"bufferView": vi, "componentType": comp, "count": len(arr), "type": tipo}
    if normalizado:
        a["normalized"] = True
    if tipo == "VEC3" and comp == 5126:
        a["min"] = arr.min(0).tolist()
        a["max"] = arr.max(0).tolist()
    g.j["accessors"].append(a)
    return len(g.j["accessors"]) - 1


def _azulejo_verga(g, malha):
    """azulejo também por dentro, em cima do vão novo (3,0 -> 3,6 m), e o azulejo refeito no tamanho certo
    (com a parede mais alta a textura esticava)"""
    j = g.j
    prim = next(p for p in malha["primitives"] if j["materials"][p["material"]]["name"] == "azulejo")
    at = prim["attributes"]
    P = g.accessor(at["POSITION"]).astype(np.float32)
    N = g.accessor(at["NORMAL"]).astype(np.float32)
    C = g.accessor(at["COLOR_0"])
    I = g.accessor(prim["indices"]).ravel().astype(np.uint32)
    z0, z1 = min(Z_VAO.values()), max(Z_VAO.values())
    novo = np.array([[-0.21, VAO1, z0], [-0.21, VAO1, z1], [-0.21, TETO1, z1], [-0.21, TETO1, z0]], np.float32)
    b = len(P)
    P = np.vstack([P, novo])
    N = np.vstack([N, np.tile([[-1.0, 0.0, 0.0]], (4, 1))]).astype(np.float32)
    C = np.vstack([C, np.tile(C[:1], (4, 1))])
    I = np.concatenate([I, np.array([b, b + 1, b + 2, b, b + 2, b + 3], np.uint32)])
    # azulejo de 1,2 m (igual ao original): u pelo comprimento da parede, v pela altura
    U = np.where(np.abs(N[:, 0]) > 0.5, P[:, 2] / 1.2, -P[:, 0] / 1.2)
    V = 1.0 - P[:, 1] / 1.2
    at["POSITION"] = _acc(g, P, "VEC3")
    at["NORMAL"] = _acc(g, N, "VEC3")
    at["TEXCOORD_0"] = _acc(g, np.stack([U, V], 1).astype(np.float32), "VEC2")
    at["COLOR_0"] = _acc(g, np.clip(np.round(C * 255), 0, 255).astype(np.uint8), "VEC4", 5121, True)
    iv = g.add_view(I.tobytes(), 34963)
    j["accessors"].append({"bufferView": iv, "componentType": 5125, "count": int(len(I)), "type": "SCALAR"})
    prim["indices"] = len(j["accessors"]) - 1


if __name__ == "__main__":
    main(sys.argv[1])
