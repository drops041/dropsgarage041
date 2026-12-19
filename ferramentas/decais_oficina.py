"""(19/12) texturas das marcas de uso do chão da oficina (Decal do Godot): manchas de óleo, marca de pneu
e sujeira de canto. Tudo gerado aqui (ruído), sem foto de terceiros. Saída: imagens/decais/*.png
Uso: python3 ferramentas/decais_oficina.py"""
import os
import numpy as np
from PIL import Image

RAIZ = os.path.join(os.path.dirname(__file__), "..", "imagens", "decais")
rng = np.random.default_rng(19122026)


def ruido(n, oitavas=5, escala=4, semente=0):
    """fbm de ruído de valor (bilinear), n x n, 0..1"""
    r = np.random.default_rng(semente)
    out = np.zeros((n, n))
    a, tot = 1.0, 0.0
    for o in range(oitavas):
        g = escala * 2 ** o
        grade = r.random((g + 1, g + 1))
        y = np.linspace(0, g, n, endpoint=False)
        i = y.astype(int)
        f = y - i
        f = f * f * (3 - 2 * f)
        a00 = grade[i][:, i]; a10 = grade[i + 1][:, i]; a01 = grade[i][:, i + 1]; a11 = grade[i + 1][:, i + 1]
        v = (a00 * (1 - f)[None, :] + a01 * f[None, :]) * (1 - f)[:, None] + (a10 * (1 - f)[None, :] + a11 * f[None, :]) * f[:, None]
        out += a * v
        tot += a
        a *= 0.5
    return out / tot


def suave(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def salvar(nome, rgba):
    os.makedirs(RAIZ, exist_ok=True)
    Image.fromarray(np.clip(rgba * 255, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(RAIZ, nome))


def mancha_oleo(nome, semente):
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n - 0.5
    r0 = np.hypot(x, y)                               # distância de verdade até o centro (borda da imagem)
    x = x * (0.8 + 0.4 * (semente % 3) / 2)          # cada mancha esticada de um jeito
    r = np.hypot(x, y)
    nz = ruido(n, 6, 3, semente)
    # forma orgânica: ruído + queda do centro pra fora, cortado num limiar (vira "poça" com borda irregular)
    campo = nz * 0.9 + (0.36 - r) * 2.2
    a = suave(campo, 0.42, 0.52)
    anel = suave(campo, 0.42, 0.47) * (1 - suave(campo, 0.50, 0.60))   # borda mais escura (óleo secando)
    dens = (0.5 + 0.5 * ruido(n, 4, 10, semente + 7)) * a
    alfa = np.clip(dens * 0.6 + anel * 0.3, 0, 0.9)
    # pingos em volta: poucos, borrados e de tamanhos diferentes
    for _ in range(6):
        cx, cy = rng.normal(0, 0.17, 2)
        rr = rng.uniform(0.006, 0.02)
        alfa = np.maximum(alfa, (1 - suave(np.hypot(x - cx, y - cy), rr * 0.3, rr)) * rng.uniform(0.25, 0.5))
    alfa *= 1 - suave(r0, 0.38, 0.48)               # nada encosta na borda da imagem
    cor = np.stack([np.full_like(alfa, 0.045), np.full_like(alfa, 0.040), np.full_like(alfa, 0.034)], -1)
    cor *= (0.8 + 0.4 * nz)[..., None]
    salvar(nome, np.concatenate([cor, alfa[..., None]], -1))
    # ORM do decal: óleo é liso (aspereza baixa) -> o chão brilha mais na mancha
    orm = np.stack([np.ones_like(alfa), np.full_like(alfa, 0.18), np.zeros_like(alfa), alfa], -1)
    salvar(nome.replace(".png", "_orm.png"), orm)


def marca_pneu(nome, semente):
    w, h = 1024, 256
    y, x = np.mgrid[0:h, 0:w]
    u = x / w
    v = y / h
    nz = ruido(w, 5, 6, semente)[:h, :]
    # duas faixas (pneu esquerdo de uma passada em curva leve), com desenho da banda
    alfa = np.zeros((h, w))
    for c0 in (0.3, 0.7):
        c = c0 + 0.06 * np.sin(u * 3.0 + semente)
        faixa = 1 - suave(np.abs(v - c), 0.07, 0.11)
        banda = 0.8 + 0.2 * np.sin(u * 260 + np.abs(v - c) * 60)   # desenho da banda bem apagado
        alfa = np.maximum(alfa, faixa * banda)
    pontas = suave(u, 0.0, 0.25) * (1 - suave(u, 0.7, 1.0))
    alfa *= pontas * (0.25 + 0.75 * nz) * 0.32
    cor = np.stack([np.full_like(alfa, 0.03)] * 3, -1)
    salvar(nome, np.concatenate([cor, alfa[..., None]], -1))


def sujeira_canto(nome, semente):
    """faixa de sujeira junto da parede: forte na borda (v=1) e some pro meio do chão"""
    w, h = 1024, 256
    y, x = np.mgrid[0:h, 0:w]
    v = y / h
    nz = ruido(w, 6, 5, semente)[:h, :]
    alfa = suave(v, 0.15, 1.0) ** 1.6 * (0.5 + 0.5 * nz)
    alfa *= suave(x / w, 0.0, 0.08) * (1 - suave(x / w, 0.92, 1.0))
    alfa = np.clip(alfa * 0.55, 0, 1)
    cor = np.stack([np.full_like(alfa, 0.10), np.full_like(alfa, 0.09), np.full_like(alfa, 0.075)], -1)
    salvar(nome, np.concatenate([cor, alfa[..., None]], -1))


if __name__ == "__main__":
    mancha_oleo("oleo_1.png", 3)
    mancha_oleo("oleo_2.png", 11)
    marca_pneu("pneu_1.png", 5)
    sujeira_canto("canto_1.png", 21)
    print("ok", sorted(os.listdir(RAIZ)))
