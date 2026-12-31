# (31/12) desenha os 4 rolinhos de fumaça do burnout (imagens/efeitos/fumaca.png): miolo cheio, borda rasgada, sem emenda reta
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
r = np.random.default_rng(41)
N = 256
def nuvem(seed):
    g = np.random.default_rng(seed); s = np.zeros((N, N)); p = 0
    for k, a in ((4, 1), (8, .6), (16, .38), (32, .22), (64, .1)):
        s += a * zoom(g.random((k + 3, k + 3)), N / k, order=3)[:N, :N]; p += a
    s /= p; return (s - s.min()) / (s.max() - s.min())
folha = np.zeros((N * 2, N * 2))
y, x = np.mgrid[0:N, 0:N] / (N - 1) * 2 - 1
for q in range(4):
    a = nuvem(100 + q); b = nuvem(200 + q); c = nuvem(300 + q)
    xx = x + (b - .5) * .55; yy = y + (c - .5) * .55            # entorta a bola: sai couve-flor, não círculo
    d = np.sqrt(xx ** 2 + yy ** 2)
    f = np.clip(1.0 - d / .86, 0, 1) ** .75
    f = np.clip(f * (.45 + 1.0 * a), 0, 1)
    f *= np.clip((1.0 - np.sqrt(x * x + y * y)) / .16, 0, 1)     # nunca encosta na beirada
    folha[(q // 2) * N:(q // 2 + 1) * N, (q % 2) * N:(q % 2 + 1) * N] = gaussian_filter(f, 1.2)
Image.fromarray((np.clip(folha, 0, 1) * 255).astype(np.uint8), 'L').save('imagens/efeitos/fumaca.png')
