"""(24/12) Deixa as fotos dos modelos 3D compactadas pra placa de vídeo (8x menos memória), igual o editor do Godot faz
sozinho no PC quando a foto aparece em 3D. Sem isso, quem baixa o ZIP do GitHub abre o jogo com 1,5 GB de foto solta.
Foto de relevo (normal map) usa o formato próprio pra relevo. Mexe só nos .import; depois é só abrir o Godot.
Uso: python3 ferramentas/compactar_texturas.py
"""
import json
import os
import re
import struct

PASTAS = ["modelos", "mapa_cic/blocos/tex"]
FORA = ("icones", "minimapa")


def normais():
    """fotos usadas como relevo: imagem N do arquivo.glb vira arquivo_N.png"""
    s = set()
    for r, _, fs in os.walk("modelos"):
        for f in fs:
            if not f.endswith(".glb"):
                continue
            with open(os.path.join(r, f), "rb") as a:
                a.read(12)
                n, _ = struct.unpack("<II", a.read(8))
                j = json.loads(a.read(n))
            for m in j.get("materials", []):
                t = m.get("normalTexture")
                if t:
                    s.add(os.path.join(r, f[:-4] + "_%d" % j["textures"][t["index"]]["source"]))
    return s


nor = normais()
n = k = 0
for p in PASTAS:
    for r, _, fs in os.walk(p):
        for f in fs:
            if not f.endswith(".import") or any(x in r or x in f for x in FORA):
                continue
            c = os.path.join(r, f)
            t = open(c, encoding="utf-8").read()
            if 'importer="texture"' not in t or "compress/mode=0" not in t or "mipmaps/generate=true" not in t:
                continue
            t = t.replace("compress/mode=0", "compress/mode=2")
            if os.path.splitext(c[:-7])[0] in nor:
                t = t.replace("compress/normal_map=0", "compress/normal_map=1")
                k += 1
            open(c, "w", encoding="utf-8", newline="\n").write(t)
            n += 1
print(n, "fotos compactadas,", k, "de relevo")
