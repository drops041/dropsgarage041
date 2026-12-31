"""(30/12) Arte dos painéis (mostradores, rádio com ar e saída de ar), desenhada aqui, sem marca nenhuma.
Cada peça sai em dois arquivos: *_cor.webp (o que se vê de dia) e *_luz.webp (o que acende à noite).
Rodar na pasta do jogo: python ferramentas/painel_arte.py"""
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
S = 2
F = lambda t, forte=False: ImageFont.truetype("fontes/Rajdhani-%s.ttf" % ("Bold" if forte else "SemiBold"), t * S)

class Tela:
    def __init__(s, w, h, fundo):
        s.w, s.h = w, h
        s.c = Image.new("RGBA", (w * S, h * S), fundo); s.l = Image.new("RGB", (w * S, h * S), (0, 0, 0))
        s.dc = ImageDraw.Draw(s.c); s.dl = ImageDraw.Draw(s.l)
    def os(s, luz): return (s.dc, s.dl) if luz else (s.dc,)
    def linha(s, a, b, cor, g, luz=False, cl=None):
        for d in s.os(luz): d.line([a[0] * S, a[1] * S, b[0] * S, b[1] * S], fill=(cl or cor) if d is s.dl else cor, width=max(1, round(g * S)))
    def bola(s, x, y, r, cor, luz=False, borda=None, g=1):
        for d in s.os(luz): d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=cor, outline=borda, width=round(g * S))
    def caixa(s, x0, y0, x1, y1, r, cor, borda=None, g=1, luz=False, cl=None):
        for d in s.os(luz): d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], r * S, fill=(cl or cor) if d is s.dl else cor, outline=borda if d is s.dc else None, width=round(g * S))
    def texto(s, x, y, t, tam, cor, luz=True, forte=False, cl=None, anc="mm"):
        for d in s.os(luz): d.text((x * S, y * S), t, font=F(tam, forte), fill=(cl or cor) if d is s.dl else cor, anchor=anc)
    def salva(s, nome, q=90):
        s.c.resize((s.w, s.h), Image.LANCZOS).save("imagens/painel/%s_cor.webp" % nome, quality=q, method=6)
        s.l.resize((s.w, s.h), Image.LANCZOS).save("imagens/painel/%s_luz.webp" % nome, quality=q, method=6)

BR = (236, 238, 242); VM = (255, 58, 34); AZ = (70, 130, 255); AM = (255, 176, 40)

def relogio(t, cx, cy, r, maximo, passo, meio, rot, vermelho=None, corte=1.0, tam=30, dg0=-135, dg1=135, cor=BR):
    # aro prateado com brilho, fundo com degradê e as marcas
    for k in range(10):
        c = int(150 + 80 * math.sin(k / 9 * math.pi)); t.bola(cx, cy, r + 9 - k * 0.8, (c, c, c + 4))
    for k in range(24):
        c = int(8 + 14 * (1 - k / 23)); t.bola(cx, cy, r * (1 - k / 60), (c, c, c + 2))
    n = round(maximo / meio)
    for i in range(n + 1):
        v = i * meio; a = math.radians(dg0 + (dg1 - dg0) * v / maximo - 90)
        g = abs(v / passo - round(v / passo)) < 1e-6
        co = VM if vermelho is not None and v >= vermelho - 1e-6 else cor
        r0 = r * (0.985); r1 = r * (0.83 if g else 0.90)
        t.linha((cx + math.cos(a) * r1, cy + math.sin(a) * r1), (cx + math.cos(a) * r0, cy + math.sin(a) * r0), co, 5.5 if g else 2.4, True)
        if g:
            t.texto(cx + math.cos(a) * r * 0.655, cy + math.sin(a) * r * 0.655, str(round(v * corte)), tam, co, True, True)
    t.texto(cx, cy + r * 0.44, rot, round(tam * 0.62), (170, 174, 182), True)
    t.bola(cx, cy, r * 0.14, (26, 26, 29)); t.bola(cx, cy, r * 0.105, (40, 40, 44))

def mostrador_dois(nome, giro_max=8000, corte=6500, vel_max=220):
    """dois relógios redondos num arco só, visor no meio (hatch e picape de 2008 pra cá)"""
    W, H = 1152, 540
    t = Tela(W, H, (0, 0, 0, 0))
    m = Image.new("L", (W * S, H * S), 0); d = ImageDraw.Draw(m)          # contorno: arco em cima, reto embaixo
    d.rounded_rectangle([6 * S, 150 * S, (W - 6) * S, (H - 4) * S], 60 * S, fill=255); d.ellipse([20 * S, 2 * S, (W - 20) * S, 640 * S], fill=255)
    t.c.paste((13, 13, 15, 255), (0, 0), m)
    relogio(t, 292, 288, 196, giro_max, 1000, 500, "x1000 rpm", corte, 0.001, 40)
    relogio(t, W - 292, 288, 196, vel_max, 20, 10, "km/h", None, 1.0, 29)
    # visor do meio
    t.caixa(508, 200, 644, 372, 10, (34, 12, 9), (70, 72, 78), 2, True, (58, 12, 6))
    t.texto(576, 226, "14:41", 30, (255, 120, 84), True, True)
    t.texto(576, 268, "041", 46, (255, 120, 84), True, True)
    t.texto(576, 304, "km", 18, (255, 120, 84))
    for k in range(8):                                                        # tanque
        t.caixa(528 + k * 12.4, 330, 537 + k * 12.4, 346, 1, (255, 120, 84) if k < 6 else (80, 34, 26), None, 1, k < 6)
    t.texto(520, 359, "", 10, BR)
    for x, s in ((470, -1), (W - 470, 1)):                                      # setas apagadas
        for dd in (t.dc,): dd.polygon([((x + s * 16) * S, 64 * S), ((x - s * 6) * S, 48 * S), ((x - s * 6) * S, 80 * S)], fill=(22, 46, 26))
    # luzinhas embaixo
    for x, co, tx in ((492, (92, 30, 22), "!"), (536, (92, 66, 20), "ABS"), (616, (92, 30, 22), "( P )"), (664, (24, 48, 96), "≡")):
        t.texto(x, 440, tx, 20, co, False, True)
    a = t.c.split()[3]; t.c.putalpha(a)
    t.salva(nome)

def centro(nome):
    """rádio de dois andares em cima e o ar embaixo (0,224 x 0,225 m)"""
    W, H = 896, 900
    t = Tela(W, H, (17, 17, 19, 255))
    for k in range(H * S):
        c = int(24 - 9 * k / (H * S)); t.dc.line([0, k, W * S, k], fill=(c, c, c + 1))
    t.caixa(30, 26, W - 30, 420, 26, (9, 9, 10), (62, 63, 68), 3)
    t.caixa(196, 62, W - 196, 300, 12, (8, 14, 26), (44, 46, 52), 2, True, (5, 11, 24))
    t.texto(W / 2, 112, "DROPS GARAGE", 46, (120, 186, 255), True, True)
    t.texto(W / 2, 172, "104.1 FM", 66, BR, True, True, (190, 214, 255))
    for k in range(34):                                                       # equalizador
        h = 8 + 44 * abs(math.sin(k * 0.9) * math.cos(k * 0.37)); x = 226 + k * 13.2
        t.caixa(x, 282 - h, x + 8, 282, 1, AZ, None, 1, True)
    for x in (112, W - 112):                                                 # botões de girar
        t.bola(x, 178, 66, (70, 71, 76)); t.bola(x, 178, 60, (20, 20, 22)); t.bola(x, 178, 47, (34, 34, 37))
        t.linha((x, 178 - 44), (x, 178 - 22), BR, 6, True)
    t.texto(112, 268, "VOL", 22, (150, 152, 158)); t.texto(W - 112, 268, "SOM", 22, (150, 152, 158))
    for k, s in enumerate(["1", "2", "3", "4", "5", "6"]):
        x = 84 + k * 124; t.caixa(x, 334, x + 108, 394, 8, (30, 30, 33), (56, 57, 62), 2); t.texto(x + 54, 364, s, 32, BR, True, True)
    # ar
    t.caixa(30, 452, W - 30, 560, 18, (12, 12, 13), (46, 47, 52), 2)
    for k, s in enumerate(["▲", "A/C", "PISCA", "REC", "▼"]):
        x = 56 + k * 160; t.caixa(x, 474, x + 144, 538, 8, (28, 28, 31), (54, 55, 60), 2)
        if s == "PISCA": t.dc.polygon([((x + 72) * S, 484 * S), ((x + 46) * S, 528 * S), ((x + 98) * S, 528 * S)], outline=VM, width=5 * S); t.dl.polygon([((x + 72) * S, 484 * S), ((x + 46) * S, 528 * S), ((x + 98) * S, 528 * S)], outline=VM, width=5 * S)
        elif s in "▲▼":
            q = 1 if s == "▲" else -1
            for d in (t.dc, t.dl): d.polygon([((x + 72) * S, (506 - 16 * q) * S), ((x + 52) * S, (506 + 14 * q) * S), ((x + 92) * S, (506 + 14 * q) * S)], fill=BR)
        else: t.texto(x + 72, 506, s, 28, BR, True, True)
    for k, x in enumerate((168, 448, 728)):
        t.bola(x, 730, 122, (58, 59, 64)); t.bola(x, 730, 116, (16, 16, 18))
        for i in range(11):
            a = math.radians(-135 + 27 * i - 90); co = BR if k == 1 else (AZ if i < 5 else (VM if i > 5 else BR)) if k == 0 else BR
            t.linha((x + math.cos(a) * 96, 730 + math.sin(a) * 96), (x + math.cos(a) * 110, 730 + math.sin(a) * 110), co, 5, True)
        t.bola(x, 730, 82, (74, 75, 80)); t.bola(x, 730, 76, (24, 24, 27)); t.bola(x, 730, 58, (36, 36, 39))
        a = math.radians([-60, 30, 90][k] - 90)
        t.linha((x + math.cos(a) * 34, 730 + math.sin(a) * 34), (x + math.cos(a) * 72, 730 + math.sin(a) * 72), BR, 8, True)
    t.salva(nome)

def saida(nome):
    """saída de ar redonda: aro prateado e aletas"""
    W = 384; c = W / 2
    t = Tela(W, W, (0, 0, 0, 0))
    for k in range(26):
        v = int(108 + 120 * math.sin(k / 25 * math.pi)); t.bola(c, c, 190 - k * 0.9, (v, v, v + 3))
    t.bola(c, c, 164, (7, 7, 8))
    for i in range(-4, 5):                                                    # aletas deitadas, com luz em cima e sombra embaixo
        y = c + i * 34; h = math.sqrt(max(0, 160 ** 2 - (y - c) ** 2))
        for k in range(16):
            v = int(46 - 34 * k / 15); t.linha((c - h, y - 8 + k), (c + h, y - 8 + k), (v, v, v + 2), 1.2)
    t.caixa(c - 7, c - 158, c + 7, c + 158, 3, (34, 34, 37)); t.bola(c, c, 26, (52, 53, 57)); t.bola(c, c, 20, (30, 30, 33))
    t.salva(nome)

def tela_vazia(W, H, forma):
    t = Tela(W, H, (0, 0, 0, 0))
    m = Image.new("L", (W * S, H * S), 0); forma(ImageDraw.Draw(m))
    t.c.paste((13, 13, 15, 255), (0, 0), m)
    return t, m

def fecha(t, m, nome):
    """nada pode passar do contorno"""
    a = Image.new("L", t.c.size, 0); a.paste(t.c.getchannel("A"), (0, 0), m); t.c.putalpha(a)
    t.l.paste((0, 0, 0), (0, 0), m.point(lambda v: 255 - v))
    t.salva(nome)

def meia_lua(nome):
    """meia-lua: velocidade no arco grande, giro no pequeno, visor embaixo (compactos de 2005)"""
    W, H = 960, 560
    t, m = tela_vazia(W, H, lambda d: d.pieslice([10 * S, 10 * S, (W - 10) * S, (2 * H - 30) * S], 180, 360, fill=255) or d.rectangle([10 * S, (H - 30) * S, (W - 10) * S, H * S], fill=255))
    cx, cy = W / 2, H - 44
    for k in range(8):
        c = int(120 + 70 * math.sin(k / 7 * math.pi)); t.dc.arc([(12 + k) * S, (12 + k) * S, (W - 12 - k) * S, (2 * H - 32 - k) * S], 180, 360, fill=(c, c, c + 3), width=S)
    R = 440
    for i in range(23):
        v = i * 10; a = math.radians(-82 + 164 * v / 220 - 90); g = i % 2 == 0
        r1 = R * (.90 if g else .94)
        t.linha((cx + math.cos(a) * r1, cy + math.sin(a) * r1), (cx + math.cos(a) * R, cy + math.sin(a) * R), BR, 6 if g else 3, True)
        if g: t.texto(cx + math.cos(a) * R * .815, cy + math.sin(a) * R * .815, str(v), 36, BR, True, True)
    t.texto(cx, cy - 300, "km/h", 26, (170, 174, 182))
    r = 215
    for k in range(5): t.dc.arc([(cx - r - 18 + k) * S, (cy - r - 18 + k) * S, (cx + r + 18 - k) * S, (cy + r + 18 - k) * S], 180, 360, fill=(70, 71, 76), width=S)
    for i in range(15):
        v = i * .5; a = math.radians(-82 + 164 * v / 7 - 90); g = i % 2 == 0; co = VM if v >= 6 else BR
        r1 = r * (.88 if g else .93)
        t.linha((cx + math.cos(a) * r1, cy + math.sin(a) * r1), (cx + math.cos(a) * r, cy + math.sin(a) * r), co, 5 if g else 2.5, True)
        if g: t.texto(cx + math.cos(a) * r * .72, cy + math.sin(a) * r * .72, "%d" % v, 30, co, True, True)
    t.caixa(cx - 96, cy - 64, cx + 96, cy + 8, 8, (10, 26, 40), (60, 62, 68), 2, True, (8, 26, 44))
    t.texto(cx, cy - 28, "041 km", 40, (150, 205, 255), True, True)
    for x, s_ in ((-330, "E"), (330, "F")): pass
    fecha(t, m, nome)

def antigo(nome, cor=(255, 196, 92)):
    """quadro reto dos anos 80 e 90: dois relógios e no meio tanque e temperatura"""
    W, H = 1200, 440
    t, m = tela_vazia(W, H, lambda d: d.rounded_rectangle([4 * S, 4 * S, (W - 4) * S, (H - 4) * S], 26 * S, fill=255))
    t.caixa(16, 16, W - 16, H - 16, 20, (8, 8, 9), (58, 59, 64), 4)
    C = (238, 236, 228)
    relogio(t, 246, 222, 178, 7, 1, .5, "rpm x1000", 6, 1.0, 38, -128, 128, C)
    relogio(t, W - 246, 222, 178, 200, 20, 10, "km/h", None, 1.0, 29, -128, 128, C)
    for y, nome_, val in ((112, "GASOLINA", .7), (252, "ÁGUA", .45)):
        t.caixa(486, y - 48, 714, y + 60, 12, (15, 15, 17), (50, 51, 56), 2)
        for k in range(9):
            a = math.radians(-52 + 13 * k - 90); co = VM if (k < 2 and y < 200) or (k > 6 and y > 200) else C
            t.linha((600 + math.cos(a) * 92, y + 72 + math.sin(a) * 92), (600 + math.cos(a) * 104, y + 72 + math.sin(a) * 104), co, 4 if k % 4 == 0 else 2, True)
        a = math.radians(-52 + 104 * val - 90)
        t.linha((600, y + 50), (600 + math.cos(a) * 88, y + 72 + math.sin(a) * 88), (255, 96, 30), 5, True)
        t.texto(600, y + 48, nome_, 19, (170, 168, 160))
    t.caixa(520, 340, 680, 398, 8, (18, 22, 16), (54, 55, 60), 2, True, (12, 24, 10)); t.texto(600, 368, "14:41", 40, (150, 255, 130), True, True)
    l = t.l.split(); t.l = Image.merge("RGB", l); t.dl = ImageDraw.Draw(t.l)
    fecha(t, m, nome)

def tres_relogios(nome):
    """três relógios num arco (carros dos anos 90): giro, velocidade no meio, tanque e água"""
    W, H = 1200, 470
    t, m = tela_vazia(W, H, lambda d: (d.rounded_rectangle([6 * S, 130 * S, (W - 6) * S, (H - 4) * S], 60 * S, fill=255), d.ellipse([20 * S, 4 * S, (W - 20) * S, 620 * S], fill=255)))
    C = (240, 238, 232)
    relogio(t, 262, 264, 168, 8, 1, .5, "x1000", 6.5, 1.0, 34, -130, 130, C)
    relogio(t, 610, 246, 200, 220, 20, 10, "km/h", None, 1.0, 30, -130, 130, C)
    for k in range(8):
        c = int(140 + 70 * math.sin(k / 7 * math.pi)); t.bola(952, 276, 128 - k * .8, (c, c, c + 3))
    t.bola(952, 276, 120, (12, 12, 14))
    for lado, txt, val in ((-1, "F", .7), (1, "H", .45)):
        for k in range(7):
            a = math.radians(lado * (140 - 16.6 * k) - 90); co = VM if (k == 0 and lado < 0) or (k == 6 and lado > 0) else C
            t.linha((952 + math.cos(a) * 98, 276 + math.sin(a) * 98), (952 + math.cos(a) * 112, 276 + math.sin(a) * 112), co, 4, True)
        a = math.radians(lado * (140 - 100 * val) - 90)
        t.linha((952 + lado * 18, 276), (952 + math.cos(a) * 92, 276 + math.sin(a) * 92), (255, 58, 34), 5, True)
        t.texto(952 + lado * 40, 196, txt, 26, C, True, True)
    t.texto(610, 414, "041041 km", 24, (200, 202, 208), True)
    fecha(t, m, nome)

def radio_antigo(nome):
    """toca-fitas da época e os botões do ar embaixo"""
    W, H = 720, 430
    t = Tela(W, H, (16, 16, 18, 255))
    t.caixa(14, 14, W - 14, 214, 14, (10, 10, 11), (64, 65, 70), 3)
    t.caixa(150, 44, W - 150, 118, 8, (28, 14, 4), (48, 49, 54), 2, True, (34, 13, 2))
    t.texto(W / 2, 80, "DROPS  104.1", 50, (255, 150, 40), True, True)
    for x in (82, W - 82):
        t.bola(x, 92, 48, (74, 75, 80)); t.bola(x, 92, 43, (24, 24, 27)); t.linha((x, 58), (x, 76), BR, 5, True)
    for k in range(6):
        x = 150 + k * 71; t.caixa(x, 142, x + 62, 188, 6, (34, 34, 37), (60, 61, 66), 2); t.texto(x + 31, 165, str(k + 1), 28, BR, True, True)
    for k, x in enumerate((140, 360, 580)):
        t.bola(x, 326, 80, (54, 55, 60)); t.bola(x, 326, 75, (17, 17, 19))
        for i in range(9):
            a = math.radians(-120 + 30 * i - 90); co = (AZ if i < 4 else VM if i > 4 else BR) if k == 0 else BR
            t.linha((x + math.cos(a) * 62, 326 + math.sin(a) * 62), (x + math.cos(a) * 71, 326 + math.sin(a) * 71), co, 4, True)
        t.bola(x, 326, 52, (70, 71, 76)); t.bola(x, 326, 47, (27, 27, 30)); a = math.radians([-60, 0, 60][k] - 90)
        t.linha((x + math.cos(a) * 18, 326 + math.sin(a) * 18), (x + math.cos(a) * 44, 326 + math.sin(a) * 44), BR, 6, True)
    t.salva(nome)

def tela_grande(nome):
    """central multimídia"""
    W, H = 900, 520
    t = Tela(W, H, (8, 8, 9, 255))
    t.caixa(26, 26, W - 26, H - 26, 18, (9, 15, 28), (60, 61, 66), 3, True, (7, 12, 24))
    t.texto(W / 2, 96, "DROPS GARAGE", 60, (255, 205, 40), True, True); t.texto(W / 2, 158, "Curitiba  22°", 34, (170, 196, 230))
    for k, (tx, co) in enumerate((("SOM", AZ), ("MAPA", (60, 200, 110)), ("CARRO", VM), ("FONE", AM))):
        x = 84 + k * 190; t.caixa(x, 220, x + 162, 382, 22, co, None, 1, True, tuple(int(v * .7) for v in co)); t.texto(x + 81, 300, tx, 42, BR, True, True)
    for k in range(40):
        h = 6 + 40 * abs(math.sin(k * .8) * math.cos(k * .31)); t.caixa(90 + k * 18.2, 466 - h, 100 + k * 18.2, 466, 1, AZ, None, 1, True)
    t.salva(nome)

def saida_reta(nome):
    """saída de ar retangular dupla"""
    W, H = 600, 230
    t = Tela(W, H, (18, 18, 20, 255))
    for x0 in (14, 306):
        t.caixa(x0, 14, x0 + 280, H - 14, 10, (6, 6, 7), (66, 67, 72), 3)
        for i in range(7):
            y = 34 + i * 25
            for k in range(12):
                v = int(46 - 34 * k / 11); t.linha((x0 + 8, y - 6 + k), (x0 + 272, y - 6 + k), (v, v, v + 2), 1.2)
        for k in range(1, 4): t.linha((x0 + 70 * k, 20), (x0 + 70 * k, H - 20), (30, 30, 33), 6)
    t.salva(nome)

def frente_inteira(nome):
    """a frente toda do painel, pra modelo que veio só com uma tábua: saídas de ar, rádio, ar e porta-luvas"""
    W, H = 2048, 520
    t = Tela(W, H, (24, 24, 26, 255))
    for k in range(H * S):
        c = int(34 - 16 * k / (H * S)); t.dc.line([0, k, W * S, k], fill=(c, c, c + 1))
    t.linha((0, 6), (W, 6), (60, 60, 64), 6); t.linha((0, 340), (W, 340), (10, 10, 11), 5)
    def grade(x0, y0, x1, y1):
        t.caixa(x0, y0, x1, y1, 12, (6, 6, 7), (62, 63, 68), 3)
        y = y0 + 20
        while y < y1 - 10:
            for k in range(10): v = int(44 - 32 * k / 9); t.linha((x0 + 8, y - 5 + k), (x1 - 8, y - 5 + k), (v, v, v + 2), 1.2)
            y += 24
        for k in range(1, 4): x = x0 + (x1 - x0) * k / 4; t.linha((x, y0 + 6), (x, y1 - 6), (28, 28, 31), 6)
    grade(40, 60, 250, 190); grade(1800, 60, 2008, 190); grade(860, 40, 1010, 160); grade(1024, 40, 1174, 160)
    t.caixa(850, 178, 1184, 326, 10, (9, 9, 10), (60, 61, 66), 3)
    t.caixa(930, 198, 1104, 250, 6, (28, 14, 4), None, 1, True, (34, 13, 2)); t.texto(1017, 224, "104.1 FM", 36, (255, 150, 40), True, True)
    for x in (890, 1144): t.bola(x, 226, 28, (74, 75, 80)); t.bola(x, 226, 25, (24, 24, 27)); t.linha((x, 206), (x, 217), BR, 4, True)
    for k in range(6): x = 872 + k * 49; t.caixa(x, 276, x + 42, 312, 5, (34, 34, 37), (60, 61, 66), 2)
    for k, x in enumerate((910, 1017, 1124)):
        t.bola(x, 420, 44, (60, 61, 66)); t.bola(x, 420, 40, (20, 20, 22)); a = math.radians([-60, 0, 60][k] - 90)
        t.linha((x + math.cos(a) * 14, 420 + math.sin(a) * 14), (x + math.cos(a) * 36, 420 + math.sin(a) * 36), BR, 5, True)
    t.caixa(1240, 220, 1980, 480, 20, (27, 27, 29), (12, 12, 13), 5); t.caixa(1560, 240, 1660, 266, 8, (12, 12, 13), (60, 61, 66), 2)
    for k in range(4): x = 60 + k * 58; t.caixa(x, 226, x + 48, 270, 6, (32, 32, 35), (58, 59, 64), 2)
    t.salva(nome)

if __name__ == "__main__":
    meia_lua("meia_lua"); antigo("quadro_antigo"); tres_relogios("tres_relogios")
    radio_antigo("radio_antigo"); tela_grande("tela_grande"); saida_reta("saida_reta"); frente_inteira("frente_inteira")
    mostrador_dois("dois_relogios")
    centro("radio_ar")
    saida("saida_redonda")
