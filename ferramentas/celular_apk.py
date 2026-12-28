"""(28/12) Diminui e assina o APK que o Godot exportou: o Android aceita as fotos guardadas compactadas dentro do APK (o Godot
põe elas soltas). O jogo é o mesmo; o download fica bem menor.
Uso: python3 ferramentas/celular_apk.py entrada.apk saida.apk PASTA_DO_BUILD_TOOLS chave.keystore apelido arquivo_da_senha"""
import os
import subprocess
import sys
import zipfile

ent, sai, bt, chave, apelido, senha = sys.argv[1:7]
tmp = sai + ".tmp"
with zipfile.ZipFile(ent) as a, zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as b:
    for i in a.infolist():
        if i.filename.startswith("META-INF/") and i.filename.endswith((".SF", ".RSA", ".MF")):
            continue
        n = zipfile.ZipInfo(i.filename, (2026, 12, 28, 0, 0, 0))
        n.external_attr = i.external_attr
        solto = not i.filename.startswith("assets/") and i.compress_type == zipfile.ZIP_STORED          # ex.: resources.arsc
        ja = i.filename.endswith((".scn", ".res", ".ogv", ".mp3str", ".oggvorbisstr"))                    # já é compactado
        n.compress_type = zipfile.ZIP_STORED if solto or ja else zipfile.ZIP_DEFLATED
        b.writestr(n, a.read(i), compresslevel=9)
subprocess.run([os.path.join(bt, "zipalign"), "-f", "-P", "16", "4", tmp, sai], check=True)
os.remove(tmp)
subprocess.run([os.path.join(bt, "apksigner"), "sign", "--ks", chave, "--ks-key-alias", apelido, "--ks-pass", "file:" + senha,
                "--v4-signing-enabled", "false", sai], check=True)
subprocess.run([os.path.join(bt, "apksigner"), "verify", sai], check=True)
print("%.0f -> %.0f MB" % (os.path.getsize(ent) / 1e6, os.path.getsize(sai) / 1e6))
