"""ROUPA DO DROPS (23/12): máscara do moletom/calça do avatar, pra cor sair do jogo (scripts/shaders/roupa_drops.gdshader).
R = calça, G = detalhe da manga, B = punho/barra/gola (canelado), A = recorte (as chamas do modelo original somem).
Faz também a malha do pano (malha_pano.png: RGB = relevo, A = altura do fio).
Uso: python3 ferramentas/roupa_mascara.py"""
import os
import numpy as np, cv2
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..")); D = os.path.join(R, "modelos/personagens/avaturn")
cor = cv2.cvtColor(cv2.imread(os.path.join(D, "drops_10.jpg")), cv2.COLOR_BGR2RGB)
H = W = 2048; k = W / 490.0; cor = cv2.resize(cor, (W, H), interpolation=cv2.INTER_CUBIC); I = lambda v: int(round(v * k))
# calça ou moletom: cada pedaço da folha (ilha de UV) é pintado inteiro pela altura em que fica no corpo; a sobra em volta vai pro mais perto
import sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_io import GLB
g = GLB(os.path.join(D, "drops.glb")); pr = [x for x in g.j['meshes'] if x['name'] == 'avaturn_look_0'][0]['primitives'][0]
P = g.accessor(pr['attributes']['POSITION']); U = g.accessor(pr['attributes']['TEXCOORD_0']) % 1; F = g.accessor(pr['indices']).reshape(-1, 3).astype(int)
_, w = np.unique(np.round(U, 4), axis=0, return_inverse=True); w = w.ravel(); p = np.arange(w.max() + 1); e = np.vstack([w[F[:, [0, 1]]], w[F[:, [1, 2]]]])
while True:
    q = p.copy(); np.minimum.at(q, e[:, 0], p[e[:, 1]]); np.minimum.at(q, e[:, 1], p[e[:, 0]])
    if (q == p).all(): break
    p = q
il = p[w[F[:, 0]]]; m2 = {0: np.zeros((H, W), np.uint8), 1: np.zeros((H, W), np.uint8)}
for i in np.unique(il):
    f = F[il == i]; y = P[f].reshape(-1, 3)[:, 1]; c = int(y.mean() < .85); print('ilha', len(f), 'altura %.2f..%.2f' % (y.min(), y.max()), ['moletom', 'calça'][c], (U[f].reshape(-1, 2).min(0) * 490).round(), (U[f].reshape(-1, 2).max(0) * 490).round())
    cv2.fillPoly(m2[c], [np.round(t * [W, H] * 16).astype(np.int32) for t in U[f]], 1, shift=4) if False else [cv2.fillConvexPoly(m2[c], np.round(t * [W, H] * 16).astype(np.int32), 1, shift=4) for t in U[f]]
dist = lambda m: cv2.distanceTransform(1 - m, cv2.DIST_L2, 5); cal = ((dist(m2[1]) < dist(m2[0])) * 255).astype(np.uint8)
hsv = cv2.cvtColor(cor, cv2.COLOR_RGB2HSV); vm = ((hsv[:, :, 0] > 35) & (hsv[:, :, 0] < 60) & (hsv[:, :, 1] > 120) & (hsv[:, :, 2] > 90)).astype(np.uint8) * 255
vm[:, :I(250)] = 0; vm = cv2.GaussianBlur(cv2.medianBlur(vm, 9), (0, 0), 2.0)
can = np.zeros((H, W), np.uint8)
for x0, y0, x1, y1 in ((250, 270, 384, 286.5), (112, 308, 256, 322), (112, 474, 256, 490), (100, 134, 222, 158)): can[I(y0):I(y1), I(x0):I(x1)] = 255
alfa = np.full((H, W), 255, np.uint8); alfa[I(287):I(489), I(256.5):I(372)] = 0
cv2.imwrite(os.path.join(D, "roupa_mascara.png"), np.dstack([can, vm, cal, alfa]))        # cv2 grava BGRA
# malha: colunas de pontos em V, como moletom de perto
n = 256; c = 8; y, x = np.mgrid[0:n, 0:n].astype(np.float32); p = n / c
u = (x % p) / p; s = np.abs(u - .5) * 2; v = ((y + s * p * .55) % p) / p
alt = np.clip(1 - np.abs(v - .5) * 2.1, 0, 1) ** .7 * np.clip(1 - (s - .5) ** 2 * 3.2, 0, 1) * (1 - .55 * np.exp(-(s / .16) ** 2))
r = np.random.default_rng(3).normal(0, .09, (n, n)).astype(np.float32); alt = np.clip(cv2.GaussianBlur(np.tile(alt + r, (3, 3)), (0, 0), 1.1)[n:2 * n, n:2 * n], 0, 1); alt /= alt.max()
gx = np.roll(alt, -1, 1) - np.roll(alt, 1, 1); gy = np.roll(alt, -1, 0) - np.roll(alt, 1, 0); N = np.dstack([-gx * 2.2, gy * 2.2, np.ones_like(alt)]); N /= np.linalg.norm(N, axis=2, keepdims=True)
rgb = ((N * .5 + .5) * 255).astype(np.uint8); cv2.imwrite(os.path.join(D, "malha_pano.png"), np.dstack([rgb[:, :, ::-1], (alt * 255).astype(np.uint8)]))
print("ok")
