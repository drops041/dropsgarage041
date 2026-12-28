"""(28/12) Prepara uma CÓPIA do projeto pra virar app de celular (APK do Android / IPA do iPhone):
 - liga o formato de foto de celular (ETC2/ASTC); no projeto do PC ele fica desligado pra importar mais rápido
 - foto de modelo com mais de 1024 pontos vira 1024 (na tela do celular não aparece e a memória cai bastante)
Rode SÓ na cópia, nunca na pasta do PC:  python3 ferramentas/celular.py /pasta/da/copia
Depois: godot --headless --path COPIA --import ; godot --headless --path COPIA --export-release "Android" arquivo.apk
O IPA do iPhone é montado no Mac do GitHub: .github/workflows/iphone.yml (roda quando sobe uma etiqueta iphone-*)
"""
import os
import re
import struct
import sys

raiz = sys.argv[1]
if os.path.exists(os.path.join(raiz, "NAO_E_COPIA")):
    sys.exit("essa é a pasta do PC")


def tamanho(p):
    with open(p, "rb") as f:
        b = f.read(32)
        if b[:8] == b"\x89PNG\r\n\x1a\n":
            return struct.unpack(">II", b[16:24])
        if b[:2] == b"\xff\xd8":
            f.seek(2)
            while True:
                m = f.read(4)
                if len(m) < 4:
                    return (0, 0)
                n = struct.unpack(">H", m[2:])[0]
                if 0xC0 <= m[1] <= 0xCF and m[1] not in (0xC4, 0xC8, 0xCC):
                    d = f.read(5)
                    return struct.unpack(">HH", d[1:])[::-1]
                f.seek(n - 2, 1)
    return (0, 0)


p = os.path.join(raiz, "project.godot")
t = open(p, encoding="utf-8").read()
open(p, "w", encoding="utf-8", newline="\n").write(t.replace("import_etc2_astc=false", "import_etc2_astc=true"))
n = 0
for r, ds, fs in os.walk(raiz):
    ds[:] = [d for d in ds if d not in (".godot", ".git", "imagens", "icones")]
    for f in fs:
        if not f.endswith(".import") or "minimapa" in f:
            continue
        c = os.path.join(r, f)
        s = open(c, encoding="utf-8").read()
        if 'importer="texture"' in s and os.path.exists(c[:-7]) and max(tamanho(c[:-7])) > 1024:
            open(c, "w", encoding="utf-8", newline="\n").write(re.sub(r"process/size_limit=\d+", "process/size_limit=1024", s))
            n += 1
print(n, "fotos limitadas a 1024")
