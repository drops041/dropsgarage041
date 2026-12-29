"""(29/12) LANTERNA TRASEIRA que vinha branca ou cinza: o modelo usa o mesmo material na frente e atrás (ou um nome que o jogo não
reconhece). Separa os triângulos de trás (z < 0) num material próprio, vermelho.
Uso: python3 ferramentas/lanterna_tras.py   (a lista está em CASOS; rodar de novo não muda nada)"""
import copy, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB  # noqa: E402
RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
VERM = [0.6, 0.0, 0.0, 0.5]
# carro: [(começo do nome do material, nome novo atrás, cor atrás, nome novo na frente ou None)]
CASOS = {
    "fortuner": [("Material_8_001", "GLASS__lente_tras", VERM, "GLASS__lente_frente")],
    "golfgti": [("GLASS__Glass_Clear_HDR_1684b13c", "GLASS__lente_tras", VERM, None)],
    "rs6": [("LUZ_head__AAudi", "TAIL__TRAS_luz", None, None)],
    "astrag": [("rckleuchte", "TAIL__TRAS_rckleuchte", None, None)],
    "saveirog3": [("LUZ_head__Area", "TAIL__TRAS_Area", None, None), ("GLASS__farol_vidro", "GLASS__lente_tras", VERM, None)],
}


def main():
    for cid, lista in CASOS.items():
        arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb"); g = GLB(arq); j = g.j; ms = j["materials"]; mudou = 0
        for ini, tras, cor, frente in lista:
            for p in list(g.primitivas()):
                if p["mat"] is None or not ms[p["mat"]]["name"].startswith(ini): continue
                idx = p["idx"].reshape(-1, 3); z = p["pw"][idx].mean(1)[:, 2]; s = z < -1.0
                def novo(nome, c, base):
                    k = next((i for i, m in enumerate(ms) if m["name"] == nome), None)
                    if k is None:
                        m = copy.deepcopy(ms[base]); m["name"] = nome
                        if c: m.setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = c; m["alphaMode"] = "BLEND"
                        ms.append(m); k = len(ms) - 1
                    return k
                def indices(t):
                    v = g.add_view(t.astype(np.uint32).tobytes(), 34963); j["accessors"].append({"bufferView": v, "componentType": 5125, "count": int(t.size), "type": "SCALAR"}); return len(j["accessors"]) - 1
                malha = next(m for m in j["meshes"] if any(q is p["prim"] for q in m["primitives"])); q = p["prim"]
                if s.any():
                    a = copy.deepcopy(q); a["indices"] = indices(idx[s]); a["material"] = novo(tras, cor, p["mat"]); malha["primitives"].append(a)
                    if s.all(): malha["primitives"].remove(q)
                    else: q["indices"] = indices(idx[~s])
                    mudou += int(s.sum())
                if frente and not s.all(): q["material"] = novo(frente, [1, 1, 1, .15], p["mat"])
        g.limpar(); g.salvar(arq); print(cid, "triangulos vermelhos:", mudou)


main()
