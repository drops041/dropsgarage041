#!/usr/bin/env python3
"""PISTOLA DE PINTURA (30/12): modelo que o dono gerou no Meshy, preparado pro jogo.
Tira os escritos de marca da textura (caneca, cabo e corpo), põe o logo da Drops Garage na caneca e DROPS no cabo, baixa de 124 mil pra
uns 18 mil triângulos, põe no tamanho e no eixo da Ferramenta (bico +Y, caneca +Z, punho -Z, em metro) e separa o movimento do gatilho
numa deformação chamada "aperto" (0 = solto, 1 = apertado).
uso: python3 ferramentas/pistola_meshy.py modelo_do_meshy.glb   ->  modelos/pecas/pistola.glb"""
import ctypes
import io
import json
import os
import struct
import sys

import cv2
import meshoptimizer as mo
import numpy as np
from matplotlib.path import Path
from PIL import Image
from scipy.ndimage import map_coordinates

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from glb_io import GLB  # noqa: E402

ESCALA = 0.165
BICO = np.array([-.622, -.133, 0.0])            # ponta do bico no modelo
PONTA = np.array([0.0, 0.115, 0.063])           # onde ela fica no jogo (PistolaHVLP.BICO_Y e EIXO_Z)
PIVO = np.array([-.1817, -.0713])               # pino do gatilho
APERTO = 0.24
LOGO, NOME = (.172, .440), (-.044, -.715)       # meio da caneca e do cabo, vistos de lado
# contorno do gatilho visto de lado, em medida do modelo
GATILHO = [(-.242, -.056), (-.148, -.056), (-.137, -.184), (-.182, -.292), (-.269, -.353), (-.316, -.501), (-.370, -.608), (-.451, -.608), (-.451, -.561),
           (-.370, -.480), (-.336, -.312), (-.280, -.190)]
# escritos de marca na textura de 2048 (x0, y0, x1, y1): os da caneca viram cinza liso, os do cabo viram preto liso
CANECA = [(1072, 1655, 1340, 1940), (850, 1175, 1140, 1435)]
CABO = [(112, 1320, 275, 1415), (395, 1615, 545, 1745), (125, 1645, 185, 1730)]


def eixo(P):
    """do modelo (bico em -X, caneca pra cima em +Y) pro da Ferramenta"""
    return np.stack([-P[..., 2], -P[..., 0], P[..., 1]], -1)


def lugar(P):
    return (eixo(P) - eixo(BICO)) * ESCALA + PONTA


def limpar(cor, mr, nor, UV, F, cinza):
    """apaga os escritos só dentro do pedaço da textura que é da peça certa"""
    masc = np.zeros(cor.shape[:2], np.uint8)
    for t in F[cinza[F].all(1)]:
        cv2.fillConvexPoly(masc, np.round(UV[t] * 2048).astype(np.int32), 255)
    masc = cv2.dilate(masc, np.ones((7, 7), np.uint8)) > 0
    for x0, y0, x1, y1 in CANECA:
        s = np.s_[y0:y1, x0:x1]
        m = masc[s]
        for im, liso in ((cor, None), (mr, None), (nor, (128, 128, 255))):
            v = np.median(im[s][m], 0) if liso is None else np.array(liso)
            r = np.random.default_rng(3).normal(0, 1.2 if liso is None else 0, m.shape)[..., None]
            im[s] = np.where(m[..., None], np.clip(v + r, 0, 255), im[s]).astype(np.uint8)
    for x0, y0, x1, y1 in CABO:
        s = np.s_[y0:y1, x0:x1]
        m = (cor[s].max(2) > 30).astype(np.uint8)
        n, lab, st, _ = cv2.connectedComponentsWithStats(m)
        for k in range(1, n):                                                 # mancha clara que encosta na borda do quadro é metal, não letra
            x, y, w, h = st[k][:4]
            if x == 0 or y == 0 or x + w == m.shape[1] or y + h == m.shape[0]:
                m[lab == k] = 0
        m = cv2.dilate(m, np.ones((9, 9), np.uint8)) > 0
        cor[s] = np.where(m[..., None], np.array([10, 10, 11]), cor[s])
        mr[s] = np.where(m[..., None], np.median(mr[s][m], 0), mr[s])
        nor[s] = np.where(m[..., None], np.array([128, 128, 255]), nor[s])


def fundura(P, F, lado, W=900):
    """mapa da superfície vista de lado (z mais pra fora em cada x, y), pra encostar os adesivos"""
    D = np.full((W, W), -9.0)
    X, Y, Z = (P[:, 0] + 1) / 2 * (W - 1), (P[:, 1] + 1) / 2 * (W - 1), P[:, 2] * lado
    for t in F:
        x, y, h = X[t], Y[t], Z[t]
        d = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
        if abs(d) < 1e-9 or h.max() < 0:
            continue
        gx, gy = np.arange(int(np.ceil(x.min())), int(x.max()) + 1), np.arange(int(np.ceil(y.min())), int(y.max()) + 1)[:, None]
        if not gx.size or not gy.size:
            continue
        a = ((y[1] - y[2]) * (gx - x[2]) + (x[2] - x[1]) * (gy - y[2])) / d
        b = ((y[2] - y[0]) * (gx - x[2]) + (x[0] - x[2]) * (gy - y[2])) / d
        c = 1 - a - b
        zz = a * h[0] + b * h[1] + c * h[2]
        S = D[gy[0, 0]:gy[-1, 0] + 1, gx[0]:gx[-1] + 1]
        m = (a >= -1e-6) & (b >= -1e-6) & (c >= -1e-6) & (zz > S)
        S[m] = zz[m]
    D = cv2.GaussianBlur(np.where(D < -1, 0, D), (0, 0), 3)
    return lambda x, y: map_coordinates(D, [(y + 1) / 2 * (W - 1), (x + 1) / 2 * (W - 1)], order=1)


def adesivo(cx, larg, alt, giro, lado, z_de, nx=28, ny=18, folga=.0045):
    """folha com desenho encostada na peça: cx = centro (x, y) visto de lado; giro em graus; lado = +1/-1 (z)"""
    u, v = np.meshgrid(np.linspace(-.5, .5, nx), np.linspace(-.5, .5, ny))
    g = np.radians(giro)
    dx, dy = u * larg * lado, v * alt                                        # no lado de trás o desenho espelha pra continuar legível
    x, y = cx[0] + dx * np.cos(g) - dy * np.sin(g), cx[1] + dx * np.sin(g) + dy * np.cos(g)
    P = np.stack([x, y, lado * (z_de(x, y) + folga)], -1).reshape(-1, 3)
    UV = np.stack([u + .5, .5 - v], -1).reshape(-1, 2)
    i = np.arange((ny - 1) * nx).reshape(ny - 1, nx)[:, :-1].ravel()
    F = np.concatenate([np.c_[i, i + 1, i + nx + 1], np.c_[i, i + nx + 1, i + nx]])
    n = np.zeros_like(P)
    t = P[F]
    fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    for k in range(3):
        np.add.at(n, F[:, k], fn)
    return P, n / np.linalg.norm(n, axis=1, keepdims=True), UV, F


def fita():
    """fita em volta da caneca, logo abaixo da tampa: o jogo pinta ela com a cor da tinta que está dentro"""
    a = np.radians(50.1)
    ax, u, z = np.array([np.cos(a), np.sin(a), 0]), np.array([-np.sin(a), np.cos(a), 0]), np.array([0, 0, 1.])
    perfil = [(.690, -.004), (.692, .006), (.696, .008), (.740, .008), (.744, .006), (.746, -.004)]        # (altura na caneca, folga)
    n = 72
    g = np.arange(n) / n * 2 * np.pi
    P = np.concatenate([t * ax + (.172 + (.285 + o) * np.cos(g))[:, None] * u + (-.002 + (.3085 + o) * np.sin(g))[:, None] * z for t, o in perfil])
    N = np.concatenate([np.cos(g)[:, None] * u + np.sin(g)[:, None] * z + ax * k for k in (-1, -.8, 0, 0, .8, 1)])
    i = np.arange(n)
    j = (i + 1) % n
    F = np.concatenate([np.concatenate([np.c_[i + k * n, i + k * n + n, j + k * n + n], np.c_[i + k * n, j + k * n + n, j + k * n]]) for k in range(len(perfil) - 1)])
    t = P[F]
    if (np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) * N[F].mean(1)).sum(1).mean() < 0:
        F = F[:, ::-1]
    return lugar(P), eixo(N), np.zeros((len(P), 2)), F


def letras_do_logo():
    """recorta só as letras brancas DROPS do logo (pro cabo)"""
    a = np.asarray(Image.open(os.path.join(AQUI, "..", "imagens", "logo_drops_parede.png")).convert("RGBA")).copy()
    branco = (a[..., 2] > 150) & (a[..., 3] > 128)
    H, W = branco.shape
    branco[:, :int(W * .319)] = False                                         # corta a pistola do logo, que encosta no D
    branco[int(H * .505):] = False
    n, lab, st, _ = cv2.connectedComponentsWithStats(branco.astype(np.uint8))
    fica = np.zeros_like(branco)
    for k in range(1, n):
        if st[k][4] > 9000:
            fica |= lab == k
    ys, xs = np.where(fica)
    m = fica[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    o = np.zeros(m.shape + (4,), np.uint8)
    o[..., :3] = 235
    o[..., 3] = m * 255
    return Image.fromarray(o)


def main(arq):
    g = GLB(arq)
    pr = g.j["meshes"][0]["primitives"][0]
    at = pr["attributes"]
    P, UV, N = (g.accessor(at[k]).astype(float) for k in ("POSITION", "TEXCOORD_0", "NORMAL"))
    F = g.accessor(pr["indices"]).reshape(-1, 3).astype(np.int64)
    m = g.j["materials"][pr["material"]]
    ims = {}
    for nome, tx in (("cor", m["pbrMetallicRoughness"]["baseColorTexture"]), ("mr", m["pbrMetallicRoughness"]["metallicRoughnessTexture"]), ("nor", m["normalTexture"])):
        im = g.j["images"][g.j["textures"][tx["index"]]["source"]]
        ims[nome] = np.asarray(Image.open(io.BytesIO(g.view_bytes(im["bufferView"]))).convert("RGB")).copy()
    c = ims["cor"][(UV[:, 1] * 2047).astype(int).clip(0, 2047), (UV[:, 0] * 2047).astype(int).clip(0, 2047)].astype(int)
    limpar(ims["cor"], ims["mr"], ims["nor"], UV, F, (P[:, 1] > .02) & (np.ptp(c, 1) < 14))
    sup = {lado: fundura(P, F, lado) for lado in (1, -1)}

    # gatilho: gira em volta do pino; as abas de cima abraçam o corpo, então só mexe o que está por fora dele
    d = np.hypot(P[:, 0] - PIVO[0], P[:, 1] - PIVO[1])
    w = Path(GATILHO).contains_points(P[:, :2]) * np.clip(d / .10, 0, 1) * np.where(d > .20, 1, np.clip((np.abs(P[:, 2]) - .036) / .012, 0, 1))
    # simplifica com normal e textura na conta
    p32 = P.astype(np.float32).copy()
    atr = np.c_[N, UV * 1.0, w].astype(np.float32).copy()
    ix = F.ravel().astype(np.uint32).copy()
    dst = np.zeros_like(ix)
    ct = ctypes                                                               # a biblioteca não declara os tipos desta função
    fp, up, sz = ct.POINTER(ct.c_float), ct.POINTER(ct.c_uint), ct.c_size_t
    fn = mo.simplifier.lib.meshopt_simplifyWithAttributes
    fn.argtypes = [up, up, sz, fp, sz, sz, fp, sz, fp, sz, ct.POINTER(ct.c_ubyte), sz, ct.c_float, ct.c_uint, fp]
    fn.restype = sz
    q = mo.simplify_with_attributes(dst, ix, p32, atr, np.array([.35, .35, .35, .8, .8, .5], np.float32), target_index_count=18000 * 3, target_error=.02)
    f = dst[:q].reshape(-1, 3).astype(np.int64)
    usa, f = np.unique(f, return_inverse=True)
    f = f.reshape(-1, 3)
    P, N, UV, w = P[usa], N[usa], UV[usa], w[usa]
    print("triângulos: %d -> %d" % (len(F), len(f)))

    G = lugar(P)
    pv = lugar(np.array([PIVO[0], PIVO[1], 0.0]))
    ang = -APERTO * w
    dy, dz = G[:, 1] - pv[1], G[:, 2] - pv[2]
    M = np.c_[np.zeros(len(G)), dy * np.cos(ang) - dz * np.sin(ang) - dy, dy * np.sin(ang) + dz * np.cos(ang) - dz]
    partes = [("corpo", G, eixo(N), UV, f, M, 0)]
    for lado in (1, -1):
        p, n, uv, ff = adesivo(LOGO, .43, .307, -20, lado, sup[lado])         # na caneca
        partes.append(("logo", lugar(p), eixo(n), uv, ff, None, 1))
        p, n, uv, ff = adesivo(NOME, .17, .064, -84 if lado > 0 else -96 + 180, lado, sup[lado], 16, 6)   # em pé no cabo
        partes.append(("nome", lugar(p), eixo(n), uv, ff, None, 2))
    partes.append(("tinta_caneca",) + fita() + (None, 3))
    escrever(partes, ims, os.path.join(AQUI, "..", "modelos", "pecas", "pistola.glb"))


def escrever(partes, ims, saida):
    j = {"asset": {"version": "2.0", "generator": "pistola_meshy.py"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "accessors": [],
         "bufferViews": [], "materials": [], "textures": [], "images": [], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}]}
    blob = b""

    def view(b, alvo=None):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        v = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(b)}
        if alvo:
            v["target"] = alvo
        blob += b
        j["bufferViews"].append(v)
        return len(j["bufferViews"]) - 1

    def acc(x, tipo, comp, alvo):
        x = np.ascontiguousarray(x, np.float32 if comp == 5126 else np.uint32)
        r = {"bufferView": view(x.tobytes(), alvo), "componentType": comp, "count": len(x), "type": tipo}
        if tipo == "VEC3":
            r["min"], r["max"] = x.min(0).tolist(), x.max(0).tolist()
        j["accessors"].append(r)
        return len(j["accessors"]) - 1

    def imagem(im, fmt):
        b = io.BytesIO()
        im.save(b, fmt, **({"quality": 92} if fmt == "JPEG" else {"optimize": True}))
        j["images"].append({"bufferView": view(b.getvalue()), "mimeType": "image/" + fmt.lower()})
        j["textures"].append({"source": len(j["images"]) - 1, "sampler": 0})
        return len(j["textures"]) - 1

    cor, mr, nor = (imagem(Image.fromarray(ims[k]).resize((1024, 1024), Image.LANCZOS), "JPEG") for k in ("cor", "mr", "nor"))
    logo = Image.open(os.path.join(AQUI, "..", "imagens", "logo_drops_limpa.png")).convert("RGBA").resize((716, 512), Image.LANCZOS)
    nome = letras_do_logo()
    nome = nome.resize((256, round(256 * nome.height / nome.width)), Image.LANCZOS)
    j["materials"] = [
        {"name": "pistola", "pbrMetallicRoughness": {"baseColorTexture": {"index": cor}, "metallicRoughnessTexture": {"index": mr}}, "normalTexture": {"index": nor}},
        {"name": "logo", "alphaMode": "BLEND", "pbrMetallicRoughness": {"baseColorTexture": {"index": imagem(logo, "PNG")}, "metallicFactor": 0, "roughnessFactor": .35}},
        {"name": "nome", "alphaMode": "BLEND", "pbrMetallicRoughness": {"baseColorTexture": {"index": imagem(nome, "PNG")}, "metallicFactor": 0, "roughnessFactor": .5}},
        {"name": "tinta", "pbrMetallicRoughness": {"baseColorFactor": [1, .66, 0, 1], "metallicFactor": 0, "roughnessFactor": .3}}]
    grupos = {}
    for nm, P, N, UV, F, M, mat in partes:
        pr = {"attributes": {"POSITION": acc(P, "VEC3", 5126, 34962), "NORMAL": acc(N / np.linalg.norm(N, axis=1, keepdims=True), "VEC3", 5126, 34962),
                             "TEXCOORD_0": acc(UV, "VEC2", 5126, 34962)}, "indices": acc(F.ravel(), "SCALAR", 5125, 34963), "material": mat}
        if M is not None:
            pr["targets"] = [{"POSITION": acc(M, "VEC3", 5126, 34962)}]
        grupos.setdefault(nm, []).append(pr)
    for nm, prs in grupos.items():
        me = {"name": nm, "primitives": prs}
        if "targets" in prs[0]:
            me["weights"], me["extras"] = [0.0], {"targetNames": ["aperto"]}
        j["meshes"].append(me)
        j["nodes"].append({"name": nm, "mesh": len(j["meshes"]) - 1})
        j["scenes"][0]["nodes"].append(len(j["nodes"]) - 1)
    blob += b"\0" * (-len(blob) % 4)
    j["buffers"] = [{"byteLength": len(blob)}]
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    with open(saida, "wb") as f:
        f.write(b"glTF" + struct.pack("<II", 2, 28 + len(t) + len(blob)) + struct.pack("<I", len(t)) + b"JSON" + t + struct.pack("<I", len(blob)) + b"BIN\0" + blob)
    print(saida, os.path.getsize(saida) // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1])
