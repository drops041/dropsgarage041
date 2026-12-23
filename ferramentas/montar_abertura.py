"""Junta os quadros da abertura (testes/filme_abertura.gd): borrão de movimento, cor, faixas de cinema, logo, música e sons.
Uso: python3 ferramentas/montar_abertura.py pasta_dos_quadros saida_base   -> saida_base.mp4 (Instagram/WhatsApp) e .ogv (jogo)"""
import glob, os, subprocess, sys
import cv2, numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(R, "ferramentas"))
from logo_vetor import desenhar
FPS = 30
CENAS = [1.55, 1.52, 1.73, 1.05, 1.71, 1.04, 1.71, 1.05, 3.2]
W, H, TOPO = 1280, 720, 56          # quadro 1280x608 entre as faixas pretas
PULSO = [3.07, 4.80, 5.85, 7.56, 8.60, 10.31, 11.36]     # batidas (corte com soco de zoom)


def grade(im, i):
    """cor de cinema: contraste leve, sombra puxando pro azul e luz pro quente, beirada mais escura"""
    im = cv2.LUT(im, LUT)
    return cv2.multiply(im, VIN, scale=1 / 255.0)


x = np.arange(256) / 255.0
s = x + 0.055 * np.sin((x - 0.5) * 2 * np.pi) * -1 * -1
LUT = np.zeros((1, 256, 3), np.uint8)
for c, (som, luz) in enumerate([(0.018, -0.022), (0.0, 0.0), (-0.012, 0.02)]):      # B, G, R
    LUT[0, :, c] = np.clip((s + som * (1 - x) ** 2 * 3 * x ** 0.4 + luz * x) * 255, 0, 255)
yy, xx = np.mgrid[0:608, 0:W]
v = 1 - 0.34 * np.clip((((xx - W / 2) / (W / 2)) ** 2 + ((yy - 304) / 304) ** 2) / 2, 0, 1) ** 1.6
VIN = np.repeat((v * 255).astype(np.uint8)[:, :, None], 3, 2)


def zoom(im, z, dx=0.0, dy=0.0):
    if abs(z - 1) < 1e-4 and not dx and not dy: return im
    M = np.float32([[z, 0, W / 2 * (1 - z) + dx], [0, z, 304 * (1 - z) + dy]])
    return cv2.warpAffine(im, M, (W, 608), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)


DIS = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
GX, GY = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(608, dtype=np.float32))


def borrao(ims):
    """borrão de movimento liso: entre dois sub-quadros inventa os do meio seguindo o movimento (sem 'fantasma' em degrau)"""
    ac = np.zeros(ims[0].shape, np.float32); n = 0
    cz = [cv2.resize(cv2.cvtColor(a, cv2.COLOR_BGR2GRAY), None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA) for a in ims]
    for i in range(len(ims) - 1):
        a, b = ims[i], ims[i + 1]
        fl = cv2.resize(DIS.calc(cz[i], cz[i + 1], None), (W, 608)) * 2.0
        mx = float(np.percentile(np.abs(fl), 98)); m = int(np.clip(mx / 5.0, 1, 10))
        for k in range(m):
            e = k / m
            if e == 0: cv2.accumulate(a, ac)
            else:
                wa = cv2.remap(a, GX - e * fl[:, :, 0], GY - e * fl[:, :, 1], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
                wb = cv2.remap(b, GX + (1 - e) * fl[:, :, 0], GY + (1 - e) * fl[:, :, 1], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
                cv2.accumulate(cv2.addWeighted(wa, 1 - e, wb, e, 0), ac)
            n += 1
    cv2.accumulate(ims[-1], ac); n += 1
    return cv2.convertScaleAbs(ac, alpha=1.0 / n)


def cola(base, rgba, cx, cy, z, op=1.0):
    h, w = rgba.shape[:2]; nw, nh = int(w * z), int(h * z)
    l = cv2.resize(rgba, (nw, nh), interpolation=cv2.INTER_AREA if z < 1 else cv2.INTER_LINEAR)
    x0, y0 = int(cx - nw / 2), int(cy - nh / 2)
    a0, b0 = max(0, -x0), max(0, -y0); a1, b1 = min(nw, base.shape[1] - x0), min(nh, base.shape[0] - y0)
    if a1 <= a0 or b1 <= b0: return
    r = l[b0:b1, a0:a1]; al = (r[:, :, 3:4].astype(np.float32) / 255.0) * op
    d = base[y0 + b0:y0 + b1, x0 + a0:x0 + a1]
    d[:] = (d * (1 - al) + r[:, :, :3] * al).astype(np.uint8)


def texto(t, tam, esp):
    from PIL import Image, ImageDraw, ImageFont
    f = next((p for p in glob.glob(os.path.join(R, "fontes/*old*.ttf")) + glob.glob(os.path.join(R, "**/*Rajdhani*old*.ttf"), recursive=True) + glob.glob("/usr/share/fonts/**/DejaVuSans-Bold.ttf", recursive=True)), None)
    ft = ImageFont.truetype(f, tam); lar = sum(ft.getlength(c) + esp for c in t)
    im = Image.new("RGBA", (int(lar) + 40, int(tam * 1.6)), (255, 255, 255, 0)); d = ImageDraw.Draw(im); X = 20
    for c in t: d.text((X, tam * 0.15), c, font=ft, fill=(255, 255, 255, 255)); X += ft.getlength(c) + esp
    return np.asarray(im)[:, :, [2, 1, 0, 3]].copy()


def main():
    pasta, saida = sys.argv[1], sys.argv[2]
    so = [float(a) for a in os.environ.get("QUADROS", "").split(",") if a]     # QUADROS="1.2,12.5": só essas fotos (prova)
    logo = desenhar(1500, 1072, contorno=16)[:, :, [2, 1, 0, 3]].copy()
    branco = logo.copy(); branco[:, :, :3] = 255
    frase = texto("MONTA  ·  PINTA  ·  REBAIXA", 34, 5)
    total = sum(CENAS); n = round(total * FPS); ini = np.cumsum([0] + CENAS)
    ff = None
    if not so:
        ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
            "-c:v", "libx264", "-crf", "14", "-preset", "medium", "-pix_fmt", "yuv420p", saida + "_mudo.mp4"], stdin=subprocess.PIPE)
    quais = [round(t * FPS) for t in so] if so else range(n)
    for q in quais:
        t = q / FPS; k = int(np.searchsorted(ini, t + 1e-6, "right")) - 1; k = min(k, len(CENAS) - 1)
        f = min(round((t - ini[k]) * FPS), round(CENAS[k] * FPS) - 1)
        subs = sorted(glob.glob(f"{pasta}/c{k + 1}_{f:03d}_*.jpg"))
        if not subs:
            subs = sorted(glob.glob(f"{pasta}/c{k + 1}_*_0.jpg"), key=lambda p: abs(int(p.split("_")[-2]) - f))[:1]
        ims = [cv2.imread(p) for p in subs]
        im = ims[0]
        if len(ims) > 1:
            im = borrao(ims)
        im = grade(im, q)
        # soco na batida: zoom curto + clarão
        z = 1.0; cl = 0.0
        for b in PULSO:
            if 0 <= t - b < 0.35:
                e = np.exp(-(t - b) * 13); z += 0.045 * e; cl = max(cl, 0.42 * np.exp(-(t - b) * 22))
        tf = t - ini[8]
        if k == 8:
            # fundo desfoca e escurece, a logo cai em cima com impacto
            e = 1 - np.exp(-tf * 7)
            p = cv2.resize(im, (W // 4, 152), interpolation=cv2.INTER_AREA); p = cv2.GaussianBlur(p, (0, 0), 0.4 + 3.2 * e); p = cv2.resize(p, (W, 608), interpolation=cv2.INTER_LINEAR)
            im = cv2.addWeighted(im, 1 - e, p, e, 0); im = cv2.convertScaleAbs(im, alpha=1 - 0.42 * e)
        im = zoom(im, z)
        if k == 8:
            zl = 0.36 * (1 + 1.7 * np.exp(-tf * 15)) * (1 + 0.012 * tf); tr = 9 * np.exp(-tf * 11)
            cola(im, logo, W / 2 + tr * np.sin(tf * 95), 268 + tr * np.cos(tf * 83), zl, min(1, tf / 0.05 + 0.2))
            if tf < 0.22: cola(im, branco, W / 2, 268, zl, 0.75 * (1 - tf / 0.22))
            tb = tf - 1.72                                     # segunda batida: a frase
            if tb > 0: cola(im, frase, W / 2, 506, 1 + 0.25 * np.exp(-tb * 16), min(1, tb / 0.08))
        if cl > 0.01: im = cv2.addWeighted(im, 1, np.full_like(im, (215, 235, 255)), cl, 0)
        # abre do preto e fecha no preto
        fade = min(1, t / 0.5) * min(1, max(0, (total - t) / 0.45))
        if fade < 1: im = cv2.convertScaleAbs(im, alpha=fade)
        tela = np.zeros((H, W, 3), np.uint8); tela[TOPO:TOPO + 608] = im
        if so: cv2.imwrite(f"{saida}_{t:05.2f}.jpg", tela, [cv2.IMWRITE_JPEG_QUALITY, 93])
        else: ff.stdin.write(tela.tobytes())
    if ff:
        ff.stdin.close(); ff.wait(); print("video mudo pronto", n, "quadros", total, "s")


if __name__ == "__main__":
    main()
