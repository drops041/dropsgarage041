"""(30/12) Sons da raspada e do turbo, montados em cima de gravações que já são do jogo:
  o ar da suspensão (audio/suspensao.mp3) vira o "stu-tu-tu"; o ar e a raspada (audio/raspada.mp3) viram o para-choque ralando no asfalto.
  Aprovados pelo dono em 30/12: stu-tu-tu 4 (flutter_a1.wav) e raspada 5C (raspa_chao.wav).
Rodar na pasta do jogo: python ferramentas/sons_faisca_turbo.py [pasta de saída]"""
import numpy as np, wave, subprocess, sys
HZ = 44100

def le(arq):
    d = subprocess.run(["ffmpeg", "-v", "quiet", "-i", arq, "-ac", "1", "-ar", str(HZ), "-f", "f32le", "-"], capture_output=True).stdout
    return np.frombuffer(d, np.float32).astype(float)

def grava(arq, x, pico=0.89):
    x = x / np.abs(x).max() * pico
    with wave.open(arq, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(HZ)
        w.writeframes((x * 32767).astype("<i2").tobytes())

def filtra(x, curva):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / HZ)
    return np.fft.irfft(F * curva(np.maximum(f, 1.0)), len(x))

def boca(f0, q):
    return lambda f: 1.0 / np.sqrt(1 + (q * (f / f0 - f0 / f)) ** 2)

def flutter(ar, r, dur, hz0, hz1, b0, b1, picote=0.86, sopro=0.0, chia=0.5, grosso=0.5):
    """o ar NÃO para: é um sopro contínuo picotado pela turbina ("tchu-tu-tu-tu"), que vai ficando mais lento e mais grave.
    (as primeiras tentativas tinham batida seca acelerando, com silêncio no meio: o dono disse que parecia moeda ou bola caindo)"""
    n = int(HZ * dur); t = np.arange(n) / HZ; u = t / dur
    base = tecido(ar, n, r, 0.12)
    hz = hz0 + (hz1 - hz0) * u ** 0.8
    hz = hz * (1 + 0.035 * onda(n, r, 5))                       # turbina de verdade não é metrônomo
    fase = np.cumsum(hz) / HZ - sopro * hz0
    f1 = fase % 1.0
    sobe = 0.34                                                 # sobe macio em 1/3 do golpe e cai nos outros 2/3
    m = np.where(f1 < sobe, 0.5 - 0.5 * np.cos(np.pi * f1 / sobe), 0.5 + 0.5 * np.cos(np.pi * (f1 - sobe) / (1 - sobe)))
    m = np.where(fase < 0, 1.0, m) if sopro > 0 else m          # o "psss" antes de começar a picotar
    if sopro > 0:
        k = np.clip((fase + 0.0) / 0.6, 0, 1); m = m * k + (1 - k) * np.where(fase < 0.6, 1.0, m)
    prof = picote * np.clip(1.05 - 0.35 * u, 0, 1)              # no fim o picote vai se desmanchando no sopro
    mod = 1 - prof * (1 - m)
    # a boca do som desce junto com a turbina: cruza versões do sopro, do agudo pro grave
    N = 7; cs = np.geomspace(b0, b1, N); y = np.zeros(n)
    for k, c in enumerate(cs):
        p = np.clip(1 - np.abs(u * (N - 1) - k), 0, 1)
        corpo = filtra(base, boca(c, 1.25)); corpo /= corpo.std()
        alto = filtra(base, lambda f: boca(c * 3.1, 0.9)(f) / (1 + (f / 7500) ** 4)); alto /= alto.std()
        y += p * (corpo * mod + chia * alto * mod ** 2.2)       # o agudo só aparece no meio do golpe: é o "tch"
    baixo = filtra(tecido(ar, n, r, 0.12), lambda f: (f > 70) / (1 + (f / 210) ** 4)); baixo /= baixo.std()
    y += grosso * baixo * mod ** 1.5 * (1 - 0.6 * u)
    forca = np.minimum(t / 0.012, 1) * (1 - u ** 1.5) ** 1.3 * (1 + 0.07 * onda(n, r, 9))
    return np.tanh(y * forca * 0.42)

def laco(x, emenda):
    """corta a sobra e cruza a ponta com o começo: não dá estalo ao repetir"""
    e = int(emenda * HZ); a = x[:-e].copy()
    k = np.linspace(0, 1, e)
    a[:e] = x[:e] * np.sqrt(k) + x[-e:] * np.sqrt(1 - k)
    return a

def onda(n, r, ate):
    f = np.fft.rfftfreq(n, 1 / HZ); e = (f <= ate) * np.exp(2j * np.pi * r.random(len(f))); e[0] = 0
    x = np.fft.irfft(e, n); return x / x.std()

def raspa(ar, ferro, r, brilho):
    """chiado fino do metal no asfalto (sem pancada): o ar de verdade como areia + um pouco da raspada gravada, sem o grave"""
    n = min(len(ar), int(HZ * 1.62))
    a = filtra(ar[:n], lambda f: boca(2300, 0.55)(f) * (f > 500) * (f < 9000)); a /= a.std()
    nota = sum(g * filtra(ar[:n], boca(f0, q)) / filtra(ar[:n], boca(f0, q)).std() for f0, g, q in [(1420, 0.34, 9), (2180, 0.42, 11), (3350, 0.36, 12), (4900, 0.20, 12)])
    c = ferro[int(2.60 * HZ):int(3.28 * HZ)]; c = np.concatenate([c, c[::-1], c])[:n]
    c = filtra(c, lambda f: (f > 420) * np.minimum(f / 900, 1)); c /= c.std()
    x = a * 0.62 + nota * 0.55 * brilho + np.clip(c, -3, 3) * 0.22
    x *= np.clip(1 + 0.16 * onda(n, r, 14) + 0.10 * onda(n, r, 45), 0.4, 1.6)      # treme de leve
    return laco(np.tanh(x * 0.5), 0.35)

def tecido(x, n, r, janela=0.16):
    """estica uma gravação curta sem repetir: retalhos sorteados, cruzados, em roda (a ponta já encosta no começo)"""
    L = int(janela * HZ); passo = n // int(np.ceil(n / (L / 2))); w = np.sin(np.pi * (np.arange(L) + 0.5) / L) ** 2
    y = np.zeros(n)
    for k in range(int(np.ceil(n / passo))):
        i = r.integers(0, len(x) - L); y[(k * passo + np.arange(L)) % n] += x[i:i + L] * w
    return y / y.std()

def plastico(ar, ferro, r, oco, ronca, metal=0.0):
    """para-choque ralando: seco e oco, sem nota de ferro. 'ronca' = o "krrr" do plástico pulando na pedrinha"""
    n = int(HZ * 3.0)
    base = tecido(ar, n, r)
    a = filtra(base, lambda f: boca(1050, 0.75)(f) * (f > 160) / (1 + (f / 2900) ** 2)); a /= a.std()
    corpo = sum(g * filtra(base, boca(f0, q)) / filtra(base, boca(f0, q)).std() for f0, g, q in [(270, 0.45, 4.0), (455, 0.55, 4.5), (760, 0.50, 5.0), (1240, 0.30, 5.0)])
    # grãos: batidinhas bem juntas e desiguais, cada uma um toque seco de plástico
    graos = np.zeros(n); t = 0.0
    seca = tecido(ar, n, r, 0.05); L = int(0.020 * HZ); e = np.minimum(np.arange(L) / (0.0008 * HZ), 1) * np.exp(-np.arange(L) / (0.0042 * HZ))
    while t < n / HZ:
        i = int(t * HZ); j = r.integers(0, n - L)
        graos[(i + np.arange(L)) % n] += seca[j:j + L] * e * r.gamma(2.2, 0.45)
        t += r.gamma(3.0, 1 / 3.0) / 62.0
    graos = filtra(graos, lambda f: (boca(620, 1.1)(f) + 0.6 * boca(1500, 1.2)(f)) * (f > 180) / (1 + (f / 4200) ** 2)); graos /= graos.std()
    real = tecido(ferro[int(1.95 * HZ):int(3.25 * HZ)], n, r, 0.22)
    real = filtra(real, lambda f: (f > 190) / (1 + (f / 2400) ** 2)); real /= real.std()
    x = a * 0.50 + corpo * 0.55 * oco + np.clip(graos, -4, 4) * 0.55 * ronca + np.clip(real, -3, 3) * 0.28
    if metal > 0:
        x += metal * sum(g * filtra(base, boca(f0, q)) / filtra(base, boca(f0, q)).std() for f0, g, q in [(2180, 0.4, 10), (3350, 0.35, 12), (4900, 0.22, 12)])
    x *= np.clip(1 + 0.14 * onda(n, r, 6) + 0.08 * onda(n, r, 18), 0.5, 1.5)
    return np.tanh(x * 0.42)

def alivia(x, tira, brilho):
    """a mesma raspada, igualzinha na sequência e no tom, só mais leve: tira um pouco do grave e abre um tiquinho o agudo.
    O som é uma roda (repete sem emenda) e o filtro é na volta inteira. (subir o tom também foi testado: ficou fino demais)"""
    y = filtra(x, lambda f: (tira + (1 - tira) / (1 + (520 / f) ** 2.5)) * (1 + brilho / (1 + (2400 / f) ** 3)))
    return y / y.std() * 0.30

def opcoes(s=None):
    """tudo que o dono ouviu, na ordem em que foi feito (a ordem importa: os sorteios são os mesmos). Devolve o 4 e a 5C, aprovados"""
    r = np.random.default_rng(41)
    ar = le("audio/suspensao.mp3")[int(0.66 * HZ):int(2.28 * HZ)]
    ar = ar / (np.sqrt(np.convolve(ar ** 2, np.ones(4000) / 4000, "same")) + 1e-6)          # volume parelho
    ferro = le("audio/raspada.mp3")
    d = {"fl4": flutter(ar, r, 1.15, 23.0, 14.0, 1500, 620)}
    d["fl5"] = flutter(ar, r, 1.30, 17.0, 10.5, 1150, 480, 0.90, 0.0, 0.42, 0.75)
    d["fl6"] = flutter(ar, r, 1.30, 28.0, 16.0, 1900, 700, 0.84, 0.11, 0.62, 0.40)
    d["ra1"] = raspa(ar, ferro, r, 0.45)
    d["ra2"] = raspa(ar, ferro, r, 1.1)
    d["pl3"] = plastico(ar, ferro, r, 0.55, 0.55)
    d["pl4"] = plastico(ar, ferro, r, 1.15, 1.0)
    d["pl5"] = plastico(ar, ferro, r, 0.8, 0.75, 0.42)
    d["pl5c"] = alivia(d["pl5"], 0.84, 0.0)
    d["pl5d"] = alivia(d["pl5"], 0.68, 0.04)
    if s:
        for k in d: grava("%s/%s.wav" % (s, k), d[k])
    return d, ar, r

if __name__ == "__main__":
    d, ar, r = opcoes(sys.argv[1] if len(sys.argv) > 1 else None)
    if len(sys.argv) == 1:
        grava("audio/motor/flutter_a1.wav", d["fl4"])                       # aprovado (30/12)
        for i, dur in enumerate([1.05, 1.25]):                                # dois irmãos dele, pra não repetir igual
            grava("audio/motor/flutter_a%d.wav" % (i + 2), flutter(ar, r, dur, 23.0, 14.0, 1500, 620))
        for i in range(2):                          # turbina maior: a mesma receita, tocada mais devagar (mais grave e comprida)
            x = flutter(ar, r, 1.15, 23.0, 14.0, 1500, 620)
            grava("audio/motor/flutter_b%d.wav" % (i + 1), np.interp(np.arange(0, len(x) - 1, 0.82), np.arange(len(x)), x))
        grava("audio/raspa_chao.wav", d["pl5c"])                             # aprovado (30/12)
