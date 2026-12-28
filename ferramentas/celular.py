"""(28/12) Prepara uma CÓPIA do projeto pra virar app de celular (APK do Android / IPA do iPhone):
 - liga o formato de foto de celular (ETC2/ASTC); no projeto do PC ele fica desligado pra importar mais rápido
 - fotos menores: 1024 no que aparece de perto, 512 em relevo/brilho e em gente e cenário que se vê de longe
 - modelos 3D com menos triângulo onde não aparece (celular_modelos.py) e sem a malha repetida só pra sombra
Rode SÓ na cópia, nunca na pasta do PC:
  python3 ferramentas/celular.py PASTA            antes do --import (precisa: pip install meshoptimizer numpy)
  python3 ferramentas/celular.py PASTA --apertar  depois do --import: guarda os modelos em blocos maiores (arquivo 40% menor)
Depois: godot --headless --path PASTA --export-release "Android" jogo.apk ; python3 ferramentas/celular_apk.py jogo.apk ...
O IPA do iPhone é montado no Mac do GitHub: .github/workflows/iphone.yml
"""
import hashlib
import json
import os
import re
import struct
import sys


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


def de_apoio(raiz):
    """fotos que só dão relevo, brilho ou sombra (imagem N do arquivo.glb vira arquivo_N.png)"""
    apoio, cor = set(), set()
    for r, _, fs in os.walk(os.path.join(raiz, "modelos")):
        for f in fs:
            if not f.endswith(".glb"):
                continue
            with open(os.path.join(r, f), "rb") as a:
                a.read(12)
                n, _ = struct.unpack("<II", a.read(8))
                j = json.loads(a.read(n))
            for m in j.get("materials", []):
                pb = m.get("pbrMetallicRoughness", {})
                for t, s in [(m.get("normalTexture"), apoio), (m.get("occlusionTexture"), apoio), (pb.get("metallicRoughnessTexture"), apoio),
                             (pb.get("baseColorTexture"), cor), (m.get("emissiveTexture"), cor)]:
                    if t and "source" in j["textures"][t["index"]]:
                        s.add(os.path.join(r, f[:-4] + "_%d" % j["textures"][t["index"]]["source"]))
    return apoio - cor


def limite(c, apoio):
    c = c.replace(os.sep, "/")
    if "saveirog5" in c or "avaturn" in c or "oficina_nova" in c or "/texturas/" in c:
        return 1024
    if "/modelos/personagens/" in c or "/modelos/cenario/" in c or os.path.splitext(c)[0].replace("/", os.sep) in apoio:
        return 512
    return 1024


def preparar(raiz):
    p = os.path.join(raiz, "project.godot")
    t = open(p, encoding="utf-8").read()
    open(p, "w", encoding="utf-8", newline="\n").write(t.replace("import_etc2_astc=false", "import_etc2_astc=true"))
    apoio = de_apoio(raiz)
    n = k = 0
    for r, ds, fs in os.walk(raiz):
        ds[:] = [d for d in ds if d not in (".godot", ".git", "imagens", "icones")]
        for f in fs:
            if not f.endswith(".import"):
                continue
            c = os.path.join(r, f)
            if "minimapa" in f:                              # desenho grande: guarda como foto (7 MB viram 1)
                s = open(c, encoding="utf-8").read()
                open(c, "w", encoding="utf-8", newline="\n").write(re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=0.85", re.sub(r"compress/mode=\d", "compress/mode=1", s)))
                continue
            s = novo = open(c, encoding="utf-8").read()
            if 'importer="texture"' in s and os.path.exists(c[:-7]):
                lim = limite(c[:-7], apoio)
                if max(tamanho(c[:-7])) > lim:
                    novo = re.sub(r"process/size_limit=\d+", "process/size_limit=%d" % lim, s)
                    n += 1
            elif 'importer="scene"' in s:
                novo = s.replace("meshes/create_shadow_meshes=true", "meshes/create_shadow_meshes=false")
                k += 1
            if novo != s:
                open(c, "w", encoding="utf-8", newline="\n").write(novo)
    print(n, "fotos menores,", k, "modelos sem malha de sombra repetida")
    try:
        import celular_modelos
    except ImportError as e:                                 # sem a biblioteca o jogo sai igual, só mais pesado
        print("AVISO: modelos ficaram com o peso do PC:", e)
        return
    celular_modelos.main(raiz)


def apertar(raiz):
    """o Godot guarda os modelos em bloquinhos de 4 KB; em blocos de 4 MB o arquivo fica bem menor e abre do mesmo jeito"""
    import zstandard as z
    a = b = 0
    B = 4 * 1024 * 1024
    for pasta in [".godot/imported", "modelos", "mapa_cic"]:
        for r, _, fs in os.walk(os.path.join(raiz, pasta)):
            for f in fs:
                if not f.endswith((".scn", ".res")):
                    continue
                c = os.path.join(r, f)
                d = open(c, "rb").read()
                if d[:4] != b"RSCC":
                    continue
                modo, bl, tot = struct.unpack("<III", d[4:16])
                if modo != 2 or bl >= B:
                    continue
                nb = tot // bl + 1
                cs = struct.unpack("<%dI" % nb, d[16:16 + 4 * nb])
                p, o, dz = 16 + 4 * nb, [], z.ZstdDecompressor()
                for i, n in enumerate(cs):
                    lim = bl if i < nb - 1 else tot % bl
                    if lim:
                        o.append(dz.decompress(d[p:p + n], max_output_size=lim))
                    p += n
                cru = b"".join(o)
                assert len(cru) == tot
                cz = z.ZstdCompressor(level=19)
                blocos = [cz.compress(cru[i * B:(i + 1) * B]) for i in range(tot // B + 1)]
                novo = b"RSCC" + struct.pack("<III", 2, B, tot) + struct.pack("<%dI" % len(blocos), *[len(x) for x in blocos]) + b"".join(blocos) + b"RSCC"
                a += len(d)
                b += min(len(novo), len(d))
                if len(novo) < len(d):
                    open(c, "wb").write(novo)
                    m5 = c[:-4] + ".md5"                    # o Godot confere: se não bater, ele importa tudo de novo
                    if os.path.exists(m5):
                        t = open(m5, encoding="utf-8").read()
                        open(m5, "w", encoding="utf-8", newline="\n").write(re.sub(r'dest_md5="[^"]*"', 'dest_md5="%s"' % hashlib.md5(novo).hexdigest(), t))
    print("modelos guardados: %.0f -> %.0f MB" % (a / 1e6, b / 1e6))


if __name__ == "__main__":
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    (apertar if "--apertar" in sys.argv else preparar)(os.path.abspath(sys.argv[1]))
