#!/usr/bin/env python3
"""(30/12) relevo do pneu: lateral (letras DROPS GARAGE, frisos e serrilha) e banda de rodagem (sulcos). Grava imagens/pneu/*.png.
lateral: a volta inteira na largura, do ombro (em cima) ao aro (embaixo). banda: ladrilho; largura do pneu na largura, repete na volta."""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SAI = os.path.join(RAIZ, "imagens", "pneu")
F = "/usr/share/fonts/truetype/dejavu/DejaVuSans-%s.ttf"


def normal(h, forca, volta_y=False):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * forca
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * forca if volta_y else np.gradient(h, axis=0) * 2 * forca
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).round().astype(np.uint8))


def lateral():
    W, H, S = 4096, 256, 2
    im = Image.new("L", (W * S, H * S), 0)
    d = ImageDraw.Draw(im)
    def escreve(t, xc, y, tam, it=True, esp=0, cor=255):
        f = ImageFont.truetype(F % ("BoldOblique" if it else "Bold"), tam * S)
        larg = sum(d.textlength(c, font=f) + esp * S for c in t)
        x = xc * S - larg / 2
        for c in t:
            d.text((x, y * S), c, fill=cor, font=f)
            x += d.textlength(c, font=f) + esp * S
    for k in range(2):
        b = k * W // 2
        escreve("DROPS GARAGE", b + 512, 62, 92, esp=8)
        escreve("RACHA 041", b + 1400, 72, 74, esp=6)
        escreve("RADIAL  TUBELESS   CIC · CURITIBA", b + 512, 184, 24, False, 5, 150)
        escreve("PRESSÃO MÁX 50 PSI", b + 1400, 184, 24, False, 5, 150)
        for x in (b + 1010, b + 1790):                      # divisas
            for q in range(4):
                d.polygon([((x + q * 26) * S, 150 * S), ((x + 14 + q * 26) * S, 150 * S), ((x + 44 + q * 26) * S, 78 * S), ((x + 30 + q * 26) * S, 78 * S)], fill=190)
    im = im.filter(ImageFilter.GaussianBlur(1.6)).resize((W, H), Image.LANCZOS)
    letra = np.asarray(im).astype(float) / 255
    y = np.arange(H)[:, None] / H
    h = letra * 1.0
    for c, l, a in [(0.165, 0.010, 0.9), (0.88, 0.012, 1.0), (0.93, 0.020, 1.4)]:         # frisos
        h = h + a * np.exp(-((y - c) / l) ** 2)
    x = np.arange(W)[None, :]
    serr = (np.sin(x * 2 * np.pi * 512 / W) * 0.5 + 0.5) * np.clip(1 - np.abs(y - 0.075) / 0.055, 0, 1) ** 0.5       # serrilha no ombro
    h = h + serr * 0.8
    normal(h, 1.5).save(os.path.join(SAI, "lateral_n.png"), optimize=True)
    cor = 0.62 + 0.38 * np.clip(letra, 0, 1) - 0.10 * (serr > 0.5)
    Image.fromarray((np.clip(cor, 0, 1) * 255).astype(np.uint8)).save(os.path.join(SAI, "lateral.png"), optimize=True)


def banda():
    N, S = 512, 4
    im = Image.new("L", (N * S, N * S), 255)
    d = ImageDraw.Draw(im)
    def risco(p, larg, cor=0):
        for dy in (-N, 0, N):
            d.line([(a * S, (b + dy) * S) for a, b in p], fill=cor, width=int(larg * S), joint="curve")
    for k in range(4):                                      # sulcos inclinados (em V)
        y = k * N / 4
        risco([(0, y), (70, y + 14), (132, y + 58)], 13)
        risco([(N, y + 64), (N - 70, y + 78), (N - 132, y + 122)], 13)
        risco([(172, y + 30), (240, y + 78)], 9)
        risco([(N - 240, y + 94), (N - 172, y + 142)], 9)
        risco([(20, y + 66), (110, y + 92)], 4, 70)         # lamelas
        risco([(N - 110, y + 8), (N - 20, y + 34)], 4, 70)
    for x in (152, 256, 360):                               # canais que dão a volta
        d.rectangle([(x - 11) * S, 0, (x + 11) * S, N * S], fill=0)
    im = im.resize((N, N), Image.LANCZOS)
    a = np.asarray(im).astype(float) / 255
    p = np.pad(a, 16, mode="wrap")
    m = np.asarray(Image.fromarray((p * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6))).astype(float)[16:-16, 16:-16] / 255
    normal(m, 2.6, True).save(os.path.join(SAI, "banda_n.png"), optimize=True)
    Image.fromarray(((0.22 + 0.6 * m) * 255).astype(np.uint8)).save(os.path.join(SAI, "banda.png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(SAI, exist_ok=True)
    lateral()
    banda()
    print({f: os.path.getsize(os.path.join(SAI, f)) // 1024 for f in sorted(os.listdir(SAI)) if f.endswith("png")})
