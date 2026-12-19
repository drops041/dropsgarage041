"""(19/12) BORDA FEITA NO TORNO — pros aros que vieram com a borda (LIP) e o tambor (BARREL) amassados: a malha
original nessas partes é uma "nuvem" de triângulos sobrepostos (de escaneamento/decimação), então o cromado fica
cheio de pontinhos e dentes. Aqui a borda e o tambor são JOGADOS FORA e feitos de novo girando um perfil liso
em volta do eixo (como um torno), com o mesmo tamanho e formato medidos do modelo original:
  - frente da borda: para cada raio, a frente visível (percentil alto do x), alisada por uma curva
  - parede de dentro da borda e cilindro de fora com canto arredondado
  - tambor: a superfície de dentro (a que aparece entre os raios), alisada
O miolo (RIM: raios, centro) e os parafusos (BOLT) ficam como estão.
Espaço da roda: eixo x, frente em +x, raio 1 = borda do aro.
Uso: python3 ferramentas/borda_torno.py modelos/rodas/gt3.glb [...]
"""
import sys
import numpy as np
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from glb_io import GLB
from borda_lisa import _acc

SEG = 200   # divisões em volta (a borda é o que mais brilha: precisa ser bem redonda)


def _suave(xs, ys, grau=2, n=24, x0=None, x1=None):
    """ajusta uma curva lisa y(x) e devolve n pontos dela"""
    c = np.polyfit(xs, ys, grau)
    xx = np.linspace(x0 if x0 is not None else xs.min(), x1 if x1 is not None else xs.max(), n)
    return xx, np.polyval(c, xx)


def perfil_borda(P):
    """P: vértices da borda (espaço da roda). Devolve lista de (x, r) da parede de dentro, frente e lado de fora."""
    r = np.hypot(P[:, 1], P[:, 2])
    x = P[:, 0]
    r_in = float(np.percentile(r, 1.5))
    r_max = float(np.percentile(r, 99.7))
    x_back = float(np.percentile(x, 3))
    # frente visível: em cada faixa de raio, o x mais pra frente (percentil 96: ignora ponta solta)
    bins = np.linspace(r_in, r_max, 15)
    rc, xf = [], []
    for a, b in zip(bins[:-1], bins[1:]):
        m = (r >= a) & (r < b)
        if m.sum() > 8:
            rc.append((a + b) / 2)
            xf.append(np.percentile(x[m], 96))
    rc, xf = np.array(rc), np.array(xf)
    rr, xx = _suave(rc, xf, 2, 18, r_in + 0.012, r_max - 0.016)
    xx = np.minimum(xx, float(np.percentile(x, 99.5)))
    pts = []
    # parede de dentro (de trás pra frente), canto arredondado, frente, canto arredondado, lado de fora (pra trás)
    pts.append((x_back, r_in))
    pts.append((xx[0] - 0.014, r_in))
    pts.append((xx[0] - 0.004, r_in + 0.003))
    for a, b in zip(xx, rr):
        pts.append((a, b))
    pts.append((xx[-1] - 0.004, r_max - 0.005))
    pts.append((xx[-1] - 0.014, r_max))
    pts.append((x_back, r_max))
    return pts


def perfil_tambor(P, x_ate):
    """superfície de dentro do tambor (menor raio em cada faixa de x), de trás até x_ate"""
    r = np.hypot(P[:, 1], P[:, 2])
    x = P[:, 0]
    x0 = float(np.percentile(x, 1))
    bins = np.linspace(x0, x_ate, 14)
    xc, ri = [], []
    for a, b in zip(bins[:-1], bins[1:]):
        m = (x >= a) & (x < b) & (r > 0.6)
        if m.sum() > 6:
            xc.append((a + b) / 2)
            ri.append(np.percentile(r[m], 6))
    xc, ri = np.array(xc), np.array(ri)
    xx, rr = _suave(xc, ri, 3 if len(xc) > 6 else 1, 16, x0, x_ate)
    r_fora = float(np.percentile(r, 99))
    pts = [(x0, r_fora), (x0 + 0.004, rr[0])]   # aba de trás
    for a, b in zip(xx[1:], rr[1:]):
        pts.append((a, b))
    return pts


def tornear(pts, seg=SEG):
    """gira o perfil (x, r) em volta do eixo x. Normal: lado "de fora" pela regra (dr, -dx) do caminho."""
    pts = np.array(pts, dtype=np.float64)
    n = len(pts)
    # normal 2D por vértice: média das normais dos dois segmentos vizinhos
    seg_n = []
    for i in range(n - 1):
        dx, dr = pts[i + 1] - pts[i]
        v = np.array([dr, -dx])
        seg_n.append(v / max(np.linalg.norm(v), 1e-12))
    seg_n = np.array(seg_n)
    vn = np.zeros((n, 2))
    vn[0] = seg_n[0]
    vn[-1] = seg_n[-1]
    for i in range(1, n - 1):
        v = seg_n[i - 1] + seg_n[i]
        vn[i] = v / max(np.linalg.norm(v), 1e-12)
    ang = np.linspace(0, 2 * np.pi, seg + 1)
    ca, sa = np.cos(ang), np.sin(ang)
    V = np.zeros((n, seg + 1, 3))
    N = np.zeros((n, seg + 1, 3))
    V[:, :, 0] = pts[:, 0:1]
    V[:, :, 1] = pts[:, 1:2] * ca
    V[:, :, 2] = pts[:, 1:2] * sa
    N[:, :, 0] = vn[:, 0:1]
    N[:, :, 1] = vn[:, 1:2] * ca
    N[:, :, 2] = vn[:, 1:2] * sa
    V = V.reshape(-1, 3)
    N = N.reshape(-1, 3)
    I = []
    w = seg + 1
    for i in range(n - 1):
        for k in range(seg):
            a, b, c, d = i * w + k, i * w + k + 1, (i + 1) * w + k, (i + 1) * w + k + 1
            I += [a, c, b, b, c, d]
    I = np.array(I, dtype=np.int64).reshape(-1, 3)
    # frente do triângulo (anti-horário, glTF) tem que olhar pro mesmo lado da normal
    t = V[I]
    fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    if np.sum(fn * N[I].mean(1)) < 0:
        I = I[:, [0, 2, 1]]
    return V, N, I


def processar(arq):
    g = GLB(arq)
    nome_mat = {i: m.get("name", "") for i, m in enumerate(g.j["materials"])}
    prims, mundo, pos = {}, {}, {}
    for pr in g.primitivas():
        nm = nome_mat.get(pr["mat"])
        if nm in ("LIP", "BARREL") and nm not in prims:
            prims[nm] = pr["prim"]
            mundo[nm] = pr["W"]
            pos[nm] = pr["pw"]
    if "LIP" not in prims:
        print(arq, "sem LIP")
        return
    pl = perfil_borda(pos["LIP"])
    novos = {"LIP": tornear(pl)}
    if "BARREL" in prims:
        novos["BARREL"] = tornear(perfil_tambor(pos["BARREL"], pl[0][0]))
    for k, (V, N, I) in novos.items():
        p = prims[k]
        W = mundo[k]
        Vk = (V - W[:3, 3]) @ np.linalg.inv(W[:3, :3]).T      # volta pro espaço do nó
        Nk = N @ W[:3, :3]
        Nk = Nk / np.maximum(np.linalg.norm(Nk, axis=1, keepdims=True), 1e-9)
        p["attributes"] = {
            "POSITION": _acc(g, Vk.astype(np.float32), "VEC3", 34962, True),
            "NORMAL": _acc(g, Nk.astype(np.float32), "VEC3", 34962),
        }
        p["indices"] = _acc(g, I.ravel().astype(np.uint32), "SCALAR", 34963)
    g.salvar(arq)
    print("%s: borda %d pontos de perfil, x %.3f..%.3f r %.3f..%.3f" % (
        arq.split("/")[-1], len(pl), pl[0][0], max(q[0] for q in pl), pl[0][1], pl[-1][1]))


if __name__ == "__main__":
    for a in sys.argv[1:]:
        processar(a)
