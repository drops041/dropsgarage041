"""SOLTAR DA TAMPA (30/12): peça que foi parar na tampa por engano volta pro carro (na Ranger o forro da caçamba abria junto).
Só troca o nome do nó: PTR__x vira cacamba_x. Uso: python3 ferramentas/soltar_da_tampa.py ranger body_boot_185 detail_boot_220"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_io import GLB  # noqa: E402

arq = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "modelos", "carros", sys.argv[1] + ".glb")
g = GLB(arq)
n = 0
for no in g.j["nodes"]:
    nome = no.get("name") or ""
    if nome.startswith("PTR__") and (nome[5:] in sys.argv[2:] or any(nome.endswith(a) for a in sys.argv[2:])):
        no["name"] = "cacamba_" + nome[5:]
        n += 1
        print(nome, "->", no["name"])
if n:
    g.salvar(arq)
