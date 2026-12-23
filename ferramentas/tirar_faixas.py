"""(23/12) tira do chão do salão as duas faixas amarelas compridas (x 4,95 e 7,65; z 15 a 27) do drops_anexo.glb:
no lugar delas entraram os quadrados FUNILARIA e POLIMENTO (Oficina._areas). Uso: python3 tirar_faixas.py [drops_garage.glb]"""
import os, sys, struct, json
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB, COMP
# e a barrinha preta solta no meio do corredor (drops_garage.glb, x 1..2, z 9..9,3)
P = os.path.join(os.path.dirname(__file__), '..', 'mapa_cic', 'blocos', sys.argv[1] if len(sys.argv) > 1 else 'drops_anexo.glb')
g = GLB(P); b = bytearray(g.bin); tirou = 0
for me in g.j['meshes']:
    for pr in me['primitives']:
        v = g.accessor(pr['attributes']['POSITION']); ia = g.j['accessors'][pr['indices']]
        i = g.accessor(pr['indices']).ravel().astype(int).reshape(-1, 3)
        t = v[i]; mn = t.min(1); mx = t.max(1)
        faixa = (mx[:, 1] < 0.1) & (mn[:, 1] > 0.0) & (mn[:, 2] > 14.9) & (mx[:, 2] < 27.1) & \
            (((mn[:, 0] > 4.85) & (mx[:, 0] < 5.05)) | ((mn[:, 0] > 7.55) & (mx[:, 0] < 7.75)))
        faixa |= (mx[:, 1] < 0.1) & (mn[:, 1] > 0.0) & (mn[:, 0] > 0.95) & (mx[:, 0] < 2.05) & (mn[:, 2] > 8.95) & (mx[:, 2] < 9.35)
        if not faixa.any(): continue
        tirou += int(faixa.sum())
        i[faixa] = i[faixa][:, :1]              # triângulo sem área: não desenha nada
        bv = g.j['bufferViews'][ia['bufferView']]; o = bv.get('byteOffset', 0) + ia.get('byteOffset', 0)
        d = i.ravel().astype(COMP[ia['componentType']]).tobytes(); b[o:o+len(d)] = d
print('triângulos tirados', tirou)
if tirou:
    js = json.dumps(g.j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); b += b'\0' * (-len(b) % 4)
    open(P, 'wb').write(b'glTF' + struct.pack('<II', 2, 12+8+len(js)+8+len(b)) + struct.pack('<I', len(js)) + b'JSON' + js + struct.pack('<I', len(b)) + b'BIN\0' + bytes(b))
