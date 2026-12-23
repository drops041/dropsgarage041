"""ROUPA DO AVATAR (Avaturn): tira as chamas soltas da calça, as frases e a marca de outra empresa; moletom e calça
pretos de pano, detalhe amarelo nas mangas e a logo da Drops no peito e nas costas.
Uso: python3 ferramentas/roupa_drops.py  -> modelos/personagens/avaturn/roupa_drops.png"""
import os
import numpy as np, cv2
from PIL import Image
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..")); D = os.path.join(R, "modelos/personagens/avaturn")
cor = cv2.cvtColor(cv2.imread(os.path.join(D, "drops_10.jpg")), cv2.COLOR_BGR2RGB); orm = cv2.cvtColor(cv2.imread(os.path.join(D, "drops_9.jpg")), cv2.COLOR_BGR2RGB)
S = 2; H = W = 1024 * S
cor = cv2.resize(cor, (W, H), interpolation=cv2.INTER_CUBIC); orm = cv2.resize(orm, (W, H), interpolation=cv2.INTER_CUBIC)
k = W / 490.0
r = np.random.default_rng(4)
def ruido(e): return cv2.resize(r.normal(0, 1, (H // e, W // e)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)
trama = ruido(1) * 1.6 + ruido(4) * 1.2 + ruido(90) * 1.3   # pano: fio + variação larga
out = np.zeros((H, W, 3), np.float32)
out[:] = (27, 27, 30)                                  # moletom
cal = np.zeros((H, W), bool); cal[:int(127 * k), :] = True; cal[int(127 * k):, :int(114 * k)] = True
cal[int(150 * k):, int(109 * k):int(114 * k)] = False
out[cal] = (33, 33, 37)                                # calça
verde = cv2.cvtColor(cor, cv2.COLOR_RGB2HSV); vm = ((verde[:, :, 0] > 35) & (verde[:, :, 0] < 60) & (verde[:, :, 1] > 120) & (verde[:, :, 2] > 90)).astype(np.float32)
vm[:, :int(250 * k)] = 0; vm = cv2.GaussianBlur(cv2.medianBlur(vm, 5), (0, 0), 1.2)[:, :, None]
out = out * (1 - vm) + np.array((255, 205, 10), np.float32) * vm
out += trama[:, :, None]
def cola(cx, cy, larg):
    global out
    l = Image.open(os.path.join(R, "imagens/logo_drops_parede.png")); w = int(larg * k); h = int(w * l.size[1] / l.size[0]); l = np.asarray(l.resize((w, h), Image.LANCZOS)).astype(np.float32)
    x, y = int(cx * k - w / 2), int(cy * k - h / 2); a = l[:, :, 3:4] / 255.0
    out[y:y + h, x:x + w] = out[y:y + h, x:x + w] * (1 - a) + (l[:, :, :3] * 0.93 + trama[y:y + h, x:x + w, None]) * a
cola(182, 392, 62); cola(186, 226, 92)                 # frente e costas
alfa = np.full((H, W), 255, np.uint8); alfa[int(287 * k):int(489 * k), int(256.5 * k):int(372 * k)] = 0   # chamas: some (recorte)
Image.fromarray(np.dstack([np.clip(out, 0, 255).astype(np.uint8), alfa]), "RGBA").save(os.path.join(D, "roupa_drops.png"), compress_level=6)
