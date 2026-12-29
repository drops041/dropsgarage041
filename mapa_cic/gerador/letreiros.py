"""testeiras das lojas (nomes inventados): atlas de 8 faixas -> blocos/tex/real/letreiros.png"""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
FONTES = ["/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf", R + "/fontes/Rajdhani-Bold.ttf"]


def grava(placas):
    W, H = 2048, 128; A = Image.new("RGB", (W, H * 8), (200, 200, 200))
    for i, (t, fundo, letra, prop) in enumerate(placas[:8]):
        w = int(H * prop); im = Image.new("RGB", (w, H), fundo); d = ImageDraw.Draw(im); f = ImageFont.truetype(FONTES[i % 2 if os.path.exists(FONTES[0]) else 1], 78)
        while d.textlength(t, font=f) > w * .9: f = ImageFont.truetype(f.path, f.size - 2)
        b = d.textbbox((0, 0), t, font=f); d.rectangle([5, 5, w - 6, H - 6], outline=letra, width=3); d.text(((w - b[2] - b[0]) / 2, (H - b[3] - b[1]) / 2), t, font=f, fill=letra)
        # sol e chuva: desbota e escorre
        r = np.random.default_rng(i); a = np.asarray(im).astype(float); n = np.asarray(Image.fromarray((r.random((5, 40)) * 255).astype("uint8")).resize((w, H), 3)) / 255.0; a = a * (.84 + .16 * n[..., None]) + 14 * n[..., None]
        A.paste(Image.fromarray(a.clip(0, 255).astype("uint8")).resize((W, H), Image.LANCZOS), (0, i * H))
    A.save(R + "/mapa_cic/blocos/tex/real/letreiros.png")
